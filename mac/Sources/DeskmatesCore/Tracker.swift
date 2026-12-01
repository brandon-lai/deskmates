import Foundation

/// Folds one session's events into what its robot should be doing. Pure: time
/// only enters through event stamps and the `now` passed to `view`, so replaying
/// a log gives the same answer as watching it live.
public struct Tracker: Sendable {
    public struct Timing: Sendable {
        /// Copilot logs `assistant.turn_end` after every model call and the next
        /// `turn_start` within ~10ms (p99.9 of 344 gaps). This much quiet with
        /// nothing pending means the turn really ended.
        public var softEndQuiet: TimeInterval = 2
        /// Copilot's own policy approves some permission requests within
        /// milliseconds. Don't flash "needs you" for those.
        public var flicker: TimeInterval = 0.75
        /// After a tool finishes, keep its caption this long before "thinking".
        public var linger: TimeInterval = 4
        public var doneFor: TimeInterval = 45
        public var sleepAfter: TimeInterval = 600
        /// A pending tool with no log writes for this long might be waiting on a
        /// permission prompt the provider does not log (pixel-agents uses 7s).
        public var guessAfter: TimeInterval = 7
        /// Claude's status file flips to idle a moment before the transcript
        /// records how the turn ended. Give the transcript this long.
        public var statusSettle: TimeInterval = 1.5
        /// With nothing pending and nothing written for this long, a turn the
        /// log never closed (a crash, a kill -9) is over.
        public var staleTurn: TimeInterval = 600
        public init() {}
    }

    struct Pending: Sendable {
        var id: String
        var activity: Activity?
        var at: Date
    }

    struct Need: Sendable {
        var id: String?
        var reason: NeedReason
        var activity: Activity?
        var at: Date
    }

    public let provider: Provider
    public var timing: Timing
    public private(set) var cwd: String?
    public private(set) var isSubagentLog = false
    public private(set) var tasksDone = 0
    /// For Claude without a session status file: end a turn after this much
    /// quiet with nothing pending. Older Claude versions log no turn end.
    public var quietEnd: TimeInterval?
    /// Whether a long silent tool call may be a hidden permission prompt.
    public var guessesPermission = false
    /// Claude's status file is authoritative for waiting and for turn ends.
    public private(set) var hasStatus = false

    var turnActive = false
    var turnStart: Date?
    var workingFrom: Date?
    var turnEnd: Date?
    var turnAborted = false
    var lastEvent: Date?
    var firstEvent: Date?
    var lastActivity: Activity?
    var lastToolEnd: Date?
    var pending: [Pending] = []
    var subagents: Set<String> = []
    var needs: [Need] = []
    var bypass = false
    var softEndAt: Date?
    var tasksDay: DateComponents?
    /// Recently touched paths, newest last, each with the cwd it was relative to.
    public private(set) var touched: [(path: String, cwd: String?)] = []
    var status: ClaudeStatus?
    var statusNeed: Need?
    var statusIdleAt: Date?
    public private(set) var journal = Journal()

    /// The last moment anything happened in this session.
    public var lastActive: Date? { [lastEvent, turnEnd].compactMap { $0 }.max() }

    public init(provider: Provider, timing: Timing = Timing()) {
        self.provider = provider
        self.timing = timing
    }

    // MARK: Events

    public mutating func apply(_ events: [Stamped]) {
        for e in events { apply(e) }
    }

