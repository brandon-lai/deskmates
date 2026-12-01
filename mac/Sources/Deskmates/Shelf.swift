import AppKit
import DeskmatesCore
import WebKit

/// The borderless, see-through panel the shelf lives in. It sits just above the
/// desktop icons, so ordinary windows cover it, and it never activates the app.
final class ShelfPanel: NSPanel {
    init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 480, height: 220),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        isMovable = true
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        setAccessibilityTitle("deskmates shelf")
    }

    // Never key: a click on a robot must not quietly take the keystrokes the
    // person meant for their (still focused-looking) terminal. The menu is the
    // keyboard path to everything the shelf shows.
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    static let desktopLevel = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
}

/// A web view that takes the first click (the app is never active) and lets a
/// drag anywhere on the shelf move the panel. A press that travels more than 3pt
/// becomes a move; anything shorter is a click for the page.
final class ShelfWebView: WKWebView {
    var contextMenu: (() -> NSMenu)?
    private var press: (screen: NSPoint, origin: NSPoint)?
    private var moving = false

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        if let window { press = (window.convertPoint(toScreen: event.locationInWindow), window.frame.origin) }
        moving = false
        super.mouseDown(with: event)
    }

    override func mouseDragged(with event: NSEvent) {
        guard let window, let press else { return super.mouseDragged(with: event) }
        let now = window.convertPoint(toScreen: event.locationInWindow)
        let dx = now.x - press.screen.x, dy = now.y - press.screen.y
        if !moving {
            guard dx * dx + dy * dy > 9 else { return super.mouseDragged(with: event) }
            moving = true
            // WebKit already saw the press. Release it far outside the page so
            // the robot under the pointer doesn't count the move as a click.
            if let up = NSEvent.mouseEvent(
                with: .leftMouseUp, location: NSPoint(x: -10_000, y: -10_000),
                modifierFlags: [], timestamp: event.timestamp, windowNumber: event.windowNumber,
                context: nil, eventNumber: 0, clickCount: 1, pressure: 0
            ) {
                super.mouseUp(with: up)
            }
        }
        var frame = window.frame
        frame.origin = NSPoint(x: press.origin.x + dx, y: press.origin.y + dy)
        // Keep the whole shelf on the screen the pointer is on.
        if let vis = NSScreen.screens.first(where: { $0.frame.contains(now) })?.visibleFrame {
            frame.origin.x = min(max(frame.minX, vis.minX), max(vis.minX, vis.maxX - frame.width))
            frame.origin.y = min(max(frame.minY, vis.minY), max(vis.minY, vis.maxY - frame.height))
        }
        window.setFrameOrigin(frame.origin)
    }

    override func mouseUp(with event: NSEvent) {
        press = nil
        if moving {
            moving = false
            return
        }
        super.mouseUp(with: event)
    }

    override func rightMouseDown(with event: NSEvent) {
        guard let menu = contextMenu?() else { return }
        NSMenu.popUpContextMenu(menu, with: event, for: self)
    }
}

struct ShelfOptions: Equatable {
    var theme: String
    var showFileNames: Bool
    var paused: Bool
    var maxCubbies: Int
    var demo: Bool

    var json: String {
        let dict: [String: Any] = [
            "theme": theme, "showFileNames": showFileNames, "paused": paused,
            "maxCubbies": maxCubbies, "demo": demo,
        ]
        let data = try! JSONSerialization.data(withJSONObject: dict, options: [.sortedKeys])
        return String(decoding: data, as: UTF8.self)
    }
}

/// Owns the panel and the page, and speaks the bridge in `scene/mac.ts`.
@MainActor
final class ShelfController: NSObject, WKScriptMessageHandler, WKNavigationDelegate, NSWindowDelegate {
    let panel = ShelfPanel()
    let web: ShelfWebView

    /// A robot was clicked: its id, its cubby on screen and its hat.
    var onSelect: ((_ id: String, _ anchor: NSRect, _ hat: Int) -> Void)?
    var onMoved: ((NSPoint) -> Void)?

    private var ready = false
    private var content = CGSize.zero
    private var agentsJSON = "[]"
    private var options: ShelfOptions?
    private var placing = false

    var zoom: CGFloat = 1 {
        didSet {
            guard zoom != oldValue else { return }
            web.pageZoom = zoom
            fit()
        }
    }

    var wantsVisible = true {
        didSet { updateVisibility() }
    }

    var onTop = false {
        didSet { panel.level = onTop ? .floating : ShelfPanel.desktopLevel }
    }

    override init() {
        let config = WKWebViewConfiguration()
        config.suppressesIncrementalRendering = true
        web = ShelfWebView(frame: panel.contentLayoutRect, configuration: config)
        super.init()

        config.userContentController.add(self, name: "deskmates")
        web.navigationDelegate = self
        web.setValue(false, forKey: "drawsBackground")
        web.underPageBackgroundColor = .clear
        web.allowsMagnification = false
        web.allowsBackForwardNavigationGestures = false
        web.autoresizingMask = [.width, .height]
        if ProcessInfo.processInfo.environment["DESKMATES_INSPECT"] != nil { web.isInspectable = true }

        panel.contentView = web
        panel.level = ShelfPanel.desktopLevel
        panel.delegate = self

        let index = Self.sceneDirectory.appending(path: "index.html")
        web.loadFileURL(index, allowingReadAccessTo: Self.sceneDirectory)
    }

