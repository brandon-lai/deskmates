import Foundation
import Testing
@testable import DeskmatesCore

let t0 = Date(timeIntervalSince1970: 1_800_000_000)

func at(_ s: Double) -> Date { t0.addingTimeInterval(s) }

func iso(_ s: Double) -> String {
    let f = ISO8601DateFormatter()
    f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    return f.string(from: at(s))
}

func json(_ s: String) -> [String: Any] {
    (try! JSONSerialization.jsonObject(with: Data(s.utf8))) as! [String: Any]
}

extension Tracker {
    mutating func feed(_ parser: some LogParser, _ lines: [String]) {
        for l in lines { apply(parser.parse(json(l))) }
    }

    mutating func at(_ s: Double, probe: @escaping (Date) -> Bool? = { _ in nil }) -> AgentView {
        view(id: "x", project: "p", path: nil, now: DeskmatesCoreTests.at(s), childSince: probe)
    }
}

// MARK: - Captions

@Suite struct Captions {
    @Test(arguments: [
        ("cd /repo && npm run build", "running npm run build"),
        ("git push origin main", "running git push"),
        ("rg -n \"useCart\" src", "searching for useCart"),
        ("cat src/cart.tsx | head -40", "reading cart.tsx"),
        ("FOO=1 pytest -q tests", "running pytest tests"),
        ("cd ~/x && python3 - <<'EOF'\nprint(1)\nEOF", "running python3"),
        ("ls -la", "looking through files"),
        ("", "running a command"),
    ])
    func shell(command: String, caption: String) {
        let a = Describe.shell(command)
        #expect(a.text == caption)
        #expect(a.viaShell)
    }

    @Test func plainHidesNames() {
        #expect(Describe.shell("git push origin main").plain == "running a command")
        #expect(Describe.editing("/a/b/cart.tsx").plain == "editing a file")
    }

    @Test func askTurnsCaptionIntoInfinitive() {
        #expect(Describe.editing("/a/cart.tsx").ask == "edit cart.tsx")
        #expect(Describe.shell("git push").ask == "run git push")
        #expect(Describe.shell("git push").askPlain == "run a command")
    }

    @Test func cdTarget() {
        #expect(Describe.cdTarget("cd ~/Dev/perch && swift build") == "~/Dev/perch")
        #expect(Describe.cdTarget("export A=1; cd 'My App' && ls") == "My App")
        #expect(Describe.cdTarget("npm test && cd x") == nil)
    }

    @Test func codexScript() {
        let js = #"const r = await tools.exec_command({cmd: "cd /r && git status --short", yield_time_ms: 1000}); text(r)"#
        #expect(CodexParser.describeScript(js).text == "running git status")
        let patch = "const r = await tools.apply_patch(\"*** Begin Patch\\n*** Update File: src/cart.tsx\\n@@\")"
        #expect(CodexParser.describeScript(patch).text == "editing cart.tsx")
        #expect(CodexParser.describeScript(patch + "; await tools.exec_command({cmd: \"npm test\"})").text == "running npm test")
    }
}

// MARK: - Claude Code

@Suite struct Claude {
    let p = ClaudeParser()

    func status(_ s: String, _ waiting: String? = nil, _ t: Double) -> ClaudeStatus {
        ClaudeStatus(pid: 1, sessionId: "s", cwd: "/r", status: s, waitingFor: waiting, updatedAt: at(t))
    }

