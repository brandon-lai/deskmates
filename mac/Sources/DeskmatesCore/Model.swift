import Foundation

public enum Provider: String, Codable, Sendable, CaseIterable {
    case claude, codex, copilot
}

public enum Phase: String, Codable, Sendable {
    case working, needsYou, done, idle, asleep
}

public enum Kind: String, Codable, Sendable {
    case typing, reading, running, thinking, delegating
}

public enum NeedReason: String, Codable, Sendable {
    case permission, question
}

/// What an agent is doing, in the shelf's caption voice.
public struct Activity: Equatable, Sendable {
    public var kind: Kind
    /// Verb-first, may name a file or command: "editing cart.tsx".
    public var text: String
    /// The same without names, for screenshots: "editing a file".
    public var plain: String
    /// Ran through a shell, so it shows up in the process table while it runs.
    public var viaShell: Bool

    public init(_ kind: Kind, _ text: String, _ plain: String, viaShell: Bool = false) {
        self.kind = kind
        self.text = text
        self.plain = plain
        self.viaShell = viaShell
    }

    public static let thinking = Activity(.thinking, "thinking", "thinking")

    /// "editing cart.tsx" -> "edit cart.tsx", for "Waiting for your OK to …".
    public var ask: String { Activity.infinitive(text) }
    public var askPlain: String { Activity.infinitive(plain) }

    static let verbs: [String: String] = [
        "editing": "edit", "writing": "write", "reading": "read", "running": "run",
        "searching": "search", "looking": "look", "fetching": "fetch", "using": "use",
        "opening": "open", "planning": "plan", "patching": "patch", "creating": "create",
        "deleting": "delete", "finding": "find",
    ]

    static func infinitive(_ s: String) -> String {
        guard let space = s.firstIndex(of: " ") else { return verbs[s] ?? s }
        let head = String(s[..<space])
        guard let base = verbs[head] else { return s }
        return base + s[space...]
    }
}

/// One cubby's worth of state, encoded as JSON for the scene (scene/types.ts).
public struct AgentView: Codable, Equatable, Sendable {
    public var id: String
    public var provider: Provider
    public var project: String
    public var path: String?
    public var phase: Phase
    public var kind: Kind?
    public var activity: String?
    public var activityPlain: String?
    public var reason: NeedReason?
    /// Milliseconds since 1970.
    public var phaseSince: Double
    public var workingSince: Double?
    public var tasksDone: Int
    /// Hat colour index; nil lets the scene pick one that no neighbour wears.
    public var hat: Int?
}

/// A normalised event from any provider's log.
public enum AgentEvent: Equatable, Sendable {
    /// The user sent a prompt, or the agent started a turn on its own.
    case prompt
    /// A tool call started. A nil activity continues the previous one (Codex `wait`).
    case toolStart(id: String, Activity?)
    case toolEnd(id: String)
    /// Model output. Proves the session is alive; changes nothing else.
    case progress
    case needs(NeedReason, Activity?, id: String?)
    /// A permission or question was answered. nil resolves whatever is open.
    case resolved(id: String?)
    case turnEnd(aborted: Bool)
    /// Copilot ends each model call with `assistant.turn_end`; the turn is over
    /// only when no new call follows (see `Tracker.softEndQuiet`).
    case softTurnEnd
    case subagentStart(id: String)
    case subagentEnd(id: String)
    /// The session never asks for permission (Claude bypass, Codex `never`).
    case permissionMode(bypass: Bool)
    case cwd(String)
    /// A path the agent worked in: a file it opened or a directory it `cd`'d
    /// into. May be relative to the cwd or start with "~". Used to find the
    /// project when an agent was launched from a parent folder.
    case touched(String)
    /// This log belongs to a sub-agent; its parent already shows it as delegating.
    case subagentLog
}

public struct Stamped: Equatable, Sendable {
    public var at: Date
    public var event: AgentEvent

    public init(_ at: Date, _ event: AgentEvent) {
        self.at = at
        self.event = event
    }
}

extension Date {
    var ms: Double { (timeIntervalSince1970 * 1000).rounded() }
}

enum Stamp {
    nonisolated(unsafe) private static let fractional: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()
    nonisolated(unsafe) private static let whole = ISO8601DateFormatter()
    private static let lock = NSLock()

    static func parse(_ value: Any?) -> Date? {
        guard let s = value as? String else { return nil }
        lock.lock()
        defer { lock.unlock() }
        return fractional.date(from: s) ?? whole.date(from: s)
    }
}