    /// The bundled scene, or the checkout's `mac/Scene` when run with `swift run`.
    static var sceneDirectory: URL {
        if let res = Bundle.main.resourceURL?.appending(path: "scene", directoryHint: .isDirectory),
           FileManager.default.fileExists(atPath: res.appending(path: "index.html").path(percentEncoded: false)) {
            return res
        }
        return URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "Scene", directoryHint: .isDirectory)
    }

    // MARK: Outgoing

    func setAgents(_ list: [AgentView]) {
        let data = (try? JSONEncoder().encode(list)) ?? Data("[]".utf8)
        let json = String(decoding: data, as: UTF8.self)
        guard json != agentsJSON else { return }
        agentsJSON = json
        if ready { web.evaluateJavaScript("deskmates.setAgents(\(json))") }
    }

    func setOptions(_ next: ShelfOptions) {
        guard next != options else { return }
        options = next
        if ready { web.evaluateJavaScript("deskmates.setOptions(\(next.json))") }
    }

    // MARK: Cards

    /// A rect from the page (CSS pixels from the top left) on screen.
    func screenRect(_ r: [String: Any]) -> NSRect {
        let n = { (k: String) in CGFloat((r[k] as? NSNumber)?.doubleValue ?? 0) }
        let f = panel.frame
        return NSRect(x: f.minX + n("x") * zoom, y: f.maxY - (n("y") + n("height")) * zoom, width: n("width") * zoom, height: n("height") * zoom)
    }

    func setSelected(_ id: String?) {
        guard ready else { return }
        let arg = id.flatMap { try? JSONEncoder().encode($0) }.map { String(decoding: $0, as: UTF8.self) } ?? "null"
        web.evaluateJavaScript("deskmates.setSelected(\(arg))")
    }

    /// Where a robot's cubby is on screen now, and its hat; nil when it isn't on the shelf.
    func locate(_ id: String) async -> (NSRect, Int)? {
        guard ready, let arg = try? JSONEncoder().encode(id) else { return nil }
        let js = "JSON.stringify(deskmates.locate(\(String(decoding: arg, as: UTF8.self))))"
        guard let json = try? await web.evaluateJavaScript(js) as? String,
              let o = (try? JSONSerialization.jsonObject(with: Data(json.utf8))) as? [String: Any],
              let r = o["rect"] as? [String: Any]
        else { return nil }
        return (screenRect(r), (o["hat"] as? NSNumber)?.intValue ?? 0)
    }

    /// A demo robot's view and detail as JSON, which only the page knows.
    func demoCard(_ id: String) async -> String? {
        guard ready, let arg = try? JSONEncoder().encode(id) else { return nil }
        return try? await web.evaluateJavaScript("deskmates.demoCard(\(String(decoding: arg, as: UTF8.self)))") as? String
    }

    func hideDemo(_ id: String) {
        guard ready, let arg = try? JSONEncoder().encode(id) else { return }
        web.evaluateJavaScript("deskmates.hideDemo(\(String(decoding: arg, as: UTF8.self)))")
    }

    // MARK: Placement

    func place(at origin: NSPoint) {
        placing = true
        panel.setFrameOrigin(origin)
        placing = false
        fit()
    }

    /// Default spot: the bottom-left corner of the main screen, above the Dock.
    static func defaultOrigin() -> NSPoint {
        let vis = (NSScreen.screens.first ?? NSScreen.main)?.visibleFrame ?? .zero
        return NSPoint(x: vis.minX + 8, y: vis.minY)
    }

    /// Size the panel to the page (times the zoom), growing up and to the right
    /// from the bottom-left corner, and keep it on screen.
    private func fit() {
        guard content.width > 0 else { return }
        var frame = panel.frame
        frame.size = NSSize(width: ceil(content.width * zoom), height: ceil(content.height * zoom))
        if let vis = (panel.screen ?? NSScreen.main)?.visibleFrame {
            if frame.maxX > vis.maxX { frame.origin.x = max(vis.minX, vis.maxX - frame.width) }
            if frame.maxY > vis.maxY { frame.origin.y = max(vis.minY, vis.maxY - frame.height) }
        }
        placing = true
        panel.setFrame(frame, display: true)
        placing = false
        updateVisibility()
    }

    private func updateVisibility() {
        if wantsVisible && ready && content.width > 0 {
            if !panel.isVisible { panel.orderFrontRegardless() }
        } else if panel.isVisible {
            panel.orderOut(nil)
        }
    }

    func windowDidMove(_ notification: Notification) {
        guard !placing else { return }
        onMoved?(panel.frame.origin)
    }

    // MARK: Incoming

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let type = body["type"] as? String else { return }
        switch type {
        case "ready":
            ready = true
            if let options { web.evaluateJavaScript("deskmates.setOptions(\(options.json))") }
            web.evaluateJavaScript("deskmates.setAgents(\(agentsJSON))")
            updateVisibility()
        case "size":
            let w = (body["width"] as? NSNumber)?.doubleValue ?? 0
            let h = (body["height"] as? NSNumber)?.doubleValue ?? 0
            content = CGSize(width: w, height: h)
            fit()
        case "select":
            guard let id = body["id"] as? String, let r = body["rect"] as? [String: Any] else { return }
            onSelect?(id, screenRect(r), (body["hat"] as? NSNumber)?.intValue ?? 0)
        default:
            break
        }
    }

    func webView(
        _ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
        decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void
    ) {
        // The page is a fixed local file; nothing in it should navigate away.
        let local = action.request.url?.isFileURL == true && action.navigationType != .linkActivated
        decisionHandler(local ? .allow : .cancel)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        ready = false
        webView.reload()
    }
}
