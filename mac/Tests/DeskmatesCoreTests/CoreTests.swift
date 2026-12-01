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

// MARK: - The card

extension Tracker {
    func card() -> AgentDetail { detail(id: "x") }
}

@Suite struct Card {
    @Test func claudeRequestSaidAndPlan() {
        var t = Tracker(provider: .claude)
        t.feed(ClaudeParser(), [
            #"{"type":"ai-title","aiTitle":"Discount codes at checkout"}"#,
            #"{"type":"user","timestamp":"\#(iso(0))","message":{"role":"user","content":"Add **discount codes** to checkout and make sure tax is right"}}"#,
            #"{"type":"assistant","timestamp":"\#(iso(1))","message":{"content":[{"type":"thinking","thinking":"","signature":"abc"},{"type":"text","text":"I'll read the cart first."},{"type":"tool_use","id":"t1","name":"TodoWrite","input":{"todos":[{"content":"Read the cart","status":"completed","activeForm":"Reading the cart"},{"content":"Apply the code before tax","status":"in_progress","activeForm":"Applying the code"},{"content":"Run the tests","status":"pending","activeForm":"Running the tests"}]}}]}}"#,
            #"{"type":"user","timestamp":"\#(iso(2))","isCompactSummary":true,"message":{"role":"user","content":"This session is being continued from a previous conversation that ran out of context."}}"#,
        ])
        let d = t.card()
        #expect(d.title == "Discount codes at checkout")
        #expect(d.task == "Add discount codes to checkout and make sure tax is right")
        #expect(d.thought == "I'll read the cart first.")
        #expect(d.thoughtKind == "said")
        #expect(d.plan.map(\.status) == [.done, .active, .pending])
        #expect(d.plan[1].text == "Apply the code before tax")
        // The untimed title and the empty thinking block leave timing alone.
        #expect(t.at(1).phaseSince == at(0).ms)
    }

    @Test func claudeTasksAndSlashCommand() {
        var t = Tracker(provider: .claude)
        t.feed(ClaudeParser(), [
            #"{"type":"user","timestamp":"\#(iso(0))","message":{"role":"user","content":"<command-name>/build</command-name>\n<command-message>build</command-message>\n<command-args>~/Downloads/spec.pdf</command-args>"}}"#,
            #"{"type":"assistant","timestamp":"\#(iso(1))","message":{"content":[{"type":"tool_use","id":"c1","name":"TaskCreate","input":{"subject":"Write the parser","description":"x"}}]}}"#,
            #"{"type":"user","timestamp":"\#(iso(2))","message":{"role":"user","content":[{"type":"tool_result","tool_use_id":"c1","content":"Task #1 created successfully: Write the parser"}]}}"#,
            #"{"type":"assistant","timestamp":"\#(iso(3))","message":{"content":[{"type":"tool_use","id":"c2","name":"TaskUpdate","input":{"taskId":"1","status":"in_progress"}}]}}"#,
            #"{"type":"system","subtype":"away_summary","timestamp":"\#(iso(4))","content":"The parser is half done."}"#,
        ])
        let d = t.card()
        #expect(d.task == "/build ~/Downloads/spec.pdf")
        #expect(d.plan == [PlanItem(id: "1", text: "Write the parser", status: .active)])
        #expect(d.recap == "The parser is half done.")
    }

    @Test func codexConversationAndPlan() {
        var t = Tracker(provider: .codex)
        t.feed(CodexParser(), [
            #"{"timestamp":"\#(iso(0))","type":"event_msg","payload":{"type":"item_completed","item":{"type":"UserMessage","content":[{"type":"text","text":"Make the sync retry with backoff"}]}}}"#,
            #"{"timestamp":"\#(iso(1))","type":"response_item","payload":{"type":"reasoning","summary":[{"type":"summary_text","text":"**Planning the retry**\n\nIt needs jitter so clients don't stampede."}]}}"#,
            #"{"timestamp":"\#(iso(2))","type":"response_item","payload":{"type":"function_call","name":"update_plan","call_id":"p1","arguments":"{\"plan\":[{\"step\":\"Read sync.rs\",\"status\":\"completed\"},{\"step\":\"Add backoff\",\"status\":\"in_progress\"}]}"}}"#,
            #"{"timestamp":"\#(iso(3))","type":"response_item","payload":{"type":"message","role":"user","content":[{"type":"input_text","text":"<environment_context>x</environment_context>"}]}}"#,
        ])
        let d = t.card()
        #expect(d.task == "Make the sync retry with backoff")
        #expect(d.thought == "Planning the retry. It needs jitter so clients don't stampede.")
        #expect(d.thoughtKind == "reasoning")
        #expect(d.plan.map(\.text) == ["Read sync.rs", "Add backoff"])
        #expect(d.plan.map(\.status) == [.done, .active])
    }