    public mutating func apply(_ s: Stamped) {
        let at = s.at
        // Notes only feed the card. Some (Claude's ai-title) carry no time at all.
        if case .note(let n) = s.event {
            journal.apply(n, at: at)
            return
        }
        tick(at)
        if firstEvent == nil { firstEvent = at }
        if case .cwd = s.event {} else if case .touched = s.event {} else { lastEvent = max(lastEvent ?? at, at) }
        switch s.event {
        case .cwd(let c):
            cwd = c
        case .touched(let p):
            touched.append((p, cwd))
            if touched.count > 12 { touched.removeFirst(touched.count - 12) }
        case .subagentLog:
            isSubagentLog = true
        case .permissionMode(let b):
            bypass = b
        case .progress:
            break
        case .prompt:
            softEndAt = nil
            needs.removeAll { $0.id == nil && $0.reason == .question }
            startTurn(at)
        case .toolStart(let id, let act):
            softEndAt = nil
            startTurn(at)
            pending.removeAll { $0.id == id }
            pending.append(Pending(id: id, activity: act, at: at))
            if let act {
                lastActivity = act
                journal.started(id, act, at: at)
            }
        case .toolEnd(let id):
            if pending.contains(where: { $0.id == id }) {
                lastToolEnd = at
                pending.removeAll { $0.id == id }
            }
            resolve(id: id, at: at)
        case .needs(let reason, let act, let id):
            startTurn(at)
            needs.removeAll { $0.id != nil && $0.id == id }
            needs.append(Need(id: id, reason: reason, activity: act, at: at))
        case .resolved(let id):
            if let id { resolve(id: id, at: at) } else if !needs.isEmpty {
                needs.removeAll()
                workingFrom = at
            }
        case .softTurnEnd:
            if turnActive { softEndAt = at }
        case .turnEnd(let aborted):
            finishTurn(at, aborted: aborted)
        case .subagentStart(let id):
            subagents.insert(id)
        case .subagentEnd(let id):
            subagents.remove(id)
        case .note:
            break
        }
    }

    /// What the card shows, beyond what the robot acts out.
    public func detail(id: String) -> AgentDetail {
        journal.detail(id: id)
    }

    /// Claude Code's `~/.claude/sessions/<pid>.json`. Applied only when it changes.
    public mutating func apply(status new: ClaudeStatus) {
        hasStatus = true
        if !new.cwd.isEmpty { cwd = new.cwd }
        guard new != status else { return }
        let old = status
        status = new
        let at = new.updatedAt
        tick(at)
        lastEvent = max(lastEvent ?? at, at)
        if new.status != old?.status || new.waitingFor != old?.waitingFor {
            switch new.status {
            case "busy":
                statusIdleAt = nil
                startTurn(at)
            case "idle":
                if turnActive { statusIdleAt = at }
            default: break
            }
            if let reason = new.need {
                startTurn(at)
                statusNeed = Need(id: nil, reason: reason, activity: nil, at: statusNeed?.at ?? at)
            } else if statusNeed != nil {
                statusNeed = nil
                workingFrom = at
            }
        }
    }

    /// Materialises the endings that are defined by silence.
    public mutating func tick(_ now: Date) {
        guard turnActive else { return }
        if let s = softEndAt, pending.isEmpty, needs.isEmpty, now.timeIntervalSince(s) >= timing.softEndQuiet {
            finishTurn(s, aborted: false)
            return
        }
        if let i = statusIdleAt, now.timeIntervalSince(i) >= timing.statusSettle {
            finishTurn(i, aborted: false)
            return
        }
        let quiet = lastEvent.map { now.timeIntervalSince($0) } ?? 0
        if let q = quietEnd, !hasStatus, pending.isEmpty, needs.isEmpty, quiet >= q, let last = lastEvent {
            finishTurn(last, aborted: false)
            return
        }
        if pending.isEmpty, needs.isEmpty, statusNeed == nil, quiet >= timing.staleTurn, let last = lastEvent {
            finishTurn(last, aborted: true)
        }
    }

    mutating func startTurn(_ at: Date) {
        guard !turnActive else { return }
        turnActive = true
        turnStart = at
        workingFrom = at
        turnAborted = false
        lastActivity = nil
        lastToolEnd = nil
    }

    mutating func finishTurn(_ at: Date, aborted: Bool) {
        statusIdleAt = nil
        softEndAt = nil
        guard turnActive else { return }
        turnActive = false
        turnEnd = at
        turnAborted = aborted
        pending.removeAll()
        subagents.removeAll()
        needs.removeAll()
        if !aborted {
            let day = Calendar.current.dateComponents([.year, .month, .day], from: at)
            if day != tasksDay {
                tasksDay = day
                tasksDone = 0
            }
            tasksDone += 1
        }
    }

    mutating func resolve(id: String, at: Date) {
        let before = needs.count
        needs.removeAll { $0.id == id }
        if needs.count != before { workingFrom = at }
    }

