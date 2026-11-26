import DeskmatesCore
import Foundation

/// `Deskmates --replay <claude|codex|copilot> <file.jsonl>` prints each phase
/// change a log produces, sampled every half second of log time.
func replay(_ provider: Provider, _ path: String) {
    let tail = LogTail(url: URL(fileURLWithPath: path), window: 64 << 20)
    var events: [Stamped] = []
    for line in tail.read() {
        guard let o = (try? JSONSerialization.jsonObject(with: line)) as? [String: Any] else { continue }
        switch provider {
        case .claude: events += ClaudeParser().parse(o)
        case .codex: events += CodexParser().parse(o)
        case .copilot: events += CopilotParser().parse(o)
        }
    }
    guard let first = events.first?.at, let last = events.last?.at else { return }
    var t = Tracker(provider: provider)
    t.guessesPermission = provider != .copilot
    var i = 0
    var now = first
    var prev = ""
    let f = DateFormatter()
    f.dateFormat = "HH:mm:ss"
    while now <= last.addingTimeInterval(700) {
        while i < events.count, events[i].at <= now {
            t.apply(events[i])
            i += 1
        }
        let v = t.view(id: "r", project: "r", path: nil, now: now)
        let line = "\(v.phase.rawValue) \(v.reason?.rawValue ?? "") \(v.activity ?? "") (\(v.tasksDone))"
        if line != prev {
            print(f.string(from: now), line)
            prev = line
        }
        now = now.addingTimeInterval(0.5)
    }
}