    @Test func copilotThoughtsIntentsAndSources() {
        var t = Tracker(provider: .copilot)
        t.feed(CopilotParser(), [
            #"{"type":"user.message","timestamp":"\#(iso(0))","data":{"content":"Fix the flaky login test [image: copilot-image-3a1206.png] please"}}"#,
            #"{"type":"user.message","timestamp":"\#(iso(1))","data":{"content":"Background agent finished","source":"agent-123"}}"#,
            #"{"type":"assistant.message","timestamp":"\#(iso(2))","data":{"content":"Checking the test first.","reasoningText":"The test races the session cookie.","toolRequests":[{"toolCallId":"b1","name":"bash","intentionSummary":"Run the login test 20 times"},{"toolCallId":"v1","name":"view","intentionSummary":"view the file at /Users/me/app/login.ts."}]}}"#,
            #"{"type":"tool.execution_start","timestamp":"\#(iso(3))","data":{"toolCallId":"v1","toolName":"view","arguments":{"path":"/Users/me/app/login.ts"}}}"#,
            #"{"type":"tool.execution_start","timestamp":"\#(iso(4))","data":{"toolCallId":"b1","toolName":"bash","arguments":{"command":"npm test -- login"}}}"#,
            #"{"type":"user.message","timestamp":"\#(iso(5))","data":{"content":"continue"}}"#,
        ])
        let d = t.card()
        #expect(d.task == "Fix the flaky login test [image] please")
        #expect(d.followUp == "continue")
        #expect(d.thought == "The test races the session cookie.")
        #expect(d.thoughtKind == "reasoning")
        #expect(d.steps.map(\.text) == ["running npm test", "reading login.ts"])
        #expect(d.steps.map(\.intent) == ["Run the login test 20 times", nil])
    }

    @Test func copilotTodosTable() {
        let q = """
        INSERT INTO todos (id, title, description, status) VALUES ('a', 'Write the parser', 'it''s big; really', 'done'), ('b', 'Test it', NULL, 'in_progress'), ('c', 'Ship it', 'x', 'pending');
        UPDATE todos SET status = 'done' WHERE id IN ('b', 'c'); DELETE FROM todos WHERE id = 'a';
        UPDATE todos SET status='in_progress' WHERE status = 'pending'
        """
        var j = Journal()
        for n in TodoSQL.notes(q) { j.apply(n, at: at(0)) }
        #expect(j.plan == [PlanItem(id: "b", text: "Test it", status: .done), PlanItem(id: "c", text: "Ship it", status: .done)])
    }

    @Test func liveChangesLandOnThePlanFoundFurtherBack() {
        var prefix = Journal()
        prefix.apply(.request("Build the whole thing from the spec"), at: at(0))
        prefix.apply(.planItem(id: "a", text: "Read the spec", status: .active), at: at(1))
        prefix.apply(.planItem(id: "b", text: "Build it", status: .pending), at: at(1))
        var live = Journal()
        live.apply(.planItem(id: "a", text: nil, status: .done), at: at(5))
        live.apply(.planItem(id: "b", text: nil, status: .active), at: at(6))
        live.apply(.request("go on"), at: at(7))
        let d = live.merged(over: prefix).detail(id: "x")
        #expect(d.task == "Build the whole thing from the spec")
        #expect(d.followUp == "go on")
        #expect(d.plan.map(\.status) == [.done, .active])
    }

    @Test func briefFromTheLog() {
        var v = AgentView(id: "x", provider: .claude, project: "p", path: nil, phase: .working, kind: .typing,
                          activity: "editing cart.tsx", activityPlain: "editing a file", reason: nil,
                          phaseSince: 0, workingSince: 0, tasksDone: 0, hat: nil)
        var d = AgentDetail(id: "x")
        d.plan = [PlanItem(id: "1", text: "Read the cart", status: .done), PlanItem(id: "2", text: "apply the code before tax", status: .active)]
        #expect(Brief.compose(v, d) == "On step 2 of 2: Apply the code before tax. Right now it's editing cart.tsx.")
        v.phase = .needsYou
        v.reason = .permission
        v.activity = "run git push"
        #expect(Brief.compose(v, d) == "It's waiting for your OK to run git push.")
    }

