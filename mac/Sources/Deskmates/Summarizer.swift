import DeskmatesCore
import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

/// Writes the card's "Now" line with Apple's on-device model (macOS 26 with
/// Apple Intelligence on). Nothing leaves the Mac. Where the model isn't
/// available the card uses `Brief.compose`, built from the log alone.
@MainActor
final class Summarizer {
    struct Entry {
        var key: String
        var text: String
        var at: Date
    }

    /// The newest summary per agent, with the input it was written from.
    private var cache: [String: Entry] = [:]
    private var running: Set<String> = []
    private var lastRun: [String: Date] = [:]
    /// Called when a new summary lands, so the open card can refresh.
    var onUpdate: ((String) -> Void)?
    /// At most one run per agent this often, however fast its log moves.
    var minInterval: TimeInterval = 6
    /// A summary of slightly older input still beats the log's while a new one is written.
    var staleFor: TimeInterval = 30

    static var available: Bool {
        #if canImport(FoundationModels)
        if #available(macOS 26, *) {
            if case .available = SystemLanguageModel.default.availability { return true }
        }
        #endif
        return false
    }

    /// The summary for the card now: the model's when it has one for this
    /// input (or a recent one while it writes the next), else the log's.
    func summary(id: String, _ v: AgentView, _ d: AgentDetail, now: Date = Date()) -> (String, String) {
        let key = Self.key(v, d)
        // Only work in progress needs reading between the lines. Waiting on
        // you, done and resting are stated exactly by the log, and the model
        // tends to invent reasons for them.
        guard Self.available, v.phase == .working, Self.enough(d) else { return (Brief.compose(v, d), "log") }
        if let e = cache[id] {
            if e.key != key { request(id: id, key: key, v, d, now: now) }
            if e.key == key || now.timeIntervalSince(e.at) < staleFor { return (e.text, "model") }
        } else {
            request(id: id, key: key, v, d, now: now)
        }
        return (Brief.compose(v, d), "log")
    }

    func forget(_ id: String) {
        cache[id] = nil
        lastRun[id] = nil
    }

    private func request(id: String, key: String, _ v: AgentView, _ d: AgentDetail, now: Date) {
        guard !running.contains(id) else { return }
        if let last = lastRun[id], now.timeIntervalSince(last) < minInterval { return }
        running.insert(id)
        lastRun[id] = now
        let prompt = Self.prompt(v, d)
        let phase = v.phase
        Task { [weak self] in
            let text = await Self.generate(prompt).flatMap { ModelLine.plausible($0, phase) ? $0 : nil }
            guard let self else { return }
            self.running.remove(id)
            if let text {
                self.cache[id] = Entry(key: key, text: text, at: Date())
                self.onUpdate?(id)
            }
        }
    }

    // MARK: The prompt

    nonisolated static let instructions = """
    You read notes from the log of an AI coding agent that is busy working in a terminal, \
    and say in plain words what it is doing right now and why. \
    Use only facts in the notes. It is working on its own: it is not waiting for anyone.
    """

    /// With only a request and a caption there's nothing to read between, and
    /// a small model fills the gap with words from the prompt.
    static func enough(_ d: AgentDetail) -> Bool {
        d.thought != nil || d.plan.contains { $0.status == .active } || d.steps.contains { $0.intent != nil }
    }

    /// What changes the summary. Times and the steps' order don't.
    static func key(_ v: AgentView, _ d: AgentDetail) -> String {
        let plan = d.plan.map { "\($0.status.rawValue):\($0.text)" }.joined(separator: "|")
        let step = d.steps.first.map { "\($0.text)/\($0.intent ?? "")" } ?? ""
        return [v.phase.rawValue, v.reason?.rawValue ?? "", v.activity ?? "", d.task ?? "", d.followUp ?? "", plan, d.thought ?? "", step]
            .joined(separator: "\u{1F}")
    }

    static func prompt(_ v: AgentView, _ d: AgentDetail) -> String {
        var lines: [String] = ["<notes>"]
        let state: String
        switch v.phase {
        case .working: state = ""
        case .needsYou:
            state = v.reason == .question ? "stopped until you answer its question" : "stopped until you OK this: \(v.activity ?? "its next step")"
        case .done: state = "just finished the task"
        case .idle: state = "stopped, waiting for a new task from you"
        case .asleep: state = "stopped a while ago, waiting for a new task from you"
        }
        if !state.isEmpty { lines.append("Its state: \(state)") }
        if let t = d.task { lines.append("The person asked: \(Clean.clip(t, 500))") }
        if let f = d.followUp { lines.append("Then they said: \(f)") }
        if !d.plan.isEmpty {
            let open = d.plan.firstIndex { $0.status != .done } ?? d.plan.count
            let from = max(0, open - 2)
            let shown = d.plan[from..<min(d.plan.count, from + 8)]
            lines.append("Plan (\(d.plan.filter { $0.status == .done }.count) of \(d.plan.count) done):")
            for p in shown {
                let mark = p.status == .done ? "done" : p.status == .active ? "now" : "next"
                lines.append("- [\(mark)] \(p.text)")
            }
        }
        if let t = d.thought {
            lines.append((d.thoughtKind == "reasoning" ? "Its latest reasoning: " : "The last thing it wrote: ") + Clean.clip(t, 700))
        }
        if !d.steps.isEmpty {
            lines.append("Its recent steps, newest first:")
            for s in d.steps.prefix(4) { lines.append("- \(s.intent ?? s.text)") }
        }
        lines.append("</notes>")
        lines.append("In plain words, what is it working on right now, and why? Describe the task, not the command it is running.")
        return lines.joined(separator: "\n")
    }

    nonisolated static func generate(_ prompt: String) async -> String? {
        #if canImport(FoundationModels)
        if #available(macOS 26, *) {
            guard case .available = SystemLanguageModel.default.availability else { return nil }
            let session = LanguageModelSession(instructions: instructions)
            let options = GenerationOptions(temperature: 0.2, maximumResponseTokens: 120)
            guard let reply = try? await session.respond(to: prompt, generating: StatusLine.self, options: options) else { return nil }
            return ModelLine.compose(doing: reply.content.doing, why: reply.content.why)
        }
        #endif
        return nil
    }
}

#if canImport(FoundationModels)
@available(macOS 26, *)
@Generable
struct StatusLine {
    @Guide(description: "What it is working on right now, at the level of the task rather than the command or tool: a short phrase that starts with a verb ending in -ing, such as \"comparing how the QR code's corners look in each style\". Under 14 words.")
    var doing: String
    @Guide(description: "Why it is doing that: a short phrase that starts with \"to\" or \"so\", such as \"to check the code still scans\". Under 14 words.")
    var why: String
}
#endif
