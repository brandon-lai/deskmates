import AppKit
import DeskmatesCore
import ServiceManagement

enum ShelfSize: String, CaseIterable {
    case small, medium, large

    var zoom: CGFloat {
        switch self {
        case .small: 0.75
        case .medium: 1
        case .large: 1.35
        }
    }

    var title: String { rawValue.capitalized }
}

enum ThemeChoice: String, CaseIterable {
    case system, day, night

    var title: String {
        switch self {
        case .system: "Match System"
        case .day: "Day"
        case .night: "Night"
        }
    }
}

/// Everything the menu changes, kept in UserDefaults.
struct Prefs {
    private let d = UserDefaults.standard

    init() {
        d.register(defaults: ["showShelf": true, "showFileNames": true, "onTop": false, "demo": false])
    }

    var size: ShelfSize {
        get { ShelfSize(rawValue: d.string(forKey: "size") ?? "") ?? .medium }
        nonmutating set { d.set(newValue.rawValue, forKey: "size") }
    }
    var theme: ThemeChoice {
        get { ThemeChoice(rawValue: d.string(forKey: "theme") ?? "") ?? .system }
        nonmutating set { d.set(newValue.rawValue, forKey: "theme") }
    }
    var showShelf: Bool {
        get { d.bool(forKey: "showShelf") }
        nonmutating set { d.set(newValue, forKey: "showShelf") }
    }
    var showFileNames: Bool {
        get { d.bool(forKey: "showFileNames") }
        nonmutating set { d.set(newValue, forKey: "showFileNames") }
    }
    var onTop: Bool {
        get { d.bool(forKey: "onTop") }
        nonmutating set { d.set(newValue, forKey: "onTop") }
    }
    var demo: Bool {
        get { d.bool(forKey: "demo") }
        nonmutating set { d.set(newValue, forKey: "demo") }
    }
    var origin: NSPoint? {
        get { d.string(forKey: "origin").map(NSPointFromString) }
        nonmutating set { d.set(newValue.map(NSStringFromPoint), forKey: "origin") }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let prefs = Prefs()
    private let monitor = Monitor()
    private let shelf = ShelfController()
    private var statusItem: NSStatusItem!
    private let badge = NSView()
    private var views: [AgentView] = []
    private var hidden = Set<String>()
    private var observers: [NSObjectProtocol] = []
    private var appearance: NSKeyValueObservation?
    private var occluded = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        setUpStatusItem()

        shelf.onAction = { [weak self] action, id in self?.handle(action: action, id: id) }
        shelf.onMoved = { [weak self] origin in self?.prefs.origin = origin }
        shelf.zoom = prefs.size.zoom
        shelf.onTop = prefs.onTop
        shelf.wantsVisible = prefs.showShelf
        // The same menu on right-click: on a crowded notched menu bar the status item can be hidden.
        shelf.web.contextMenu = { [weak self] in self?.buildMenu() ?? NSMenu() }
        shelf.place(at: validOrigin(prefs.origin) ?? ShelfController.defaultOrigin())
        pushOptions()

        monitor.onChange = { [weak self] list in self?.update(list) }
        monitor.start()

        let nc = NotificationCenter.default
        observers.append(nc.addObserver(forName: NSWindow.didChangeOcclusionStateNotification, object: shelf.panel, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.occluded = !self.shelf.panel.occlusionState.contains(.visible)
                self.pushOptions()
            }
        })
        observers.append(nc.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.shelf.place(at: self.validOrigin(self.shelf.panel.frame.origin) ?? ShelfController.defaultOrigin())
                self.pushOptions()
            }
        })
        appearance = NSApp.observe(\.effectiveAppearance) { [weak self] _, _ in
            Task { @MainActor in self?.pushOptions() }
        }

        if let report = ProcessInfo.processInfo.environment["DESKMATES_SELFTEST"] {
            let test = SelfTest(shelf: shelf, out: report)
            Task { await test.run() }
        }
    }

    /// Opening the app again (Finder, Spotlight) brings a hidden shelf back.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !prefs.showShelf { toggleShelf() }
        return false
    }

    // MARK: State

    private func update(_ list: [AgentView]) {
        views = list
        hidden.formIntersection(list.map(\.id))
        shelf.setAgents(list.filter { !hidden.contains($0.id) })
        let needs = list.filter { $0.phase == .needsYou }.count
        badge.isHidden = needs == 0
        statusItem.button?.setAccessibilityLabel(needs == 0 ? "deskmates" : "deskmates, \(needs) waiting for you")
    }

    private func pushOptions() {
        let dark = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let night = prefs.theme == .night || (prefs.theme == .system && dark)
        shelf.setOptions(ShelfOptions(
            theme: night ? "night" : "day",
            showFileNames: prefs.showFileNames,
            paused: occluded || !prefs.showShelf,
            maxCubbies: maxCubbies(),
            demo: prefs.demo
        ))
    }

    /// As many cubbies as fit across the screen, leaving room for the "+N" chip.
    private func maxCubbies() -> Int {
        let width = (shelf.panel.screen ?? NSScreen.main)?.visibleFrame.width ?? 1440
        let fit = Int((width / prefs.size.zoom - 52 - 72) / 144)
        return min(10, max(1, fit))
    }

    private func validOrigin(_ p: NSPoint?) -> NSPoint? {
        guard let p else { return nil }
        let probe = NSPoint(x: p.x + 40, y: p.y + 40)
        return NSScreen.screens.contains { $0.frame.contains(probe) } ? p : nil
    }

    private func handle(action: String, id: String) {
        switch action {
        case "open":
            if let v = views.first(where: { $0.id == id }) { open(v) }
        case "hide":
            hidden.insert(id)
            update(views)
        default:
            break
        }
    }

    private func open(_ v: AgentView) {
        guard let path = v.path else { return }
        let full = (path as NSString).expandingTildeInPath
        NSWorkspace.shared.open(URL(fileURLWithPath: full, isDirectory: true))
    }

    // MARK: Status item

    private func setUpStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        guard let button = statusItem.button else { return }
        button.image = Icons.statusImage()
        button.setAccessibilityLabel("deskmates")

        badge.wantsLayer = true
        badge.layer?.backgroundColor = NSColor(srgbRed: 0.86, green: 0.2, blue: 0.22, alpha: 1).cgColor
        badge.layer?.cornerRadius = 3.5
        badge.isHidden = true
        badge.translatesAutoresizingMaskIntoConstraints = false
        button.addSubview(badge)
        NSLayoutConstraint.activate([
            badge.widthAnchor.constraint(equalToConstant: 7),
            badge.heightAnchor.constraint(equalToConstant: 7),
            badge.trailingAnchor.constraint(equalTo: button.trailingAnchor, constant: -2),
            badge.topAnchor.constraint(equalTo: button.topAnchor, constant: 3),
        ])

        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        let fresh = buildMenu()
        menu.removeAllItems()
        for item in fresh.items {
            fresh.removeItem(item)
            menu.addItem(item)
        }
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false

        let head = NSMenuItem(title: summary(), action: nil, keyEquivalent: "")
        head.isEnabled = false
        menu.addItem(head)
        for v in views { menu.addItem(agentItem(v)) }
        menu.addItem(.separator())
        menu.addItem(toggle("Show Shelf", prefs.showShelf, #selector(toggleShelf)))

        let size = NSMenuItem(title: "Size", action: nil, keyEquivalent: "")
        size.submenu = NSMenu()
        for s in ShelfSize.allCases {
            let item = toggle(s.title, prefs.size == s, #selector(pickSize(_:)))
            item.representedObject = s.rawValue
            size.submenu?.addItem(item)
        }
        menu.addItem(size)

        let theme = NSMenuItem(title: "Theme", action: nil, keyEquivalent: "")
        theme.submenu = NSMenu()
        for t in ThemeChoice.allCases {
            let item = toggle(t.title, prefs.theme == t, #selector(pickTheme(_:)))
            item.representedObject = t.rawValue
            theme.submenu?.addItem(item)
        }
        menu.addItem(theme)

        menu.addItem(toggle("Keep Shelf Above Windows", prefs.onTop, #selector(toggleOnTop)))
        menu.addItem(toggle("Show File Names", prefs.showFileNames, #selector(toggleFileNames)))
        menu.addItem(toggle("Show Demo Robots", prefs.demo, #selector(toggleDemo)))
        if !hidden.isEmpty {
            let n = hidden.count
            menu.addItem(action(n == 1 ? "Show 1 Hidden Robot" : "Show \(n) Hidden Robots", #selector(unhide)))
        }
        menu.addItem(action("Reset Shelf Position", #selector(resetPosition)))

        menu.addItem(.separator())
        if Bundle.main.bundleIdentifier != nil {
            menu.addItem(toggle("Open at Login", SMAppService.mainApp.status == .enabled, #selector(toggleLogin)))
        }
        menu.addItem(action("About deskmates", #selector(about)))
        let quit = action("Quit deskmates", #selector(NSApplication.terminate(_:)))
        quit.target = NSApp
        quit.keyEquivalent = "q"
        menu.addItem(quit)
        return menu
    }

    private func summary() -> String {
        if views.isEmpty { return "No agents running" }
        let needs = views.filter { $0.phase == .needsYou }.count
        let working = views.filter { $0.phase == .working }.count
        var parts: [String] = []
        if needs > 0 { parts.append("\(needs) need\(needs == 1 ? "s" : "") you") }
        if working > 0 { parts.append("\(working) working") }
        if parts.isEmpty { parts.append(views.count == 1 ? "1 agent, resting" : "\(views.count) agents, resting") }
        return parts.joined(separator: " · ")
    }

    private func agentItem(_ v: AgentView) -> NSMenuItem {
        let item = NSMenuItem(title: v.project, action: #selector(openAgent(_:)), keyEquivalent: "")
        item.target = self
        item.representedObject = v.id
        item.isEnabled = v.path != nil
        item.toolTip = v.path.map { "Open \($0) in Finder" }
        var detail = "\(v.provider.displayName) · \(status(v))"
        if hidden.contains(v.id) { detail += " · hidden" }
        if #available(macOS 14.4, *) {
            item.subtitle = detail
        } else {
            item.title = "\(v.project) — \(detail)"
        }
        let symbol: String
        let color: NSColor
        switch v.phase {
        case .needsYou: (symbol, color) = ("exclamationmark.circle.fill", .systemOrange)
        case .working: (symbol, color) = ("circle.fill", .systemGreen)
        case .done: (symbol, color) = ("checkmark.circle.fill", .systemGreen)
        case .idle: (symbol, color) = ("circle", .secondaryLabelColor)
        case .asleep: (symbol, color) = ("moon.zzz", .secondaryLabelColor)
        }
        let config = NSImage.SymbolConfiguration(paletteColors: [color])
        item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?.withSymbolConfiguration(config)
        return item
    }

    private func status(_ v: AgentView) -> String {
        let activity = prefs.showFileNames ? v.activity : v.activityPlain
        switch v.phase {
        case .needsYou:
            if v.reason == .question { return "has a question" }
            return activity.map { "wants to \($0)" } ?? "needs your OK"
        case .working: return activity ?? "thinking"
        case .done: return "just finished"
        case .idle: return "waiting for a prompt"
        case .asleep: return "asleep"
        }
    }

    private func toggle(_ title: String, _ on: Bool, _ sel: Selector) -> NSMenuItem {
        let item = action(title, sel)
        item.state = on ? .on : .off
        return item
    }

    private func action(_ title: String, _ sel: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: sel, keyEquivalent: "")
        item.target = self
        return item
    }

    // MARK: Menu actions

    @objc private func openAgent(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String, let v = views.first(where: { $0.id == id }) else { return }
        open(v)
    }

    @objc private func toggleShelf() {
        prefs.showShelf.toggle()
        shelf.wantsVisible = prefs.showShelf
        pushOptions()
    }

    @objc private func pickSize(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let s = ShelfSize(rawValue: raw) else { return }
        prefs.size = s
        shelf.zoom = s.zoom
        pushOptions()
    }

    @objc private func pickTheme(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let t = ThemeChoice(rawValue: raw) else { return }
        prefs.theme = t
        pushOptions()
    }

    @objc private func toggleOnTop() {
        prefs.onTop.toggle()
        shelf.onTop = prefs.onTop
    }

    @objc private func toggleFileNames() {
        prefs.showFileNames.toggle()
        pushOptions()
    }

    @objc private func toggleDemo() {
        prefs.demo.toggle()
        pushOptions()
    }

    @objc private func unhide() {
        hidden.removeAll()
        update(views)
    }

    @objc private func resetPosition() {
        prefs.origin = nil
        shelf.place(at: ShelfController.defaultOrigin())
    }

    @objc private func toggleLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled {
                try service.unregister()
            } else {
                try service.register()
            }
        } catch {
            let alert = NSAlert()
            alert.messageText = "deskmates couldn’t change Login Items"
            alert.informativeText = "Add it yourself in System Settings › General › Login Items. (\(error.localizedDescription))"
            NSApp.activate()
            alert.runModal()
        }
    }

    @objc private func about() {
        let credits = NSAttributedString(
            string: "Your coding agents, at their desks.\nReads Claude Code, Codex and Copilot CLI logs on this Mac. Nothing leaves it.",
            attributes: [.font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.secondaryLabelColor]
        )
        NSApp.activate()
        NSApp.orderFrontStandardAboutPanel(options: [.credits: credits])
    }
}

extension Provider {
    var displayName: String {
        switch self {
        case .claude: "Claude Code"
        case .codex: "Codex"
        case .copilot: "Copilot CLI"
        }
    }
}
