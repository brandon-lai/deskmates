import AppKit
import DeskmatesCore

@MainActor
func dump() {
    let m = Monitor()
    m.hideAfter = .infinity
    m.step(Date())
    let enc = JSONEncoder()
    enc.outputFormatting = [.prettyPrinted, .sortedKeys]
    let data = try! enc.encode(m.views)
    print(String(decoding: data, as: UTF8.self))
}

/// `Deskmates --details` prints each live agent's card data and log summary.
@MainActor
func dumpDetails() {
    let m = Monitor()
    m.hideAfter = .infinity
    m.step(Date())
    let enc = JSONEncoder()
    enc.outputFormatting = [.prettyPrinted, .sortedKeys]
    // The first call starts reading back through long logs; give it a moment.
    for v in m.views { _ = m.detail(v.id) }
    RunLoop.main.run(until: Date().addingTimeInterval(4))
    for v in m.views {
        guard var d = m.detail(v.id) else { continue }
        d.summary = Brief.compose(v, d)
        d.summaryBy = "log"
        print(String(decoding: try! enc.encode(d), as: UTF8.self))
    }
}

/// `Deskmates --summaries` asks the on-device model about each live agent and
/// prints the prompt, its answer and the log's own line, to judge the model.
@MainActor
func dumpSummaries() async {
    let m = Monitor()
    m.step(Date())
    for v in m.views { _ = m.detail(v.id) }
    try? await Task.sleep(for: .seconds(4))
    print("model available:", Summarizer.available)
    for v in m.views where v.phase == .working {
        guard let d = m.detail(v.id) else { continue }
        let prompt = Summarizer.prompt(v, d)
        let start = Date()
        let raw = await Summarizer.generate(prompt)
        print("=== \(v.project) [\(v.phase.rawValue)] \(String(format: "%.1fs", Date().timeIntervalSince(start)))")
        print(prompt.split(separator: "\n").map { "  | " + $0 }.joined(separator: "\n"))
        print("  model: \(raw ?? "nil")\(raw.map { ModelLine.plausible($0, v.phase) ? "" : "  [REJECTED]" } ?? "")")
        print("  log:   \(Brief.compose(v, d))")
    }
}

let args = CommandLine.arguments
if args.count == 4, args[1] == "--replay", let p = Provider(rawValue: args[2]) {
    replay(p, args[3])
    exit(0)
}
if args.count == 4, args[1] == "--render-icon" {
    renderIconSet(svg: args[2], out: args[3])
    exit(0)
}
if args.contains("--summaries") {
    let done = DispatchSemaphore(value: 0)
    Task { @MainActor in
        await dumpSummaries()
        done.signal()
    }
    while done.wait(timeout: .now()) == .timedOut { RunLoop.main.run(until: Date().addingTimeInterval(0.05)) }
    exit(0)
}
if args.contains("--details") {
    MainActor.assumeIsolated { dumpDetails() }
    exit(0)
}
if args.contains("--dump") {
    MainActor.assumeIsolated { dump() }
    exit(0)
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    app.run()
}
