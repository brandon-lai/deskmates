import Foundation

/// Cleans log text for the card: one paragraph, no markdown markers, clipped
/// at a word boundary.
public enum Clean {
    public static func text(_ s: String, max: Int) -> String? {
        var t = s
        // A leading bold title ("**Planning the fix**\n\nI need to…") becomes a sentence.
        if let m = t.range(of: #"^\s*\*\*([^*\n]+)\*\*\s*\n"#, options: .regularExpression) {
            let title = t[m].trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "**", with: "")
            let end = title.last.map { ".!?:".contains($0) } == true ? "" : "."
            t = title + end + " " + t[m.upperBound...]
        }
        // [label](https://…) keeps the label.
        t = t.replacingOccurrences(of: #"\[([^\]]+)\]\([^)\s]+\)"#, with: "$1", options: .regularExpression)
        t = t.replacingOccurrences(of: "**", with: "")
            .replacingOccurrences(of: "__", with: "")
            .replacingOccurrences(of: "`", with: "")
            .replacingOccurrences(of: #"(?m)^\s{0,3}(#{1,6}|[-*•]|\d+[.)])\s+"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return nil }
        return clip(t, max)
    }

    public static func clip(_ t: String, _ max: Int) -> String {
        guard t.count > max else { return t }
        var cut = String(t.prefix(max - 1))
        if let space = cut.lastIndex(of: " "), cut.distance(from: cut.startIndex, to: space) > max / 2 {
            cut = String(cut[..<space])
        }
        return cut.trimmingCharacters(in: CharacterSet(charactersIn: " ,;:-")) + "…"
    }

    /// Splits after ". ", "! " and "? ".
    public static func sentences(_ t: String) -> [String] {
        var out: [String] = []
        var cur = ""
        let a = Array(t)
        for (i, c) in a.enumerated() {
            cur.append(c)
            if ".!?".contains(c), i + 1 == a.count || a[i + 1] == " " {
                out.append(cur.trimmingCharacters(in: .whitespaces))
                cur = ""
            }
        }
        let rest = cur.trimmingCharacters(in: .whitespaces)
        if !rest.isEmpty { out.append(rest) }
        return out
    }

    /// Text the person typed, as opposed to context a harness injected.
    static func request(_ s: String) -> String? {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.isEmpty || t.hasPrefix("<") || t.hasPrefix("[Request interrupted") || t.hasPrefix("Caveat:") { return nil }
        // "[image: copilot-image-3a1206.png]", "[Image #2]": the file name says nothing.
        let images = t.replacingOccurrences(of: #"\[(?:image|Image)(?:[: #][^\]]*)?\]"#, with: " [image] ", options: .regularExpression)
        return text(images, max: 420)
    }

    /// Copilot fills in "view the file at /long/path." for file tools. Those say
    /// less than the caption does, so only intents the agent wrote are kept.
    static func intent(_ s: String) -> String? {
        let low = s.lowercased()
        for filler in [" the file at ", " the directory at ", " the folder at ", " files at ", " file at /"] where low.contains(filler) { return nil }
        return text(s, max: 120)
    }

    /// "Read the file, then patch it" counts; "continue" and "yes" don't.
    static func isTask(_ s: String) -> Bool {
        s.split(whereSeparator: \.isWhitespace).count >= 4 || s.count >= 28
    }
}

// MARK: - Copilot's todos table

/// Copilot CLI keeps its plan in a SQLite `todos` table it writes through its
/// `sql` tool. Reads the INSERT, UPDATE and DELETE statements that touch it.
enum TodoSQL {
    static func notes(_ query: String) -> [Note] {
        statements(query).flatMap(parse)
    }

    /// Splits on semicolons outside quotes.
    static func statements(_ q: String) -> [String] {
        var out: [String] = []
        var cur = ""
        var quoted = false
        for c in q {
            if c == "'" { quoted.toggle() }
            if c == ";" && !quoted {
                out.append(cur)
                cur = ""
            } else {
                cur.append(c)
            }
        }
        out.append(cur)
        return out.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
    }

    static func groups(_ pattern: String, _ s: String) -> [String]? {
        guard let re = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators]),
              let m = re.firstMatch(in: s, range: NSRange(s.startIndex..., in: s))
        else { return nil }
        return (1..<m.numberOfRanges).map { i in Range(m.range(at: i), in: s).map { String(s[$0]) } ?? "" }
    }

