import Foundation

/// Reads one JSON line from a provider's log and returns what it means.
public protocol LogParser: Sendable {
    func parse(_ line: [String: Any]) -> [Stamped]
}

extension Dictionary where Key == String, Value == Any {
    subscript(path keys: String...) -> Any? {
        var cur: Any? = self
        for k in keys {
            guard let d = cur as? [String: Any] else { return nil }
            cur = d[k]
        }
        return cur
    }

    func string(_ keys: String...) -> String? {
        var cur: Any? = self
        for k in keys {
            guard let d = cur as? [String: Any] else { return nil }
            cur = d[k]
        }
        return cur as? String
    }
}

func jsonObject(_ text: String?) -> [String: Any]? {
    guard let data = text?.data(using: .utf8) else { return nil }
    return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
}

// MARK: - Claude Code

/// `~/.claude/projects/<cwd-slug>/<session>.jsonl`. Needs-you comes from the
/// session file Claude writes beside it (see `ClaudeStatus`); the JSONL gives the
/// activity and the turn boundaries.
public struct ClaudeParser: LogParser {
    public init() {}

    static let reading: Set<String> = ["Read", "NotebookRead"]
    static let delegating: Set<String> = ["Task", "Agent"]

    static func describe(_ name: String, _ input: [String: Any]) -> Activity {
        let path = input["file_path"] as? String ?? input["notebook_path"] as? String ?? input["path"] as? String
        switch name {
        case "Edit", "MultiEdit", "NotebookEdit": return Describe.editing(path)
        case "Write": return Describe.writing(path)
        case "Read", "NotebookRead": return Describe.reading(path)
        case "Grep": return Describe.searching(input["pattern"] as? String)
        case "Glob", "LS": return Describe.finding(input["pattern"] as? String)
        case "Bash", "BashOutput": return Describe.shell(input["command"] as? String ?? "")
        case "WebFetch": return Describe.fetching(input["url"] as? String)
        case "WebSearch": return Describe.webSearch
        case "Task", "Agent": return Describe.helper
        case "TodoWrite", "TaskCreate", "TaskUpdate", "EnterPlanMode": return Describe.planning
        case "ExitPlanMode": return Activity(.thinking, "sharing a plan", "sharing a plan")
        case "AskUserQuestion": return Activity(.thinking, "asking you", "asking you")
        default:
            if name.hasPrefix("mcp__") {
                let tool = name.split(separator: "_", omittingEmptySubsequences: true).last.map(String.init) ?? name
                return Describe.using(tool)
            }
            return Describe.using(name)
        }
    }

    static func touched(_ name: String, _ input: [String: Any]) -> String? {
        if name == "Bash", let c = input["command"] as? String { return Describe.cdTarget(c) }
        return input["file_path"] as? String ?? input["notebook_path"] as? String ?? input["path"] as? String
    }

    public func parse(_ o: [String: Any]) -> [Stamped] {
        guard let at = Stamp.parse(o["timestamp"]) else { return [] }
        var out: [Stamped] = []
        if let cwd = o["cwd"] as? String { out.append(Stamped(at, .cwd(cwd))) }
        if (o["isSidechain"] as? Bool) == true { return out }
        switch o["type"] as? String {
        case "permission-mode":
            out.append(Stamped(at, .permissionMode(bypass: (o["permissionMode"] as? String) == "bypassPermissions")))
        case "system":
            if (o["subtype"] as? String) == "turn_duration" { out.append(Stamped(at, .turnEnd(aborted: false))) }
        case "user":
            if (o["isMeta"] as? Bool) == true { break }
            let content = o[path: "message", "content"]
            if let text = content as? String {
                out.append(Stamped(at, Self.userText(text)))
            } else if let items = content as? [[String: Any]] {
                var prompted = false
                for item in items {
                    switch item["type"] as? String {
                    case "tool_result":
                        if let id = item["tool_use_id"] as? String { out.append(Stamped(at, .toolEnd(id: id))) }
                    case "text":
                        if !prompted, let t = item["text"] as? String {
                            out.append(Stamped(at, Self.userText(t)))
                            prompted = true
                        }
                    case "image":
                        if !prompted { out.append(Stamped(at, .prompt)); prompted = true }
                    default: break
                    }
                }
            }
        case "assistant":
            guard let items = o[path: "message", "content"] as? [[String: Any]] else { break }
            for item in items {
                switch item["type"] as? String {
                case "tool_use":
                    guard let id = item["id"] as? String, let name = item["name"] as? String else { continue }
                    let input = item["input"] as? [String: Any] ?? [:]
                    let act = Self.describe(name, input)
                    out.append(Stamped(at, .toolStart(id: id, act)))
                    if let t = Self.touched(name, input) { out.append(Stamped(at, .touched(t))) }
                    if name == "AskUserQuestion" { out.append(Stamped(at, .needs(.question, nil, id: id))) }
                default:
                    out.append(Stamped(at, .progress))
                }
            }
        default: break
        }
        return out
    }

