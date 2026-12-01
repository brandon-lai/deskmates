import Darwin
import Foundation

/// Where each agent keeps its logs. Tests point this at a fixture HOME.
public struct AgentPaths: Sendable {
    public var home: URL
    public var claude: URL { home.appending(path: ".claude", directoryHint: .isDirectory) }
    public var codex: URL { home.appending(path: ".codex", directoryHint: .isDirectory) }
    public var copilot: URL { home.appending(path: ".copilot", directoryHint: .isDirectory) }

    public init(home: URL = FileManager.default.homeDirectoryForCurrentUser) {
        self.home = home
    }

    /// Claude names a project folder after its cwd with every
    /// non-alphanumeric character turned into "-".
    public static func claudeSlug(_ cwd: String) -> String {
        String(cwd.unicodeScalars.map { ($0.isASCII && CharacterSet.alphanumerics.contains($0)) ? Character($0) : "-" })
    }
}

/// A session found on disk.
struct Found {
    var id: String
    var provider: Provider
    var key: String
    var log: URL?
    var cwd: String?
    var status: URL?
    var pid: pid_t?
    var title: String?
}

/// Watches every agent's logs and publishes one `AgentView` per live session.
/// Read-only: it never installs hooks or touches an agent's configuration.
@MainActor
public final class Monitor {
    final class Session {
        let id: String
        let provider: Provider
        let order: Int
        var key: String
        var tail: LogTail?
        var status: URL?
        var pid: pid_t?
        var cwd: String?
        /// The repo this session has been working in, once known.
        var root: String?
        /// A name the agent keeps outside its log (Copilot's workspace.yaml).
        var title: String?
        var tracker: Tracker
        /// Notes folded from the part of the log before the tail started.
        var prefix: Journal?
        var backfilling = false

        init(_ f: Found, order: Int) {
            id = f.id
            provider = f.provider
            self.order = order
            key = f.key
            tail = f.log.map { LogTail(url: $0) }
            status = f.status
            pid = f.pid
            cwd = f.cwd
            title = f.title
            tracker = Monitor.makeTracker(f.provider)
        }
    }

    public let paths: AgentPaths
    public var onChange: (([AgentView]) -> Void)?
    public private(set) var views: [AgentView] = []
    /// Sessions asleep for this long are left off the shelf until they wake.
    public var hideAfter: TimeInterval = 3 * 3600
    public var discoverEvery: TimeInterval = 2

    var sessions: [String: Session] = [:]
    var nextOrder = 0
    var procs = Processes([])
    var codexMeta: [String: (cwd: String?, sub: Bool)] = [:]
    var codexCLI: [String: [pid_t]] = [:]
    var codexDaemons: [pid_t] = []
    var lastDiscovery = Date.distantPast
    var loop: Task<Void, Never>?
    var gitRoots: [String: String?] = [:]
    lazy var homePath = paths.home.path(percentEncoded: false).replacingOccurrences(of: "/$", with: "", options: .regularExpression)

    public init(paths: AgentPaths = AgentPaths()) {
        self.paths = paths
    }

    nonisolated static func makeTracker(_ p: Provider) -> Tracker {
        var t = Tracker(provider: p)
        switch p {
        case .claude:
            t.guessesPermission = true
            t.quietEnd = 60
        case .codex:
            t.guessesPermission = true
        case .copilot:
            break
        }
        return t
    }

