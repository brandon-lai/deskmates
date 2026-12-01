import AppKit
import WebKit

/// `DESKMATES_SELFTEST=<report.json> Deskmates` drives the real panel with
/// synthesized mouse events (sent to the window, never posted to the screen),
/// checks what the page did, writes a report and quits. It covers the native
/// event path: first click, click versus drag, opening and closing a robot's
/// card (second click, Escape, clicking away) and Hide on the card.
///
/// WebKit stops rendering a covered window, and the shelf usually sits under a
/// terminal, so transitions are switched off unless DESKMATES_SELFTEST_SETTLE=0.
@MainActor
final class SelfTest {
    private let shelf: ShelfController
    private let note: NoteController
    private let out: URL
    private var results: [String: Any] = [:]
    private var pressOrigin = NSPoint.zero

    init(shelf: ShelfController, note: NoteController, out: String) {
        self.shelf = shelf
        self.note = note
        self.out = URL(fileURLWithPath: out)
    }

    func run() async {
        let panel = shelf.panel
        let start = panel.frame.origin
        let moved = shelf.onMoved
        shelf.onMoved = nil
        defer { shelf.onMoved = moved }

        try? await Task.sleep(for: .seconds(3))
        if ProcessInfo.processInfo.environment["DESKMATES_SELFTEST_SETTLE"] != "0" {
            _ = await js("document.head.insertAdjacentHTML('beforeend','<style>*,*::before,*::after{transition:none!important}</style>')")
        }
        results["scene"] = shelf.web.url?.path ?? "none"
        results["bundled"] = Bundle.main.bundleURL.pathExtension == "app"
        results["menu"] = shelf.web.contextMenu?().items.map { $0.isSeparatorItem ? "—" : $0.title } ?? []
        results["panel"] = NSStringFromRect(panel.frame)
        results["level"] = panel.level.rawValue
        results["canBecomeKey"] = panel.canBecomeKey
        results["framesBefore"] = await frames()

        // DESKMATES_SELFTEST_PICK=<n> opens the nth robot's card (a demo one, say).
        let pick = Int(ProcessInfo.processInfo.environment["DESKMATES_SELFTEST_PICK"] ?? "") ?? 0
        if pick > 0 {
            if let p = await center(".dm-cubby:nth-child(\(pick + 1)) .dm-front") {
                click(p)
                try? await Task.sleep(for: .milliseconds(1500))
                results["pickedCard"] = await cardJS("document.querySelector('.dm-n-tape').textContent + ' | ' + document.querySelector('.dm-n-summary').textContent")
                if let dir = ProcessInfo.processInfo.environment["DESKMATES_SELFTEST_SHOTS"] {
                    await snapshot(note.web, to: "\(dir)/card-pick.png")
                }
                click(p)
                try? await Task.sleep(for: .milliseconds(700))
            }
        }

        guard let c = await center(".dm-cubby .dm-front") else { return finish("no cubby") }
        results["cubbiesBefore"] = await js("document.querySelectorAll('.dm-cubby').length")

        // A press that travels 60pt moves the panel and does not flip the card.
        mouse(.leftMouseDown, c)
        mouse(.leftMouseDragged, NSPoint(x: c.x + 30, y: c.y))
        mouse(.leftMouseDragged, NSPoint(x: c.x + 60, y: c.y))
        mouse(.leftMouseUp, NSPoint(x: c.x + 60, y: c.y))
        try? await Task.sleep(for: .milliseconds(500))
        results["dragMovedBy"] = panel.frame.origin.x - start.x
        results["cardAfterDrag"] = note.isOpen
        results["framesAfterDrag"] = await frames()

        // A plain click opens the robot's card, focused, beside its cubby.
        guard let c2 = await center(".dm-cubby .dm-front") else { return finish("lost cubby") }
        let clicked = await js("document.querySelector('.dm-cubby .dm-tape').textContent") as? String
        click(c2)
        try? await Task.sleep(for: .milliseconds(1500))
        results["cardAfterClick"] = note.isOpen
        results["cardVisible"] = note.panel.isVisible
        results["cardKey"] = note.panel.isKeyWindow
        // Beside the robot, never over it: the card clears the cubby above or below.
        let cubbyRect = await selectedCubby()
        results["cardClearsCubby"] = cubbyRect.map { !note.panel.frame.intersects($0) } ?? "no selection"
        results["cardFrame"] = NSStringFromRect(note.panel.frame)
        results["cardFocus"] = await cardJS("document.activeElement?.className ?? ''")
        results["cardProject"] = await cardJS("document.querySelector('.dm-n-tape').textContent")
        results["cardMatchesRobot"] = (await cardJS("document.querySelector('.dm-n-tape').textContent") as? String) == clicked
        results["cardSummary"] = await cardJS("document.querySelector('.dm-n-summary').textContent")
        results["cardSections"] = await cardJS("[...document.querySelectorAll('.dm-n-body > section:not([hidden]) h3')].map(h => h.textContent.trim())")
        if let dir = ProcessInfo.processInfo.environment["DESKMATES_SELFTEST_SHOTS"] {
            await snapshot(note.web, to: "\(dir)/card.png")
            await snapshot(shelf.web, to: "\(dir)/shelf.png")
        }
        // The on-device model's summary replaces the log's once it lands.
        try? await Task.sleep(for: .seconds(4))
        results["cardSummaryLater"] = await cardJS("document.querySelector('.dm-n-summary').textContent")
        results["cardSummaryByModel"] = await cardJS("!document.querySelector('.dm-n-by').hidden")
        results["selectedOnShelf"] = await js("document.querySelector('.dm-cubby[data-selected=\"true\"] .dm-tape')?.textContent ?? 'none'")

        // The same robot again closes it.
        click(c2)
        try? await Task.sleep(for: .milliseconds(700))
        results["cardAfterSecondClick"] = note.isOpen

        // Escape closes it.
        click(c2)
        try? await Task.sleep(for: .milliseconds(900))
        key(53, "\u{1b}")
        try? await Task.sleep(for: .milliseconds(700))
        results["cardAfterEscape"] = note.isOpen

        // Clicking away (the app loses focus) closes it.
        click(c2)
        try? await Task.sleep(for: .milliseconds(900))
        note.panel.resignKey()
        try? await Task.sleep(for: .milliseconds(700))
        results["cardAfterClickingAway"] = note.isOpen

        // Hide on the card takes the robot off the shelf.
        // Robots on the shelf, counting the ones folded into the "+N" tile.
        let before = await js("[...document.querySelectorAll('.dm-cubby:not(.dm-empty)')].length + (parseInt(document.querySelector('.dm-more')?.textContent.slice(1) ?? '0') || 0)") as? Int ?? -1
        click(c2)
        try? await Task.sleep(for: .milliseconds(900))
        _ = await cardJS("document.querySelector('[data-act=hide]').click(); 1")
        try? await Task.sleep(for: .milliseconds(900))
        let after = await js("[...document.querySelectorAll('.dm-cubby:not(.dm-empty)')].length + (parseInt(document.querySelector('.dm-more')?.textContent.slice(1) ?? '0') || 0)") as? Int ?? -1
        results["cubbiesBeforeHide"] = before
        results["cubbiesAfterHide"] = after
        results["cardAfterHide"] = note.isOpen

        shelf.place(at: start)
        finish(nil)
    }