    static func userText(_ text: String) -> AgentEvent {
        if text.hasPrefix("[Request interrupted") { return .turnEnd(aborted: true) }
        if text.hasPrefix("<local-command") || text.hasPrefix("<command-name>/clear") { return .progress }
        return .prompt
    }
}

/// `~/.claude/sessions/<pid>.json`: Claude Code keeps `status` (busy, idle,
/// waiting) and `waitingFor` ("permission prompt", "input needed", …) current.
public struct ClaudeStatus: Equatable, Sendable {
    public var pid: Int32
    public var sessionId: String
    public var cwd: String
    public var status: String
    public var waitingFor: String?
    public var updatedAt: Date
    /// "interactive" for a terminal session; SDK and print-mode runs say otherwise.
    public var kind: String?

    public init(pid: Int32, sessionId: String, cwd: String, status: String, waitingFor: String?, updatedAt: Date, kind: String? = "interactive") {
        self.pid = pid
        self.sessionId = sessionId
        self.cwd = cwd
        self.status = status
        self.waitingFor = waitingFor
        self.updatedAt = updatedAt
        self.kind = kind
    }

    public static func read(_ url: URL) -> ClaudeStatus? {
        guard let data = try? Data(contentsOf: url),
              let o = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let pid = (o["pid"] as? NSNumber)?.int32Value,
              let sid = o["sessionId"] as? String
        else { return nil }
        let ms = (o["statusUpdatedAt"] as? NSNumber)?.doubleValue ?? (o["updatedAt"] as? NSNumber)?.doubleValue
        return ClaudeStatus(
            pid: pid,
            sessionId: sid,
            cwd: o["cwd"] as? String ?? "",
            status: o["status"] as? String ?? "",
            waitingFor: o["waitingFor"] as? String,
            updatedAt: ms.map { Date(timeIntervalSince1970: $0 / 1000) } ?? Date(),
            kind: o["kind"] as? String
        )
    }

    /// What the robot should do about `waitingFor`. A settings dialog the user
    /// opened themselves is not the agent asking for anything.
    public var need: NeedReason? {
        guard status == "waiting" else { return nil }
        switch waitingFor {
        case "dialog open": return nil
        case "permission prompt", "sandbox request", "worker request": return .permission
        default: return .question
        }
    }
}

// MARK: - Codex

/// `~/.codex/sessions/YYYY/MM/DD/rollout-*.jsonl`.
public struct CodexParser: LogParser {
    public init() {}