    public func start(every interval: Duration = .milliseconds(500)) {
        stop()
        loop = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                self.step(Date())
                try? await Task.sleep(for: interval)
            }
        }
    }

    public func stop() {
        loop?.cancel()
        loop = nil
    }

    public func step(_ now: Date) {
        if now.timeIntervalSince(lastDiscovery) >= discoverEvery {
            discover(now)
            lastDiscovery = now
        }
        poll(now)
    }

    // MARK: Polling

    func poll(_ now: Date) {
        for s in sessions.values {
            if let tail = s.tail {
                for line in tail.read() {
                    guard let o = decodeLine(line) else { continue }
                    s.tracker.apply(Monitor.parse(s.provider, o))
                }
            }
            if let url = s.status, let st = ClaudeStatus.read(url) {
                s.tracker.apply(status: st)
            }
        }
        let next = sessions.values.sorted { $0.order < $1.order }.compactMap { s -> AgentView? in
            guard !s.tracker.isSubagentLog else { return nil }
            let (project, path) = names(projectDir(s))
            let v = s.tracker.view(id: s.id, project: project, path: path, now: now, childSince: probe(s))
            if v.phase == .asleep, now.timeIntervalSince(s.tracker.lastActive ?? now) > hideAfter { return nil }
            return v
        }
        if next != views {
            views = next
            onChange?(next)
        }
    }

    /// What the card shows for one agent, or nil once it has left the shelf.
    /// The first call for a long log also starts reading back past where the
    /// tail began, for the request and plan; later calls include what it found.
    public func detail(_ id: String) -> AgentDetail? {
        guard let s = sessions[id] else { return nil }
        if s.prefix == nil, !s.backfilling, let tail = s.tail, tail.startOffset > 0 { backfill(s, tail) }
        var j = s.tracker.journal
        if let p = s.prefix { j = j.merged(over: p) }
        var d = j.detail(id: id)
        if d.title == nil { d.title = s.title }
        return d
    }

    /// How far back before the tail a card looks.
    nonisolated static let backfillSpan: UInt64 = 48 << 20

    nonisolated static func markers(_ p: Provider) -> [Data] {
        let m: [String]
        switch p {
        case .claude: m = [#""role":"user","content":""#, #""role":"user","content":[{"type":"text""#, "ai-title", "away_summary", "TodoWrite", "TaskUpdate", "Task #"]
        case .codex: m = [#""UserMessage""#, #""user_message""#, "update_plan"]
        case .copilot: m = [#""user.message""#, "todos", "report_intent"]
        }
        return m.map { Data($0.utf8) }
    }

    func backfill(_ s: Session, _ tail: LogTail) {
        s.backfilling = true
        let url = tail.url, end = tail.startOffset, provider = s.provider, key = s.key, id = s.id
        Task.detached(priority: .utility) {
            let from = end > Monitor.backfillSpan ? end - Monitor.backfillSpan : 0
            var j = Journal()
            for line in LogTail.lines(url, from: from, to: end, markers: Monitor.markers(provider)) {
                guard let o = decodeLine(line) else { continue }
                for e in Monitor.parse(provider, o) {
                    if case .note(let n) = e.event { j.apply(n, at: e.at) }
                }
            }
            let found = j
            await MainActor.run { [weak self] in
                guard let self, let s = self.sessions[id], s.key == key else { return }
                s.prefix = found
                s.backfilling = false
            }
        }
    }

    nonisolated static func parse(_ p: Provider, _ o: [String: Any]) -> [Stamped] {
        switch p {
        case .claude: ClaudeParser().parse(o)
        case .codex: CodexParser().parse(o)
        case .copilot: CopilotParser().parse(o)
        }
    }

    /// The folder a robot is named after. Agents are often started from a
    /// parent folder (home, ~/Dev) and then work inside one repo there; name
    /// them after that repo rather than the folder they were started in.
    func projectDir(_ s: Session) -> String? {
        guard let cwd = s.tracker.cwd ?? s.cwd, !cwd.isEmpty else { return nil }
        if let root = gitRoot(cwd) { return root }
        for t in s.tracker.touched.reversed() {
            let abs = absolute(t.path, cwd: t.cwd ?? cwd)
            if let root = gitRoot(abs), root.hasPrefix(cwd == "/" ? "/" : cwd + "/") {
                s.root = root
                break
            }
        }
        return s.root ?? cwd
    }

    func absolute(_ p: String, cwd: String) -> String {
        var path = p
        if path == "~" || path.hasPrefix("~/") {
            path = homePath + path.dropFirst()
        } else if !path.hasPrefix("/") {
            path = cwd + "/" + path
        }
        return (path as NSString).standardizingPath
    }

    /// Nearest enclosing folder with a `.git`, never home itself (dotfile repos).
    func gitRoot(_ path: String) -> String? {
        let fm = FileManager.default
        var dir = path
        var isDir: ObjCBool = false
        if !(fm.fileExists(atPath: dir, isDirectory: &isDir) && isDir.boolValue) {
            dir = (dir as NSString).deletingLastPathComponent
        }
        var seen: [String] = []
        var found: String?
        while dir.count > 1, dir != homePath {
            if let cached = gitRoots[dir] {
                found = cached
                break
            }
            seen.append(dir)
            if fm.fileExists(atPath: dir + "/.git") {
                found = dir
                break
            }
            dir = (dir as NSString).deletingLastPathComponent
        }
        for d in seen { gitRoots[d] = .some(found) }
        return found
    }

    func names(_ cwd: String?) -> (String, String?) {
        let home = homePath
        guard let cwd, !cwd.isEmpty else { return ("terminal", nil) }
        if cwd == home { return ("home", "~") }
        let path = cwd.hasPrefix(home + "/") ? "~" + cwd.dropFirst(home.count) : cwd
        return (Describe.base(cwd), path)
    }

    /// Has this agent started a process since a date? nil when unknown.
    func probe(_ s: Session) -> (Date) -> Bool? {
        let procs = self.procs
        switch s.provider {
        case .claude:
            guard let pid = s.pid else { return { _ in nil } }
            return { procs.hasDescendant(of: pid, since: $0) }
        case .codex:
            let owners = (s.tracker.cwd ?? s.cwd).flatMap { codexCLI[$0] } ?? codexDaemons
            guard !owners.isEmpty else { return { _ in nil } }
            return { since in owners.contains { procs.hasDescendant(of: $0, since: since) } }
        case .copilot:
            return { _ in nil }
        }
    }

    // MARK: Discovery

    func discover(_ now: Date) {
        procs = Processes.snapshot()
        let found = discoverClaude(now) + discoverCodex(now) + discoverCopilot()
        let ids = Set(found.map(\.id))
        sessions = sessions.filter { ids.contains($0.key) }
        for f in found {
            if let s = sessions[f.id] {
                if s.key != f.key {
                    // Same terminal, new conversation (/clear, /resume).
                    s.key = f.key
                    s.tail = f.log.map { LogTail(url: $0) }
                    s.tracker = Monitor.makeTracker(f.provider)
                    s.prefix = nil
                    s.backfilling = false
                } else if s.tail?.url != f.log {
                    s.tail = f.log.map { LogTail(url: $0) }
                    s.prefix = nil
                    s.backfilling = false
                }
                s.status = f.status
                s.pid = f.pid
                if f.cwd != nil { s.cwd = f.cwd }
                if f.title != nil { s.title = f.title }
            } else {
                sessions[f.id] = Session(f, order: nextOrder)
                nextOrder += 1
            }
        }
    }

    func list(_ dir: URL) -> [URL] {
        (try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: [.contentModificationDateKey], options: [.skipsHiddenFiles])) ?? []
    }

    func modified(_ url: URL) -> Date? {
        (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
    }

    func discoverClaude(_ now: Date) -> [Found] {
        let sessionsDir = paths.claude.appending(path: "sessions")
        let projects = paths.claude.appending(path: "projects")
        var isDir: ObjCBool = false
        if FileManager.default.fileExists(atPath: sessionsDir.path(percentEncoded: false), isDirectory: &isDir), isDir.boolValue {
            return list(sessionsDir).filter { $0.pathExtension == "json" }.compactMap { url in
                guard let st = ClaudeStatus.read(url), Processes.alive(st.pid) else { return nil }
                if let k = st.kind, k != "interactive" { return nil }
                return Found(id: "claude-\(st.pid)", provider: .claude, key: st.sessionId,
                             log: claudeTranscript(cwd: st.cwd, session: st.sessionId, projects: projects),
                             cwd: st.cwd, status: url, pid: st.pid)
            }
        }
        // Claude Code before session files: follow recently written transcripts.
        guard !procs.named("claude").isEmpty else { return [] }
        var out: [Found] = []
        for dir in list(projects) {
            for file in list(dir) where file.pathExtension == "jsonl" {
                guard let m = modified(file), now.timeIntervalSince(m) < 600 else { continue }
                let sid = file.deletingPathExtension().lastPathComponent
                out.append(Found(id: "claude-\(sid)", provider: .claude, key: sid, log: file))
            }
        }
        return out
    }

    func claudeTranscript(cwd: String, session: String, projects: URL) -> URL {
        let expected = projects.appending(path: AgentPaths.claudeSlug(cwd)).appending(path: "\(session).jsonl")
        if FileManager.default.fileExists(atPath: expected.path(percentEncoded: false)) { return expected }
        for dir in list(projects) {
            let f = dir.appending(path: "\(session).jsonl")
            if FileManager.default.fileExists(atPath: f.path(percentEncoded: false)) { return f }
        }
        return expected
    }

    func discoverCodex(_ now: Date) -> [Found] {
        codexCLI = [:]
        codexDaemons = []
        for p in procs.named("codex") {
            var buf = [CChar](repeating: 0, count: Int(MAXPATHLEN) * 4)
            let n = proc_pidpath(p.pid, &buf, UInt32(buf.count))
            let path = n > 0 ? String(decoding: buf.prefix(Int(n)).map { UInt8(bitPattern: $0) }, as: UTF8.self) : ""
            if path.contains("app-server") {
                codexDaemons.append(p.pid)
            } else if let cwd = Processes.cwd(p.pid) {
                codexCLI[cwd, default: []].append(p.pid)
            }
        }
        let root = paths.codex.appending(path: "sessions")
        var files: [(URL, Date)] = []
        let cal = Calendar.current
        for back in 0..<7 {
            guard let day = cal.date(byAdding: .day, value: -back, to: now) else { continue }
            let c = cal.dateComponents([.year, .month, .day], from: day)
            let dir = root.appending(path: String(format: "%04d/%02d/%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0))
            for f in list(dir) where f.pathExtension == "jsonl" {
                if let m = modified(f) { files.append((f, m)) }
            }
        }
        files.sort { $0.1 > $1.1 }
        var unclaimed = codexCLI.mapValues(\.count)
        var out: [Found] = []
        for (f, m) in files {
            let meta = codexMeta(f)
            if meta.sub { continue }
            let age = now.timeIntervalSince(m)
            var alive = false
            if let c = meta.cwd, let n = unclaimed[c], n > 0 {
                unclaimed[c] = n - 1
                alive = true
            } else if !codexDaemons.isEmpty, age < 1800 {
                alive = true
            } else if age < 120 {
                alive = true
            }
            guard alive else { continue }
            let key = f.deletingPathExtension().lastPathComponent
            out.append(Found(id: "codex-\(key)", provider: .codex, key: key, log: f, cwd: meta.cwd))
        }
        return out
    }

    func codexMeta(_ f: URL) -> (cwd: String?, sub: Bool) {
        let k = f.path(percentEncoded: false)
        if let m = codexMeta[k] { return m }
        var m: (cwd: String?, sub: Bool) = (nil, false)
        if let line = LogTail.firstLine(f), let o = decodeLine(line), let p = o["payload"] as? [String: Any] {
            m.cwd = p["cwd"] as? String
            m.sub = (p["thread_source"] as? String) == "subagent" || p["parent_thread_id"] is String
                || (p[path: "source", "subagent"] != nil)
        }
        codexMeta[k] = m
        return m
    }

    func discoverCopilot() -> [Found] {
        let root = paths.copilot.appending(path: "session-state")
        var out: [Found] = []
        for dir in list(root) {
            let names = (try? FileManager.default.contentsOfDirectory(atPath: dir.path(percentEncoded: false))) ?? []
            let pids = names.compactMap { n -> pid_t? in
                guard n.hasPrefix("inuse."), n.hasSuffix(".lock") else { return nil }
                return pid_t(n.dropFirst(6).dropLast(5))
            }
            guard let pid = pids.first(where: Processes.alive) else { continue }
            let id = dir.lastPathComponent
            let ws = workspace(dir.appending(path: "workspace.yaml"))
            out.append(Found(id: "copilot-\(id)", provider: .copilot, key: id,
                             log: dir.appending(path: "events.jsonl"),
                             cwd: ws["cwd"], pid: pid, title: ws["name"].flatMap { Clean.text($0, max: 80) }))
        }
        return out
    }

    /// The top-level `key: value` lines of Copilot's workspace.yaml.
    func workspace(_ url: URL) -> [String: String] {
        guard let text = try? String(contentsOf: url, encoding: .utf8) else { return [:] }
        var out: [String: String] = [:]
        for line in text.split(separator: "\n") {
            guard let first = line.first, !first.isWhitespace, let colon = line.firstIndex(of: ":") else { continue }
            let key = String(line[..<colon])
            guard key == "cwd" || key == "name" else { continue }
            var v = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
            if v.count >= 2, let q = v.first, q == "\"" || q == "'", v.last == q { v = String(v.dropFirst().dropLast()) }
            if !v.isEmpty { out[key] = v }
        }
        return out
    }
}