    @Test func cleanClipsAtAWord() {
        #expect(Clean.text("## Plan\n- one\n- two", max: 100) == "Plan one two")
        #expect(Clean.text("alpha beta gamma delta", max: 12) == "alpha beta…")
        #expect(Clean.text("   ", max: 10) == nil)
    }
}

@Suite struct ModelLines {
    @Test func neverClaimsTheAgentNeedsYouWhenItDoesnt() {
        #expect(!ModelLine.plausible("It's running the tests and needs your OK to push.", .working))
        #expect(!ModelLine.plausible("It's waiting for you to review the page.", .working))
        #expect(ModelLine.plausible("It's waiting for your OK to run git push.", .needsYou))
        #expect(ModelLine.plausible("It's editing preview.ts to drop the overlay.", .working))
    }

    @Test func composesDoingAndAUsefulReason() {
        #expect(ModelLine.compose(doing: "Editing preview.ts", why: "to find where the overlay is drawn.") == "It's editing preview.ts to find where the overlay is drawn.")
        // A reason that repeats the doing, or the agent talking to itself, is dropped.
        #expect(ModelLine.compose(doing: "verifying the Vercel URL serves the revision", why: "to verify the Vercel URL serves the revision") == "It's verifying the Vercel URL serves the revision.")
        #expect(ModelLine.compose(doing: "wiring the card into the site", why: "to fix it, I'll only query the model") == "It's wiring the card into the site.")
    }

    @Test func rejectsEchoesAndFragments() {
        #expect(ModelLine.compose(doing: "using fetch copilot cli d…", why: "to find a skill") == nil)
        #expect(ModelLine.compose(doing: "busy working on its own", why: "to be busy") == nil)
        #expect(ModelLine.compose(doing: "I'm checking the corners", why: "") == nil)
        #expect(ModelLine.tidy("I'm sorry, but I cannot assist with that request.") == nil)
    }
}

@Suite struct CopilotTodoStatements {
    func plan(_ sql: String...) -> [PlanItem] {
        var j = Journal()
        for q in sql { for n in TodoSQL.notes(q) { j.apply(n, at: at(0)) } }
        return j.plan
    }

    @Test func clearingAndBulkUpdates() {
        let insert = "INSERT INTO todos (id, title, status) VALUES ('a', 'Read', 'done'), ('b', 'Build', 'in_progress'), ('c', 'Ship', 'pending')"
        #expect(plan(insert, "DELETE FROM todos").isEmpty)
        #expect(plan(insert, "UPDATE todos SET status = 'done' WHERE status != 'done'").allSatisfy { $0.status == .done })
        #expect(plan(insert, "UPDATE todos SET status='done'").allSatisfy { $0.status == .done })
        #expect(plan(insert, "DELETE FROM todos WHERE status = 'done'").map(\.id) == ["b", "c"])
    }

    @Test func whereInsideQuotesAndCallsInValues() {
        let insert = "INSERT INTO todos (id, title, status, created_at) VALUES ('a', 'Read', 'pending', datetime('now')), ('b', 'Build', 'pending', datetime('now'))"
        #expect(plan(insert).map(\.id) == ["a", "b"])
        let p = plan(insert, "UPDATE todos SET description = 'Fixed where the panel was', status = 'done' WHERE id = 'a'")
        #expect(p.first?.status == .done)
        #expect(p.last?.status == .pending)
    }

    @Test func aNewTaskRetiresAFinishedPlanFoundFurtherBack() {
        var prefix = Journal()
        prefix.apply(.request("Build the storefront from the spec"), at: at(0))
        prefix.apply(.plan([PlanItem(id: "a", text: "Read the spec", status: .done)]), at: at(1))
        prefix.apply(.intent(call: nil, "Shipping the storefront"), at: at(2))
        var live = Journal()
        live.apply(.request("Now add dark mode to the settings page"), at: at(10))
        let d = live.merged(over: prefix).detail(id: "x")
        #expect(d.task == "Now add dark mode to the settings page")
        #expect(d.plan.isEmpty)
        #expect(d.intent == nil)
    }
}
