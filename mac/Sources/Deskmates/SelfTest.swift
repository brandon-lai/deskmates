import AppKit
import WebKit

/// `DESKMATES_SELFTEST=<report.json> Deskmates` drives the real panel with
/// synthesized mouse events (sent to the window, never posted to the screen),
/// checks what the page did, writes a report and quits. It covers the native
/// event path: first click, click versus drag, closing a card, and Hide.
///
/// WebKit stops rendering a covered window, and the shelf usually sits under a
/// terminal, so transitions are switched off unless DESKMATES_SELFTEST_SETTLE=0.
@MainActor
final class SelfTest {
    private let shelf: ShelfController
    private let out: URL
    private var results: [String: Any] = [:]
    private var pressOrigin = NSPoint.zero

    init(shelf: ShelfController, out: String) {
        self.shelf = shelf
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

        guard let c = await center(".dm-cubby .dm-front") else { return finish("no cubby") }
        results["cubbiesBefore"] = await js("document.querySelectorAll('.dm-cubby').length")

        // A press that travels 60pt moves the panel and does not flip the card.
        mouse(.leftMouseDown, c)
        mouse(.leftMouseDragged, NSPoint(x: c.x + 30, y: c.y))
        mouse(.leftMouseDragged, NSPoint(x: c.x + 60, y: c.y))
        mouse(.leftMouseUp, NSPoint(x: c.x + 60, y: c.y))
        try? await Task.sleep(for: .milliseconds(500))
        results["dragMovedBy"] = panel.frame.origin.x - start.x
        results["flippedAfterDrag"] = await flipped()
        results["framesAfterDrag"] = await frames()

        // A plain click flips it and moves focus to the back.
        guard let c2 = await center(".dm-cubby .dm-front") else { return finish("lost cubby") }
        click(c2)
        try? await Task.sleep(for: .milliseconds(900))
        results["flippedAfterClick"] = await flipped()
        results["focusAfterClick"] = await js("document.activeElement?.className ?? ''")

        // A click on the empty margin closes it again.
        click(NSPoint(x: 4, y: panel.frame.height - 4))
        try? await Task.sleep(for: .milliseconds(900))
        results["flippedAfterOutside"] = await flipped()

        // Flip, then press Hide on the back: the native side drops the agent.
        click(c2)
        try? await Task.sleep(for: .milliseconds(900))
        if let hide = await center(".dm-cubby[data-flipped='true'] [data-act='hide']") {
            click(hide)
            try? await Task.sleep(for: .milliseconds(900))
            results["cubbiesAfterHide"] = await js("document.querySelectorAll('.dm-cubby').length")
        } else {
            results["cubbiesAfterHide"] = "no hide button"
        }

        shelf.place(at: start)
        finish(nil)
    }

    private func finish(_ error: String?) {
        if let error { results["error"] = error }
        let data = try! JSONSerialization.data(withJSONObject: results, options: [.prettyPrinted, .sortedKeys])
        try? data.write(to: out)
        NSApp.terminate(nil)
    }

    private func flipped() async -> Any? {
        await js("document.querySelector('.dm-cubby').dataset.flipped ?? 'unset'")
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