    static func firstMatch(_ pattern: String, in s: String) -> String? {
        guard let re = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]),
              let m = re.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)),
              m.numberOfRanges > 1, let r = Range(m.range(at: 1), in: s)
        else { return nil }
        return String(s[r])
    }

    static func unescape(_ s: String) -> String {
        s.replacingOccurrences(of: "\\n", with: "\n")
            .replacingOccurrences(of: "\\\"", with: "\"")
            .replacingOccurrences(of: "\\'", with: "'")
            .replacingOccurrences(of: "\\\\", with: "\\")
    }

    static func patchFile(_ s: String) -> String? {
        firstMatch(#"\*\*\* (?:Update|Add|Delete) File: ([^\n\\]+)"#, in: s)
    }

    /// Codex's `exec` tool takes JavaScript that calls `tools.exec_command`,
    /// `tools.apply_patch` and friends. A patch applies in milliseconds, so a
    /// script that also runs a command spends its time (and asks for approval)
    /// on the command: caption it by that.
    static func describeScript(_ js: String) -> Activity {
        let cmd = js.range(of: "exec_command")
        if cmd == nil, js.contains("apply_patch") {
            return Describe.editing(patchFile(js))
        }
        if cmd != nil {
            if let c = firstMatch(#"exec_command\(\s*\{[^}]*?\bcmd\s*:\s*"((?:[^"\\]|\\.)*)""#, in: js)
                ?? firstMatch(#"exec_command\(\s*\{[^}]*?\bcmd\s*:\s*'((?:[^'\\]|\\.)*)'"#, in: js)
                ?? firstMatch(#"exec_command\(\s*\{[^}]*?\bcmd\s*:\s*`([^`]*)`"#, in: js)
            {
                return Describe.shell(unescape(c))
            }
            return Activity(.running, "running a command", "running a command")
        }
        if js.contains("web.search") || js.contains("web_search") || js.contains("search_query") { return Describe.webSearch }
        if js.contains("view_image") { return Activity(.reading, "looking at an image", "looking at an image") }
        return Activity(.running, "running a script", "running a script")
    }

    static func describe(name: String, namespace: String?, args: [String: Any], raw: String) -> Activity? {
        switch name {
        case "exec": return describeScript(raw)
        case "wait", "write_stdin": return nil
        case "exec_command":
            return Describe.shell(args["cmd"] as? String ?? "")
        case "shell", "local_shell", "container.exec":
            if let parts = args["command"] as? [String] {
                if parts.count >= 3, ["bash", "zsh", "sh", "/bin/bash", "/bin/zsh", "/bin/sh"].contains(parts[0]) { return Describe.shell(parts[2]) }
                return Describe.shell(parts.joined(separator: " "))
            }
            return Describe.shell(args["command"] as? String ?? "")
        case "apply_patch": return Describe.editing(patchFile(raw))
        case "view_image": return Activity(.reading, "looking at an image", "looking at an image")
        case "web_search", "search_query": return Describe.webSearch
        case "update_plan": return Describe.planning
        case "spawn_agent", "followup_task", "send_message", "wait_agent", "interrupt_agent": return Describe.helper
        case "js" where namespace == "mcp__cua_repl": return Activity(.running, "using the browser", "using the browser")
        default: return Describe.using(name)
        }
    }

    static func touched(name: String, args: [String: Any], raw: String) -> String? {
        if let w = args["workdir"] as? String { return w }
        if let c = args["cmd"] as? String, let t = Describe.cdTarget(c) { return t }
        if name == "exec" || name == "apply_patch" {
            if let w = firstMatch(#"\bworkdir\s*:\s*["'`]([^"'`]+)["'`]"#, in: raw) { return w }
            if let f = patchFile(raw) { return f }
            if let c = firstMatch(#"\bcmd\s*:\s*["'`]\s*cd\s+([^\s&;"'`]+)"#, in: raw) { return c }
        }
        return nil
    }

    public func parse(_ o: [String: Any]) -> [Stamped] {
        guard let at = Stamp.parse(o["timestamp"]) else { return [] }
        guard let p = o["payload"] as? [String: Any] else { return [] }
        let type = p["type"] as? String
        switch o["type"] as? String {
        case "session_meta":
            var out: [Stamped] = []
            if let cwd = p["cwd"] as? String { out.append(Stamped(at, .cwd(cwd))) }
            if (p["thread_source"] as? String) == "subagent" || p["parent_thread_id"] is String {
                out.append(Stamped(at, .subagentLog))
            }
            return out
        case "turn_context":
            guard let policy = p["approval_policy"] as? String else { return [] }
            return [Stamped(at, .permissionMode(bypass: policy == "never"))]
        case "event_msg":
            switch type {
            case "task_started": return [Stamped(at, .prompt)]
            case "task_complete": return [Stamped(at, .turnEnd(aborted: false))]
            case "turn_aborted": return [Stamped(at, .turnEnd(aborted: true))]
            case "item_completed":
                guard let item = p["item"] as? [String: Any] else { return [Stamped(at, .progress)] }
                switch item["type"] as? String {
                case "UserMessage": return [Stamped(at, .resolved(id: nil))]
                case "SubAgentActivity":
                    let id = item["agent_thread_id"] as? String ?? item["id"] as? String ?? "?"
                    switch item["kind"] as? String {
                    case "started": return [Stamped(at, .subagentStart(id: id))]
                    case "completed", "interrupted", "failed", "closed": return [Stamped(at, .subagentEnd(id: id))]
                    default: return [Stamped(at, .progress)]
                    }
                default: return [Stamped(at, .progress)]
                }
            default: return [Stamped(at, .progress)]
            }
        case "response_item":
            switch type {
            case "function_call", "custom_tool_call", "local_shell_call":
                guard let id = p["call_id"] as? String ?? p["id"] as? String else { return [] }
                let name = p["name"] as? String ?? (type == "local_shell_call" ? "local_shell" : "tool")
                let raw = p["input"] as? String ?? p["arguments"] as? String ?? ""
                let args = jsonObject(p["arguments"] as? String) ?? (p["action"] as? [String: Any]) ?? [:]
                let act = Self.describe(name: name, namespace: p["namespace"] as? String, args: args, raw: raw)
                var out = [Stamped(at, .toolStart(id: id, act))]
                if let t = Self.touched(name: name, args: args, raw: raw) { out.append(Stamped(at, .touched(t))) }
                if name.hasPrefix("request_user_input") {
                    // The async form returns at once and the question stays open
                    // until the user replies, so it is not tied to the call id.
                    out.append(Stamped(at, .needs(.question, nil, id: name.hasSuffix("_async") ? nil : id)))
                }
                return out
            case "function_call_output", "custom_tool_call_output", "local_shell_call_output":
                guard let id = p["call_id"] as? String else { return [] }
                return [Stamped(at, .toolEnd(id: id))]
            default:
                return [Stamped(at, .progress)]
            }
        default:
            return []
        }
    }
}

// MARK: - Copilot CLI

/// `~/.copilot/session-state/<session>/events.jsonl`. Permission prompts are
/// logged as `permission.requested` / `permission.completed`.
public struct CopilotParser: LogParser {
    public init() {}

    static func describe(_ name: String, _ args: [String: Any]) -> Activity {
        let path = args["path"] as? String ?? args["file_path"] as? String
        switch name {
        case "edit", "str_replace", "str_replace_editor", "apply_patch", "write": return Describe.editing(path)
        case "create": return Describe.writing(path)
        case "view", "read", "read_file": return Describe.reading(path)
        case "grep", "rg", "search": return Describe.searching(args["pattern"] as? String ?? args["query"] as? String)
        case "glob": return Describe.finding(args["pattern"] as? String)
        case "bash", "shell", "powershell": return Describe.shell(args["command"] as? String ?? "")
        case "read_bash", "write_bash", "read_powershell", "write_powershell":
            return Activity(.running, "running a command", "running a command")
        case "web_fetch", "fetch": return Describe.fetching(args["url"] as? String)
        case "web_search": return Describe.webSearch
        case "task", "read_agent", "write_agent": return Describe.helper
        case "ask_user": return Activity(.thinking, "asking you", "asking you")
        case "sql", "update_todo", "report_intent", "think": return Describe.planning
        default:
            let tool = name.split(separator: "-").last.map(String.init) ?? name
            return Describe.using(tool)
        }
    }

    static func describe(permission r: [String: Any]) -> Activity? {
        switch r["kind"] as? String {
        case "shell": return Describe.shell(r["fullCommandText"] as? String ?? "")
        case "write": return Describe.editing(r["fileName"] as? String ?? r["path"] as? String)
        case "read": return Describe.reading(r["path"] as? String)
        case "url": return Describe.fetching(r["url"] as? String)
        case "mcp", "custom-tool": return Describe.using(r["toolName"] as? String ?? "a tool")
        default: return nil
        }
    }

    public func parse(_ o: [String: Any]) -> [Stamped] {
        guard let at = Stamp.parse(o["timestamp"]) else { return [] }
        let data = o["data"] as? [String: Any] ?? [:]
        let type = o["type"] as? String ?? ""
        // A sub-agent's own events carry its agentId; the parent shows it as
        // delegating. Its permission prompts still need the user.
        let fromChild = o["agentId"] != nil
        switch type {
        case "permission.requested":
            let r = data["permissionRequest"] as? [String: Any] ?? [:]
            return [Stamped(at, .needs(.permission, Self.describe(permission: r), id: data["requestId"] as? String))]
        case "permission.completed":
            return [Stamped(at, .resolved(id: data["requestId"] as? String))]
        case "subagent.started":
            return [Stamped(at, .subagentStart(id: data["toolCallId"] as? String ?? o["agentId"] as? String ?? "?"))]
        case "subagent.completed", "subagent.failed":
            return [Stamped(at, .subagentEnd(id: data["toolCallId"] as? String ?? o["agentId"] as? String ?? "?"))]
        default: break
        }
        if fromChild { return [Stamped(at, .progress)] }
        switch type {
        case "session.start", "session.resume":
            if let cwd = data.string("context", "cwd") { return [Stamped(at, .cwd(cwd))] }
            return []
        case "user.message", "assistant.turn_start":
            return [Stamped(at, .prompt)]
        case "assistant.turn_end":
            return [Stamped(at, .softTurnEnd)]
        case "tool.execution_start":
            guard let id = data["toolCallId"] as? String else { return [] }
            let name = data["toolName"] as? String ?? "tool"
            let args = data["arguments"] as? [String: Any] ?? [:]
            var out = [Stamped(at, .toolStart(id: id, Self.describe(name, args)))]
            let cd = (args["command"] as? String).flatMap(Describe.cdTarget)
            if let t = cd ?? args["path"] as? String ?? args["file_path"] as? String { out.append(Stamped(at, .touched(t))) }
            if name == "ask_user" { out.append(Stamped(at, .needs(.question, nil, id: id))) }
            return out
        case "tool.execution_complete":
            guard let id = data["toolCallId"] as? String else { return [] }
            return [Stamped(at, .toolEnd(id: id))]
        case "session.task_complete":
            return [Stamped(at, .turnEnd(aborted: false))]
        case "abort", "session.shutdown":
            return [Stamped(at, .turnEnd(aborted: true))]
        default:
            return [Stamped(at, .progress)]
        }
    }
}
