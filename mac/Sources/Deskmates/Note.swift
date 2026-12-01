import AppKit
import DeskmatesCore
import WebKit

/// The card a robot's click opens. Unlike the shelf it takes keyboard focus,
/// and it activates the app so the terminal visibly gives focus up rather than
/// quietly losing its keystrokes. Closing it hands focus back.
final class NotePanel: NSPanel {
    init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: NoteController.width, height: 320),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .transient, .ignoresCycle, .fullScreenAuxiliary]
        animationBehavior = .none
        setAccessibilityTitle("deskmates card")
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

/// Owns the card panel and speaks the bridge in `scene/note-mac.ts`.
@MainActor
final class NoteController: NSObject, WKScriptMessageHandler, WKNavigationDelegate, NSWindowDelegate {
    static let width: CGFloat = 400
    /// Space between the card and the cubby it belongs to.
    static let gap: CGFloat = 10
    /// Taller cards scroll inside rather than cover the screen.
    static let maxHeight: CGFloat = 640
    /// Shorter than this and the card goes over the cubby instead.
    static let minHeight: CGFloat = 260

    let panel = NotePanel()
    let web: WKWebView

    /// The agent whose card is showing.
    private(set) var openId: String?
    var onAction: ((_ action: String, _ id: String) -> Void)?
    var onClosed: ((_ id: String) -> Void)?

    private var ready = false
    private var payload: String?
    private var shown: String?
    private var height: CGFloat = 320
    private var anchor = NSRect.zero
    private var previous: NSRunningApplication?
    private var closing = false

    override init() {
        let config = WKWebViewConfiguration()
        config.suppressesIncrementalRendering = true
        web = WKWebView(frame: panel.contentLayoutRect, configuration: config)
        super.init()
        config.userContentController.add(self, name: "deskmatesCard")
        web.navigationDelegate = self
        web.setValue(false, forKey: "drawsBackground")
        web.underPageBackgroundColor = .clear
        web.allowsMagnification = false
        web.allowsBackForwardNavigationGestures = false
        web.autoresizingMask = [.width, .height]
        if ProcessInfo.processInfo.environment["DESKMATES_INSPECT"] != nil { web.isInspectable = true }
        panel.contentView = web
        panel.delegate = self
        let dir = ShelfController.sceneDirectory
        web.loadFileURL(dir.appending(path: "note.html"), allowingReadAccessTo: dir)
    }

    var isOpen: Bool { openId != nil }

    /// Shows `id`'s card beside `anchor` (the cubby, in screen coordinates).
    func show(id: String, anchor: NSRect) {
        let wasOpen = isOpen
        openId = id
        self.anchor = anchor
        shown = nil
        place()
        guard !wasOpen else {
            focusCard()
            return
        }
        let front = NSWorkspace.shared.frontmostApplication
        previous = front?.processIdentifier == ProcessInfo.processInfo.processIdentifier ? nil : front
        panel.alphaValue = 0
        NSApp.activate()
        panel.makeKeyAndOrderFront(nil)
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.15
            ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 1
        }
        focusCard()
    }

    /// Pushes the card's content. Skipped when nothing changed.
    func set(payload json: String) {
        payload = json
        guard ready, json != shown else { return }
        shown = json
        web.evaluateJavaScript("deskmatesCard.set(\(json))")
    }

    /// Moves the card with its cubby (the shelf was dragged or reflowed).
    func follow(_ anchor: NSRect) {
        self.anchor = anchor
        place()
    }

    /// `giveBack` returns focus to the app that had it before the card opened;
    /// false when the person has already clicked somewhere else.
    func close(giveBack: Bool) {
        guard let id = openId, !closing else { return }
        closing = true
        openId = nil
        let back = giveBack && NSApp.isActive ? previous : nil
        previous = nil
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.12
            ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 0
        }, completionHandler: { [weak self] in
            MainActor.assumeIsolated {
                guard let self else { return }
                if self.openId == nil { self.panel.orderOut(nil) }
                self.closing = false
            }
        })
        if let back, !back.isTerminated { back.activate() }
        onClosed?(id)
    }

    private func focusCard() {
        guard ready else { return }
        web.evaluateJavaScript("deskmatesCard.focus()")
    }

    /// Above the cubby when there is room, otherwise below it, centred on it
    /// and kept on its screen. When neither side fits the whole card, it takes
    /// the roomier side and scrolls, rather than cover the robot it's about.
    private func place() {
        let screen = NSScreen.screens.first { $0.frame.intersects(anchor) } ?? NSScreen.main
        let vis = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let margin: CGFloat = 8
        let want = min(height, Self.maxHeight)
        let above = vis.maxY - margin - (anchor.maxY + Self.gap)
        let below = anchor.minY - Self.gap - (vis.minY + margin)
        var x = anchor.midX - Self.width / 2
        x = min(max(x, vis.minX + margin), vis.maxX - Self.width - margin)
        let h: CGFloat, y: CGFloat
        if above >= want {
            (h, y) = (want, anchor.maxY + Self.gap)
        } else if below >= want {
            (h, y) = (want, anchor.minY - Self.gap - want)
        } else if max(above, below) >= Self.minHeight {
            if above >= below {
                (h, y) = (above, anchor.maxY + Self.gap)
            } else {
                (h, y) = (below, anchor.minY - Self.gap - below)
            }
        } else {
            // A tiny screen: overlap, but stay on it.
            h = min(want, vis.height - margin * 2)
            y = vis.maxY - margin - h
        }
        panel.setFrame(NSRect(x: x, y: y, width: Self.width, height: h), display: true)
        panel.invalidateShadow()
    }

    // MARK: Incoming

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let type = body["type"] as? String else { return }
        switch type {
        case "ready":
            ready = true
            if let payload {
                shown = payload
                web.evaluateJavaScript("deskmatesCard.set(\(payload))")
            }
            if isOpen { focusCard() }
        case "size":
            let h = CGFloat((body["height"] as? NSNumber)?.doubleValue ?? 0)
            guard h > 0, abs(h - height) >= 1 else { return }
            height = h
            if isOpen { place() }
        case "close":
            close(giveBack: true)
        case "action":
            if let action = body["action"] as? String, let id = body["id"] as? String { onAction?(action, id) }
        default:
            break
        }
    }

    func windowDidResignKey(_ notification: Notification) {
        // A click anywhere else, in this app or another.
        close(giveBack: false)
    }

    func webView(
        _ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
        decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void
    ) {
        let local = action.request.url?.isFileURL == true && action.navigationType != .linkActivated
        decisionHandler(local ? .allow : .cancel)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        ready = false
        shown = nil
        webView.reload()
    }
}