    /// SQL literals in order: quoted strings (with '' escapes), numbers, NULL.
    /// `(`, `)` and `,` come back as their own tokens.
    static func tokens(_ s: String) -> [String?] {
        var out: [String?] = []
        let a = Array(s)
        var i = 0
        while i < a.count {
            let c = a[i]
            if c == "'" {
                var v = ""
                i += 1
                while i < a.count {
                    if a[i] == "'" {
                        if i + 1 < a.count, a[i + 1] == "'" {
                            v.append("'")
                            i += 2
                            continue
                        }
                        break
                    }
                    v.append(a[i])
                    i += 1
                }
                out.append(v)
                i += 1
            } else if c == "(" || c == ")" || c == "," {
                out.append(String(c))
                i += 1
            } else if c.isWhitespace {
                i += 1
            } else {
                var v = ""
                while i < a.count, !a[i].isWhitespace, !"(),".contains(a[i]) {
                    v.append(a[i])
                    i += 1
                }
                out.append(v.uppercased() == "NULL" ? nil : v)
            }
        }
        return out
    }

    static func quotedList(_ s: String) -> [String] {
        tokens(s).compactMap { $0 }.filter { !["(", ")", ","].contains($0) }
    }

    static func parse(_ st: String) -> [Note] {
        if let g = groups(#"^INSERT\s+(?:OR\s+\w+\s+)?INTO\s+todos\s*\(([^)]*)\)\s*VALUES\s*(.*)$"#, st) {
            let cols = g[0].split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
            var rows: [[String?]] = []
            var row: [String?] = []
            var depth = 0
            for tok in tokens(g[1]) {
                switch tok {
                case "(":
                    depth += 1
                    if depth == 1 { row = [] }
                case ")":
                    if depth == 1 { rows.append(row) }
                    depth = max(0, depth - 1)
                case ",":
                    continue
                default:
                    // A call such as datetime('now') counts as one value: its name.
                    if depth == 1 { row.append(tok) }
                }
            }
            return rows.compactMap { r in
                func col(_ name: String) -> String? {
                    guard let i = cols.firstIndex(of: name), i < r.count else { return nil }
                    return r[i]
                }
                guard let id = col("id"), let title = col("title") else { return nil }
                return .planItem(id: id, text: Clean.text(title, max: 140) ?? title, status: PlanStatus(log: col("status") ?? "pending"))
            }
        }
        if let body = groups(#"^UPDATE\s+todos\s+SET\s+(.*)$"#, st)?.first {
            let (set, cond) = splitWhere(body)
            let status = groups(#"(?:^|[\s,])status\s*=\s*'([^']*)'"#, set)?.first.map(PlanStatus.init(log:))
            let title = groups(#"(?:^|[\s,])title\s*=\s*'((?:[^']|'')*)'"#, set)?.first.map { $0.replacingOccurrences(of: "''", with: "'") }
            guard let cond else { return status.map { [.planStatus(nil, $0)] } ?? [] }
            if let match = statusMatch(cond) { return status.map { [.planStatus(match, $0)] } ?? [] }
            guard status != nil || title != nil else { return [] }
            return ids(cond).map { .planItem(id: $0, text: title, status: status) }
        }
        if let body = groups(#"^DELETE\s+FROM\s+todos\b(.*)$"#, st)?.first {
            guard let cond = splitWhere(body).1 else { return [.plan([])] }
            if let match = statusMatch(cond) { return [.planRemoveWhere(match)] }
            return ids(cond).map { .planRemove(id: $0) }
        }
        return []
    }

    /// Splits "a = 'x where y' WHERE id = 'b'" at the WHERE outside quotes.
    static func splitWhere(_ s: String) -> (String, String?) {
        let a = Array(s)
        var quoted = false
        var i = 0
        while i < a.count {
            if a[i] == "'" { quoted.toggle() }
            if !quoted, i + 5 <= a.count, String(a[i..<i + 5]).uppercased() == "WHERE",
               i == 0 || a[i - 1].isWhitespace, i + 5 == a.count || a[i + 5].isWhitespace {
                return (String(a[..<i]).trimmingCharacters(in: .whitespaces), String(a[(i + 5)...]).trimmingCharacters(in: .whitespaces))
            }
            i += 1
        }
        return (s.trimmingCharacters(in: .whitespaces), nil)
    }

    /// "status != 'done'" and the like.
    static func statusMatch(_ cond: String) -> StatusMatch? {
        guard let g = groups(#"^\s*status\s*(=|==|!=|<>)\s*'([^']*)'\s*$"#, cond) else { return nil }
        return StatusMatch(PlanStatus(log: g[1]), equal: g[0] == "=" || g[0] == "==")
    }

    static func ids(_ whereClause: String) -> [String] {
        if let one = groups(#"^\s*id\s*=\s*'([^']*)'\s*$"#, whereClause)?.first { return [one] }
        if let list = groups(#"^\s*id\s+IN\s*\(([^)]*)\)\s*$"#, whereClause)?.first { return quotedList(list) }
        return []
    }
}

// MARK: - Journal

/// The running record behind an agent's card: its task, plan, latest thought
/// and recent steps. Folded from `Note`s and tool starts.
public struct Journal: Sendable {
    struct Said: Sendable {
        var text: String
        var at: Date
    }

    var title: String?
    var task: Said?
    var followUp: Said?
    var reasoning: Said?
    var said: Said?
    var recap: Said?
    var intent: String?
    var plan: [PlanItem] = []
    /// Whether a whole plan arrived. Until one does, plan changes (and new
    /// tasks, which retire a finished plan) are kept so they can be replayed
    /// over a plan found further back in the log.
    var planReplaced = false
    enum Patch: Sendable {
        case note(Note)
        case newTask
    }
    var planPatches: [Patch] = []
    var steps: [AgentDetail.Step] = []
    var intents: [String: String] = [:]
    var intentOrder: [String] = []

    static let maxSteps = 6
    static let maxPlan = 40

    mutating func apply(_ n: Note, at: Date) {
        switch n {
        case .request(let t):
            if Clean.isTask(t) {
                task = Said(text: t, at: at)
                followUp = nil
                retireFinishedPlan()
                if !planReplaced { keep(.newTask) }
                intent = nil
            } else {
                followUp = Said(text: t, at: at)
            }
        case .thought(let t):
            reasoning = Said(text: t, at: at)
        case .said(let t):
            said = Said(text: t, at: at)
        case .plan(let items):
            plan = items
            planReplaced = true
            planPatches = []
        case .planItem(let id, let text, let status):
            keep(.note(n))
            if let i = plan.firstIndex(where: { $0.id == id }) {
                if let text { plan[i].text = text }
                if let status { plan[i].status = status }
            } else if let text {
                plan.append(PlanItem(id: id, text: text, status: status ?? .pending))
            }
        case .planRemove(let id):
            keep(.note(n))
            plan.removeAll { $0.id == id }
        case .planStatus(let match, let status):
            keep(.note(n))
            for i in plan.indices where match?.matches(plan[i].status) ?? true { plan[i].status = status }
        case .planRemoveWhere(let match):
            keep(.note(n))
            plan.removeAll { match.matches($0.status) }
        case .intent(let call, let t):
            guard let call else {
                intent = t
                return
            }
            intents[call] = t
            intentOrder.append(call)
            if intentOrder.count > 32 { intents[intentOrder.removeFirst()] = nil }
        case .title(let t):
            title = t
        case .recap(let t):
            recap = Said(text: t, at: at)
        }
    }

    /// A finished plan belongs to the last task.
    mutating func retireFinishedPlan() {
        if !plan.isEmpty, plan.allSatisfy({ $0.status == .done }) { plan = [] }
    }

    mutating func keep(_ p: Patch) {
        guard !planReplaced else { return }
        planPatches.append(p)
        if planPatches.count > 400 { planPatches.removeFirst(planPatches.count - 400) }
    }

    /// This journal laid over one folded from earlier in the same log.
    func merged(over prefix: Journal) -> Journal {
        var m = self
        m.title = title ?? prefix.title
        if task == nil {
            m.task = prefix.task
            m.followUp = followUp ?? prefix.followUp
        }
        if !planReplaced {
            m.plan = prefix.plan
            m.planReplaced = prefix.planReplaced
            m.planPatches = []
            for p in planPatches {
                switch p {
                case .note(let n): m.apply(n, at: .distantPast)
                case .newTask: m.retireFinishedPlan()
                }
            }
        }
        m.reasoning = reasoning ?? prefix.reasoning
        m.said = said ?? prefix.said
        m.recap = recap ?? prefix.recap
        // A new task makes the old task's intent stale.
        m.intent = task == nil ? (intent ?? prefix.intent) : intent
        return m
    }

    mutating func started(_ call: String, _ act: Activity, at: Date) {
        let intent = intents[call]
        if let last = steps.last, last.text == act.text, last.intent == intent { return }
        steps.append(AgentDetail.Step(text: act.text, plain: act.plain, intent: intent, kind: act.kind, at: at.ms))
        if steps.count > Self.maxSteps { steps.removeFirst(steps.count - Self.maxSteps) }
    }

    func detail(id: String) -> AgentDetail {
        var d = AgentDetail(id: id)
        d.title = title
        // Only short messages so far: the latest one is the task.
        d.task = task?.text ?? followUp?.text
        d.taskAt = (task ?? followUp)?.at.ms
        d.followUp = task == nil ? nil : followUp?.text
        d.plan = Self.trim(plan)
        // Reasoning wins a tie: it's the "why" behind what was said with it.
        if let r = reasoning, r.at >= (said?.at ?? .distantPast) {
            (d.thought, d.thoughtAt, d.thoughtKind) = (r.text, r.at.ms, "reasoning")
        } else if let s = said {
            (d.thought, d.thoughtAt, d.thoughtKind) = (s.text, s.at.ms, "said")
        }
        d.intent = intent
        // A recap is only news if nothing was asked since.
        if let r = recap, r.at >= (task?.at ?? .distantPast) { d.recap = r.text }
        d.steps = steps.reversed()
        return d
    }

    /// Long plans keep every unfinished item and the most recent finished ones.
    static func trim(_ plan: [PlanItem]) -> [PlanItem] {
        guard plan.count > maxPlan else { return plan }
        let open = plan.filter { $0.status != .done }
        let keepDone = Set(plan.filter { $0.status == .done }.suffix(max(0, maxPlan - open.count)).map(\.id))
        return plan.filter { $0.status != .done || keepDone.contains($0.id) }
    }
}

// MARK: - Summary from the log

/// The card's "Now" line when no on-device model is available: one or two
/// sentences assembled from the state, the plan and the agent's stated intent.
public enum Brief {
    public static func compose(_ v: AgentView, _ d: AgentDetail) -> String {
        let total = d.plan.count
        let doneCount = d.plan.filter { $0.status == .done }.count
        let active = d.plan.first { $0.status == .active }
        let position = active.flatMap { a in d.plan.firstIndex(of: a).map { $0 + 1 } }

        switch v.phase {
        case .needsYou:
            if v.reason == .question { return "It has a question for you in its terminal." }
            return v.activity.map { "It's waiting for your OK to \($0)." } ?? "It's waiting for your OK in its terminal."
        case .working:
            var s: String
            if let a = active, let n = position {
                s = "On step \(n) of \(total): \(sentence(a.text))"
            } else if let i = d.steps.prefix(2).compactMap(\.intent).first ?? d.intent {
                s = sentence(i)
            } else if v.kind == .thinking || v.activity == nil {
                // Its own reasoning says what it's thinking about better than "thinking".
                if d.thoughtKind == "reasoning", let t = d.thought, let first = firstSentence(t) {
                    s = "Thinking: " + first
                } else {
                    s = "Thinking it through."
                }
            } else {
                s = sentence(v.activity ?? "working")
            }
            if let now = v.activity, active != nil, v.kind != .thinking {
                s += " Right now it's \(now)."
            }
            return s
        case .done:
            if total > 0, doneCount == total { return "Just finished. All \(total) steps are done." }
            return "Just finished a task."
        case .idle:
            if total > 0, doneCount < total { return "Paused with \(total - doneCount) of \(total) steps left. Waiting for you." }
            return "Waiting for its next task."
        case .asleep:
            return "Asleep. It wakes up when you give it a task."
        }
    }

    static func firstSentence(_ t: String) -> String? {
        let end = t.range(of: #"[.!?](\s|$)"#, options: .regularExpression).map { t[..<$0.lowerBound] } ?? Substring(t)
        let s = Clean.clip(String(end), 140)
        return s.isEmpty ? nil : sentence(s)
    }

    /// Capitalised, with a full stop.
    static func sentence(_ s: String) -> String {
        let t = s.trimmingCharacters(in: .whitespaces)
        guard let f = t.first else { return t }
        let body = f.uppercased() + t.dropFirst()
        return ".!?…".contains(body.last!) ? body : body + "."
    }
}

// MARK: - Checking a model's line

/// Checks and assembles what the on-device model writes for the card. The
/// model is small; these keep its slips (a claim that the agent needs you, a
/// prompt read back, a reason that repeats itself) off the card.
public enum ModelLine {
    /// Small models sometimes say the agent is waiting on you when it isn't.
    /// That's the one claim the card must never make wrongly.
    public static func plausible(_ text: String, _ phase: Phase) -> Bool {
        let low = text.lowercased()
        if phase != .needsYou {
            let asks = ["your input", "your ok", "your approval", "your permission", "needs you", "asks you", "asking you", "your answer", "your decision", "needs your"]
            if asks.contains(where: { low.contains($0) }) { return false }
        }
        if phase == .working, low.contains("waiting for you") { return false }
        // Resting agents described as busy: "It's checking…" for one that stopped.
        if phase == .idle || phase == .asleep || phase == .done, low.hasPrefix("it's ") || low.hasPrefix("it is ") {
            return low.contains("waiting") || low.contains("asleep") || low.contains("done") || low.contains("finished")
        }
        return true
    }

    /// "comparing the corners" + "to check it scans" -> "It's comparing the corners to check it scans."
    public static func compose(doing: String, why: String) -> String? {
        func phrase(_ s: String) -> String {
            var t = s.trimmingCharacters(in: .whitespacesAndNewlines)
            for lead in ["It's ", "It is ", "it's ", "it is ", "The agent is ", "the agent is "] where t.hasPrefix(lead) {
                t = String(t.dropFirst(lead.count))
            }
            while let l = t.last, ".!;,".contains(l) { t.removeLast() }
            if let f = t.first, f.isUppercase, !(t.dropFirst().first?.isUppercase ?? false) { t = f.lowercased() + t.dropFirst() }
            return t
        }
        let d = phrase(doing)
        guard !d.isEmpty, words(d).count <= 20, !firstPerson(d) else { return nil }
        let w = keepWhy(phrase(why), after: d) ? phrase(why) : ""
        // An echoed caption ("using fetch copilot cli d…"), a question, or the
        // instructions read back aren't a status.
        let all = (d + " " + w).lowercased()
        if all.contains("…") || all.contains("?") { return nil }
        for echo in ["on its own", "busy working", "the notes", "not waiting", "coding agent"] where all.contains(echo) { return nil }
        return tidy("It's \(d)\(w.isEmpty ? "" : " " + w).")
    }

    public static func words(_ s: String) -> [String] {
        s.lowercased().split { !$0.isLetter && !$0.isNumber && $0 != "'" && $0 != "-" }.map(String.init)
    }

    public static func firstPerson(_ s: String) -> Bool {
        let w = Set(words(s))
        return !w.isDisjoint(with: ["i", "i'm", "i'll", "i've", "i'd", "me", "my", "we", "we'll", "let's"])
    }

    /// A reason earns its place when it adds something: it reads as one, it
    /// isn't the agent talking to itself, and it doesn't say the doing again.
    public static func keepWhy(_ why: String, after doing: String) -> Bool {
        let w = words(why)
        guard let lead = w.first, ["to", "so", "because"].contains(lead), w.count >= 3, w.count <= 16, !firstPerson(why) else { return false }
        if doing.contains(" to ") || doing.contains(" so ") { return false }
        let content = { (list: [String]) in Set(list.filter { $0.count > 3 }) }
        let a = content(w), b = content(words(doing))
        guard !a.isEmpty else { return false }
        return Double(a.intersection(b).count) / Double(a.count) < 0.5
    }

    public static func tidy(_ s: String) -> String? {
        var t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        let low = t.lowercased()
        // Refusals, and the notes echoed back instead of a line about them.
        for bad in ["i'm sorry", "i am sorry", "i cannot", "i can't", "as an ai", "<notes>", "its state:", "the person asked:", "status line"] where low.contains(bad) { return nil }
        for prefix in ["Status:", "Status line:", "Summary:", "Working:", "Now:"] where t.hasPrefix(prefix) {
            t = String(t.dropFirst(prefix.count)).trimmingCharacters(in: .whitespaces)
        }
        if let f = t.first, let l = t.last, "\"“'".contains(f), "\"”'".contains(l), t.count > 2 { t = String(t.dropFirst().dropLast()) }
        guard let cleaned = Clean.text(t, max: 2000) else { return nil }
        // Whole sentences up to about 220 characters; an echo of the prompt's rules is dropped.
        var out = ""
        for sentence in Clean.sentences(cleaned) {
            let low = sentence.lowercased()
            if low.contains("nothing from you") || low.contains("anything from you") { continue }
            if !out.isEmpty, out.count + sentence.count > 220 { break }
            out += (out.isEmpty ? "" : " ") + sentence
        }
        return out.isEmpty ? nil : Clean.clip(out, 240)
    }
}