    @Test func permissionComesFromTheStatusFile() {
        var t = Tracker(provider: .claude)
        t.feed(p, [
            #"{"type":"user","timestamp":"\#(iso(0))","cwd":"/r","message":{"role":"user","content":"ship it"}}"#,
            #"{"type":"assistant","timestamp":"\#(iso(2))","cwd":"/r","message":{"content":[{"type":"tool_use","id":"b1","name":"Bash","input":{"command":"git push origin main"}}]}}"#,
        ])
        t.apply(status: status("busy", nil, 0.1))
        #expect(t.at(3).phase == .working)
        #expect(t.at(3).activity == "running git push")

        t.apply(status: status("waiting", "permission prompt", 2.2))
        let v = t.at(4)
        #expect(v.phase == .needsYou)
        #expect(v.reason == .permission)
        #expect(v.activity == "run git push")
        #expect(v.activityPlain == "run a command")
        #expect(v.workingSince == at(0).ms)
        #expect(v.phaseSince == at(2.2).ms)

        t.apply(status: status("busy", nil, 9))
        #expect(t.at(9.5).phase == .working)

        t.feed(p, [
            #"{"type":"user","timestamp":"\#(iso(12))","cwd":"/r","message":{"content":[{"type":"tool_result","tool_use_id":"b1","content":"ok"}]}}"#,
            #"{"type":"system","subtype":"turn_duration","timestamp":"\#(iso(14))","cwd":"/r","durationMs":14000}"#,
        ])
        t.apply(status: status("idle", nil, 14.1))
        let done = t.at(15)
        #expect(done.phase == .done)
        #expect(done.phaseSince == at(14).ms)
        #expect(done.tasksDone == 1)
    }

    @Test func aSettingsDialogIsNotTheAgentAsking() {
        var t = Tracker(provider: .claude)
        t.apply(status: status("waiting", "dialog open", 0))
        #expect(t.at(1).phase != .needsYou)
    }