    // MARK: View

    /// What the robot shows at `now`. `childSince` answers "has this agent
    /// started a process since this date?" (nil when it cannot tell).
    public mutating func view(
        id: String, project: String, path: String?, now: Date,
        childSince: (Date) -> Bool? = { _ in nil }
    ) -> AgentView {
        tick(now)
        var v = AgentView(
            id: id, provider: provider, project: project, path: path,
            phase: .idle, kind: nil, activity: nil, activityPlain: nil, reason: nil,
            phaseSince: (firstEvent ?? now).ms, workingSince: nil,
            tasksDone: tasksToday(now), hat: nil
        )

        if let need = openNeed(now) ?? guessedNeed(now, childSince) {
            v.phase = .needsYou
            v.reason = need.reason
            v.phaseSince = need.at.ms
            v.workingSince = turnStart?.ms
            if need.reason == .permission, let act = need.activity ?? pending.last(where: { $0.activity != nil })?.activity ?? lastActivity {
                v.activity = act.ask
                v.activityPlain = act.askPlain
            }
            return v
        }

        if turnActive {
            let act = currentActivity(now)
            v.phase = .working
            v.kind = act.kind
            v.activity = act.text
            v.activityPlain = act.plain
            v.phaseSince = (workingFrom ?? turnStart ?? now).ms
            v.workingSince = turnStart?.ms
            return v
        }

        let end = turnEnd ?? firstEvent ?? now
        if let e = turnEnd, !turnAborted, now.timeIntervalSince(e) < timing.doneFor {
            v.phase = .done
            v.phaseSince = e.ms
            return v
        }
        let quietFrom = max(lastEvent ?? end, end)
        if now.timeIntervalSince(quietFrom) >= timing.sleepAfter {
            v.phase = .asleep
            v.phaseSince = quietFrom.addingTimeInterval(timing.sleepAfter).ms
            return v
        }
        v.phase = .idle
        if let e = turnEnd, !turnAborted {
            v.phaseSince = e.addingTimeInterval(timing.doneFor).ms
        } else {
            v.phaseSince = end.ms
        }
        return v
    }

    func tasksToday(_ now: Date) -> Int {
        Calendar.current.dateComponents([.year, .month, .day], from: now) == tasksDay ? tasksDone : 0
    }

    func openNeed(_ now: Date) -> Need? {
        if let s = statusNeed { return s }
        return needs.first { now.timeIntervalSince($0.at) >= timing.flicker }
    }

    func guessedNeed(_ now: Date, _ childSince: (Date) -> Bool?) -> Need? {
        guard guessesPermission, !hasStatus, !bypass, turnActive, subagents.isEmpty,
              let p = pending.last, let act = p.activity
        else { return nil }
        let quietFrom = max(lastEvent ?? p.at, p.at)
        guard now.timeIntervalSince(quietFrom) >= timing.guessAfter else { return nil }
        let guess = Need(id: p.id, reason: .permission, activity: act, at: quietFrom.addingTimeInterval(timing.guessAfter))
        if act.viaShell {
            // Long commands are normal. Only a command that never started a
            // process is waiting on someone.
            return childSince(p.at.addingTimeInterval(-1)) == false ? guess : nil
        }
        // In-process file tools finish in well under a second unless something stops them.
        return act.kind == .typing || act.kind == .reading ? guess : nil
    }

    func currentActivity(_ now: Date) -> Activity {
        if !subagents.isEmpty {
            let n = subagents.count
            return n == 1 ? Describe.helper : Activity(.delegating, "running \(n) helpers", "running \(n) helpers")
        }
        if let d = pending.last(where: { $0.activity?.kind == .delegating }), let act = d.activity {
            let n = pending.filter { $0.activity?.kind == .delegating }.count
            return n == 1 ? act : Activity(.delegating, "running \(n) helpers", "running \(n) helpers")
        }
        if let p = pending.last(where: { $0.activity != nil }), let act = p.activity { return act }
        if !pending.isEmpty, let act = lastActivity { return act }
        if let act = lastActivity, let t = lastToolEnd, now.timeIntervalSince(t) < timing.linger { return act }
        return .thinking
    }
}