    private func finish(_ error: String?) {
        if let error { results["error"] = error }
        let data = try! JSONSerialization.data(withJSONObject: results, options: [.prettyPrinted, .sortedKeys])
        try? data.write(to: out)
        NSApp.terminate(nil)
    }

    private func snapshot(_ web: WKWebView, to path: String) async {
        let config = WKSnapshotConfiguration()
        guard let image = try? await web.takeSnapshot(configuration: config),
              let tiff = image.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff),
              let png = rep.representation(using: .png, properties: [:])
        else { return }
        try? png.write(to: URL(fileURLWithPath: path))
    }

    /// The selected cubby's recess on screen.
    private func selectedCubby() async -> NSRect? {
        let q = "(()=>{const e=document.querySelector('.dm-cubby[data-selected=\"true\"] .dm-recess');if(!e)return null;const r=e.getBoundingClientRect();return {x:r.x,y:r.y,width:r.width,height:r.height}})()"
        guard let r = await js(q) as? [String: Any] else { return nil }
        return shelf.screenRect(r)
    }

    private func cardJS(_ source: String) async -> Any? {
        try? await note.web.evaluateJavaScript(source)
    }

    private func key(_ code: UInt16, _ chars: String) {
        for type in [NSEvent.EventType.keyDown, .keyUp] {
            guard let e = NSEvent.keyEvent(
                with: type, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: note.panel.windowNumber, context: nil, characters: chars,
                charactersIgnoringModifiers: chars, isARepeat: false, keyCode: code
            ) else { continue }
            note.panel.sendEvent(e)
        }
    }

    /// Animation frames the page drew in half a second (about 30 when visible).
    private func frames() async -> Any? {
        _ = await js("window.__dmFrames=0;(function f(){if(++window.__dmFrames<1000)requestAnimationFrame(f)})();1")
        try? await Task.sleep(for: .milliseconds(500))
        return await js("window.__dmFrames")
    }

    /// The centre of the first element matching `selector`, in window points.
    private func center(_ selector: String) async -> NSPoint? {
        let q = "(()=>{const e=document.querySelector(\"\(selector)\");if(!e)return null;const r=e.getBoundingClientRect();return [r.left+r.width/2,r.top+r.height/2]})()"
        guard let xy = await js(q) as? [NSNumber], xy.count == 2 else { return nil }
        let z = shelf.zoom
        return NSPoint(x: CGFloat(xy[0].doubleValue) * z, y: shelf.panel.frame.height - CGFloat(xy[1].doubleValue) * z)
    }

    private func js(_ source: String) async -> Any? {
        try? await shelf.web.evaluateJavaScript(source)
    }

    private func click(_ p: NSPoint) {
        mouse(.leftMouseDown, p)
        mouse(.leftMouseUp, p)
    }

    /// `p` is in the window's coordinates at press time; later events in the
    /// same press are shifted the way real ones are once the window has moved.
    private func mouse(_ type: NSEvent.EventType, _ p: NSPoint) {
        let panel = shelf.panel
        if type == .leftMouseDown { pressOrigin = panel.frame.origin }
        let local = type == .leftMouseDown ? p : NSPoint(x: p.x - (panel.frame.minX - pressOrigin.x), y: p.y - (panel.frame.minY - pressOrigin.y))
        guard let e = NSEvent.mouseEvent(
            with: type, location: local, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: panel.windowNumber, context: nil, eventNumber: 0, clickCount: 1,
            pressure: type == .leftMouseUp ? 0 : 1
        ) else { return }
        panel.sendEvent(e)
    }
}