    @Test func statusIdleEndsATurnTheTranscriptNeverClosed() {
        var t = Tracker(provider: .claude)
        t.feed(p, [#"{"type":"user","timestamp":"\#(iso(0))","cwd":"/r","message":{"content":"hi"}}"#])
        t.apply(status: status("busy", nil, 0))
        t.apply(status: status("idle", nil, 5))
        #expect(t.at(5.5).phase == .working)
        #expect(t.at(7).phase == .done)
        #expect(t.at(7).phaseSince == at(5).ms)
    }

    @Test func askUserQuestionIsAQuestion() {
        var t = Tracker(provider: .claude)
        t.feed(p, [
            #"{"type":"user","timestamp":"\#(iso(0))","cwd":"/r","message":{"content":"plan it"}}"#,
            #"{"type":"assistant","timestamp":"\#(iso(1))","cwd":"/r","message":{"content":[{"type":"tool_use","id":"q1","name":"AskUserQuestion","input":{}}]}}"#,
        ])
        let v = t.at(3)
        #expect(v.phase == .needsYou)
        #expect(v.reason == .question)
        #expect(v.activity == nil)
    }

    @Test func interruptedTurnsDoNotCount() {
        var t = Tracker(provider: .claude)
        t.feed(p, [
            #"{"type":"user","timestamp":"\#(iso(0))","cwd":"/r","message":{"content":"go"}}"#,
            #"{"type":"user","timestamp":"\#(iso(4))","cwd":"/r","message":{"content":[{"type":"text","text":"[Request interrupted by user]"}]}}"#,
        ])
        let v = t.at(5)
        #expect(v.phase == .idle)
        #expect(v.tasksDone == 0)
    }

    @Test func sidechainRecordsAreIgnored() {
        var t = Tracker(provider: .claude)
        t.feed(p, [#"{"type":"user","isSidechain":true,"timestamp":"\#(iso(0))","cwd":"/r","message":{"content":"sub"}}"#])
        #expect(t.at(1).phase == .idle)
    }

    @Test func linesWithoutTimestampsChangeNothing() {
        var t = Tracker(provider: .claude)
        t.feed(p, [#"{"type":"user","timestamp":"\#(iso(0))","cwd":"/r","message":{"content":"go"}}"#,
                   #"{"type":"system","subtype":"turn_duration","timestamp":"\#(iso(1))","cwd":"/r"}"#,
                   #"{"type":"summary","summary":"x","leafUuid":"u"}"#])
        #expect(t.at(1000).phase == .asleep)
    }
}

// MARK: - Copilot CLI

@Suite struct Copilot {
    let p = CopilotParser()

    func ev(_ type: String, _ t: Double, _ data: String = "{}", agent: String? = nil) -> String {
        let a = agent.map { #","agentId":"\#($0)""# } ?? ""
        return #"{"type":"\#(type)","timestamp":"\#(iso(t))","id":"e","data":\#(data)\#(a)}"#
    }

    func started(_ t: inout Tracker) {
        t.feed(p, [
            ev("user.message", 0, #"{"content":"ship"}"#),
            ev("assistant.turn_start", 0.1),
            ev("tool.execution_start", 1, #"{"toolCallId":"c1","toolName":"bash","arguments":{"command":"git push"}}"#),
        ])
    }

    @Test func permissionShowsAfterTheFlickerGuard() {
        var t = Tracker(provider: .copilot)
        started(&t)
        t.feed(p, [ev("permission.requested", 2, #"{"requestId":"r1","permissionRequest":{"kind":"shell","fullCommandText":"git push origin main","toolCallId":"c1"}}"#)])
        #expect(t.at(2.3).phase == .working)
        let v = t.at(3)
        #expect(v.phase == .needsYou)
        #expect(v.activity == "run git push")
        t.feed(p, [ev("permission.completed", 6, #"{"requestId":"r1","result":{"kind":"approved"}}"#)])
        #expect(t.at(6.5).phase == .working)
        #expect(t.at(6.5).phaseSince == at(6).ms)
    }

    @Test func autoApprovedRequestsNeverShow() {
        var t = Tracker(provider: .copilot)
        started(&t)
        t.feed(p, [
            ev("permission.requested", 2, #"{"requestId":"r1","permissionRequest":{"kind":"read","path":"/r/a"}}"#),
            ev("permission.completed", 2.004, #"{"requestId":"r1","result":{"kind":"approved"},"decisionSource":"host_policy"}"#),
        ])
        #expect(t.at(5).phase == .working)
    }

    @Test func turnEndsAfterQuietNotAtEachModelCall() {
        var t = Tracker(provider: .copilot)
        started(&t)
        t.feed(p, [
            ev("tool.execution_complete", 3, #"{"toolCallId":"c1"}"#),
            ev("assistant.turn_end", 3.01),
            ev("assistant.turn_start", 3.02),
            ev("assistant.message", 6),
            ev("assistant.turn_end", 8),
        ])
        #expect(t.at(9).phase == .working)
        let v = t.at(10.5)
        #expect(v.phase == .done)
        #expect(v.phaseSince == at(8).ms)
        #expect(v.tasksDone == 1)
    }

    @Test func subAgentsDelegate() {
        var t = Tracker(provider: .copilot)
        started(&t)
        t.feed(p, [
            ev("tool.execution_complete", 2, #"{"toolCallId":"c1"}"#),
            ev("tool.execution_start", 3, #"{"toolCallId":"t1","toolName":"task","arguments":{}}"#),
            ev("subagent.started", 3.1, #"{"toolCallId":"t1"}"#),
            ev("tool.execution_start", 4, #"{"toolCallId":"k1","toolName":"view","arguments":{"path":"/r/a.ts"}}"#, agent: "sub1"),
        ])
        let v = t.at(5)
        #expect(v.kind == .delegating)
        #expect(v.activity == "running a helper")
    }

    @Test func abortIsNotATaskDone() {
        var t = Tracker(provider: .copilot)
        started(&t)
        t.feed(p, [ev("abort", 2)])
        #expect(t.at(3).phase == .idle)
        #expect(t.at(3).tasksDone == 0)
    }
}

// MARK: - Codex

@Suite struct Codex {
    let p = CodexParser()

    func line(_ type: String, _ t: Double, _ payload: String) -> String {
        #"{"timestamp":"\#(iso(t))","type":"\#(type)","payload":\#(payload)}"#
    }

    var opening: [String] {
        [
            line("session_meta", 0, #"{"id":"s","cwd":"/r"}"#),
            line("turn_context", 0, #"{"approval_policy":"on-request"}"#),
            line("event_msg", 0.5, #"{"type":"task_started"}"#),
            line("response_item", 1, #"{"type":"function_call","name":"exec_command","arguments":"{\"cmd\":\"npm test\"}","call_id":"c1"}"#),
        ]
    }

    @Test func completeAndAborted() {
        var t = Tracker(provider: .codex)
        t.feed(p, opening)
        #expect(t.at(2).activity == "running npm test")
        t.feed(p, [
            line("response_item", 3, #"{"type":"function_call_output","call_id":"c1","output":"ok"}"#),
            line("event_msg", 4, #"{"type":"task_complete"}"#),
        ])
        #expect(t.at(5).phase == .done)
        #expect(t.at(5).tasksDone == 1)
        #expect(t.cwd == "/r")

        t.feed(p, [line("event_msg", 10, #"{"type":"task_started"}"#), line("event_msg", 12, #"{"type":"turn_aborted"}"#)])
        #expect(t.at(13).phase == .idle)
        #expect(t.at(13).tasksDone == 1)
    }

    @Test func silentCommandWithNoProcessIsAPermissionPrompt() {
        var t = Tracker(provider: .codex)
        t.guessesPermission = true
        t.feed(p, opening)
        #expect(t.at(5, probe: { _ in false }).phase == .working)
        let v = t.at(9, probe: { _ in false })
        #expect(v.phase == .needsYou)
        #expect(v.activity == "run npm test")
        #expect(t.at(9, probe: { _ in true }).phase == .working)
        #expect(t.at(9, probe: { _ in nil }).phase == .working)
    }

    @Test func neverApprovalMeansNoGuess() {
        var t = Tracker(provider: .codex)
        t.guessesPermission = true
        t.feed(p, opening + [line("turn_context", 1.5, #"{"approval_policy":"never"}"#)])
        #expect(t.at(20, probe: { _ in false }).phase == .working)
    }

    @Test func subagentRolloutsAreMarked() {
        var t = Tracker(provider: .codex)
        t.feed(p, [line("session_meta", 0, #"{"id":"s","cwd":"/r","thread_source":"subagent"}"#)])
        #expect(t.isSubagentLog)
    }
}

// MARK: - Timing

@Suite struct Timing {
    @Test func doneThenIdleThenAsleep() {
        var t = Tracker(provider: .codex)
        t.apply([Stamped(at(0), .prompt), Stamped(at(10), .turnEnd(aborted: false))])
        #expect(t.at(30).phase == .done)
        let idle = t.at(60)
        #expect(idle.phase == .idle)
        #expect(idle.phaseSince == at(55).ms)
        let asleep = t.at(10 + 601)
        #expect(asleep.phase == .asleep)
        #expect(asleep.phaseSince == at(610).ms)
    }

    @Test func captionLingersAfterAToolThenThinks() {
        var t = Tracker(provider: .codex)
        t.apply([
            Stamped(at(0), .prompt),
            Stamped(at(1), .toolStart(id: "a", Describe.reading("/r/x.ts"))),
            Stamped(at(2), .toolEnd(id: "a")),
        ])
        #expect(t.at(3).activity == "reading x.ts")
        #expect(t.at(7).kind == .thinking)
    }

    @Test func aTurnTheLogNeverClosedGoesStale() {
        var t = Tracker(provider: .codex)
        t.apply([Stamped(at(0), .prompt), Stamped(at(1), .progress)])
        #expect(t.at(500).phase == .working)
        #expect(t.at(1000).phase == .asleep)
        #expect(t.at(1000).tasksDone == 0)
    }
}

// MARK: - LogTail

@Suite struct Tail {
    func tmp() -> URL {
        FileManager.default.temporaryDirectory.appending(path: "dm-\(UUID().uuidString).jsonl")
    }

    func append(_ url: URL, _ s: String) throws {
        let h = try FileHandle(forWritingTo: url)
        try h.seekToEnd()
        try h.write(contentsOf: Data(s.utf8))
        try h.close()
    }

    @Test func partialLinesWaitForTheirNewline() throws {
        let url = tmp()
        defer { try? FileManager.default.removeItem(at: url) }
        try Data("{\"a\":1}\n{\"b\":".utf8).write(to: url)
        let tail = LogTail(url: url)
        #expect(tail.read().map { String(decoding: $0, as: UTF8.self) } == ["{\"a\":1}"])
        #expect(tail.read().isEmpty)
        try append(url, "2}\n")
        #expect(tail.read().map { String(decoding: $0, as: UTF8.self) } == ["{\"b\":2}"])
    }

    @Test func truncationAndReplacementStartOver() throws {
        let url = tmp()
        defer { try? FileManager.default.removeItem(at: url) }
        try Data("one\ntwo\n".utf8).write(to: url)
        let tail = LogTail(url: url)
        #expect(tail.read().count == 2)
        let h = try FileHandle(forWritingTo: url)
        try h.truncate(atOffset: 0)
        try h.close()
        try append(url, "3\n")
        #expect(tail.read().map { String(decoding: $0, as: UTF8.self) } == ["3"])
        try FileManager.default.removeItem(at: url)
        try Data("new\n".utf8).write(to: url)
        #expect(tail.read().map { String(decoding: $0, as: UTF8.self) } == ["new"])
    }

    @Test func bigFilesStartNearTheEndOnALineBoundary() throws {
        let url = tmp()
        defer { try? FileManager.default.removeItem(at: url) }
        let lines = (0..<100).map { "line-\($0)-" + String(repeating: "x", count: 20) }
        try Data((lines.joined(separator: "\n") + "\n").utf8).write(to: url)
        let tail = LogTail(url: url, window: 200)
        let got = tail.read().map { String(decoding: $0, as: UTF8.self) }
        #expect(got.last == lines.last)
        #expect(got.count < 10)
        #expect(got.allSatisfy { lines.contains($0) })
    }
}

// MARK: - Monitor

@Suite struct Discovery {
    @MainActor @Test func findsLiveSessionsAndNamesThemAfterTheirRepo() throws {
        let fm = FileManager.default
        let home = fm.temporaryDirectory.appending(path: "dm-home-\(UUID().uuidString)")
        defer { try? fm.removeItem(at: home) }
        let h = home.path(percentEncoded: false).replacingOccurrences(of: "/$", with: "", options: .regularExpression)
        let me = getpid()

        // A repo inside a parent folder the agent was started from.
        try fm.createDirectory(atPath: "\(h)/Dev/perch/.git", withIntermediateDirectories: true)

        let cop = home.appending(path: ".copilot/session-state/abc")
        try fm.createDirectory(at: cop, withIntermediateDirectories: true)
        try Data().write(to: cop.appending(path: "inuse.\(me).lock"))
        try Data("cwd: \(h)/Dev\n".utf8).write(to: cop.appending(path: "workspace.yaml"))
        let now = Date()
        func s(_ d: Double) -> String {
            let f = ISO8601DateFormatter()
            f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            return f.string(from: now.addingTimeInterval(d))
        }
        let events = [
            #"{"type":"user.message","timestamp":"\#(s(-5))","data":{}}"#,
            #"{"type":"tool.execution_start","timestamp":"\#(s(-1))","data":{"toolCallId":"c","toolName":"bash","arguments":{"command":"cd \#(h)/Dev/perch && swift build"}}}"#,
        ]
        try Data((events.joined(separator: "\n") + "\n").utf8).write(to: cop.appending(path: "events.jsonl"))

        // A dead session: its lock's pid is gone.
        let dead = home.appending(path: ".copilot/session-state/dead")
        try fm.createDirectory(at: dead, withIntermediateDirectories: true)
        try Data().write(to: dead.appending(path: "inuse.999999.lock"))

        let claude = home.appending(path: ".claude/sessions")
        try fm.createDirectory(at: claude, withIntermediateDirectories: true)
        let st = #"{"pid":\#(me),"sessionId":"s1","cwd":"\#(h)/Dev/perch","status":"waiting","waitingFor":"permission prompt","kind":"interactive","statusUpdatedAt":\#(Int(now.timeIntervalSince1970 * 1000) - 3000)}"#
        try Data(st.utf8).write(to: claude.appending(path: "\(me).json"))

        let m = Monitor(paths: AgentPaths(home: home))
        var published: [[AgentView]] = []
        m.onChange = { published.append($0) }
        m.step(now)

        #expect(m.views.count == 2)
        let c = try #require(m.views.first { $0.provider == .copilot })
        #expect(c.project == "perch")
        #expect(c.path == "~/Dev/perch")
        #expect(c.activity == "running swift build")
        let cl = try #require(m.views.first { $0.provider == .claude })
        #expect(cl.phase == .needsYou)
        #expect(cl.reason == .permission)
        #expect(published.count == 1)

        m.step(now.addingTimeInterval(0.5))
        #expect(published.count == 1)
    }
}
