import Foundation

/// Turns tool calls into captions. Captions are verb-first and lower case,
/// like a status line, and stay short enough for a 136px cubby.
enum Describe {
    static func base(_ path: String) -> String {
        let trimmed = path.hasSuffix("/") ? String(path.dropLast()) : path
        let name = (trimmed as NSString).lastPathComponent
        return name.isEmpty ? trimmed : name
    }

    static func clip(_ s: String, _ n: Int) -> String {
        let one = s.split(whereSeparator: \.isNewline).first.map(String.init) ?? s
        let t = one.trimmingCharacters(in: .whitespaces)
        return t.count <= n ? t : String(t.prefix(n - 1)).trimmingCharacters(in: .whitespaces) + "…"
    }

    static func host(_ url: String) -> String {
        URL(string: url)?.host?.replacingOccurrences(of: "www.", with: "") ?? clip(url, 22)
    }

    static func editing(_ path: String?) -> Activity {
        guard let p = path, !p.isEmpty else { return Activity(.typing, "editing a file", "editing a file") }
        return Activity(.typing, "editing \(base(p))", "editing a file")
    }

    static func writing(_ path: String?) -> Activity {
        guard let p = path, !p.isEmpty else { return Activity(.typing, "writing a file", "writing a file") }
        return Activity(.typing, "writing \(base(p))", "writing a file")
    }

    static func reading(_ path: String?) -> Activity {
        guard let p = path, !p.isEmpty else { return Activity(.reading, "reading a file", "reading a file") }
        return Activity(.reading, "reading \(base(p))", "reading a file")
    }

    static func searching(_ pattern: String?) -> Activity {
        guard let p = pattern?.trimmingCharacters(in: .whitespaces), !p.isEmpty else {
            return Activity(.reading, "searching the code", "searching the code")
        }
        return Activity(.reading, "searching for \(clip(p, 22))", "searching the code")
    }

    static func finding(_ pattern: String?) -> Activity {
        guard let p = pattern, !p.isEmpty else { return Activity(.reading, "finding files", "finding files") }
        return Activity(.reading, "finding \(clip(p, 22))", "finding files")
    }

    static func fetching(_ url: String?) -> Activity {
        guard let u = url, !u.isEmpty else { return Activity(.reading, "reading the web", "reading the web") }
        return Activity(.reading, "reading \(host(u))", "reading the web")
    }

    static let webSearch = Activity(.reading, "searching the web", "searching the web")
    static let helper = Activity(.delegating, "running a helper", "running a helper")
    static let planning = Activity(.thinking, "planning", "planning")

    static func using(_ tool: String) -> Activity {
        let name = tool.replacingOccurrences(of: "_", with: " ")
        return Activity(.running, "using \(clip(name, 20))", "using a tool")
    }

    // MARK: Shell commands

    private static let readers: Set<String> = ["cat", "head", "tail", "less", "more", "bat", "nl", "wc", "sed", "awk", "jq", "file", "stat", "diff", "open"]
    private static let searchers: Set<String> = ["rg", "grep", "egrep", "ag", "ack", "fd", "find", "ls", "tree", "which", "locate", "mdfind"]
    private static let prefixes: Set<String> = ["sudo", "time", "command", "exec", "nohup", "env", "caffeinate"]
    private static let skippable: Set<String> = ["cd", "pushd", "popd", "export", "source", ".", "set", "echo", "printf", "true", "sleep", "mkdir", "unset", "trap", "#"]
    private static let managers: Set<String> = ["npm", "pnpm", "yarn", "bun", "npx", "bunx", "cargo", "go", "swift", "git", "gh", "make", "docker", "uv", "pip", "pip3", "python", "python3", "node", "deno", "xcodebuild", "brew", "vercel", "supabase", "pytest", "ruby", "bundle", "rails", "mix", "dotnet", "gradle", "mvn"]

    /// Splits a shell line on `&&`, `||`, `;` and `|`, ignoring quoted text.
    static func segments(_ command: String) -> [String] {
        var out: [String] = []
        var cur = ""
        var quote: Character?
        let it = Array(command)
        var i = 0
        while i < it.count {
            let c = it[i]
            if let q = quote {
                cur.append(c)
                if c == q { quote = nil }
            } else if c == "'" || c == "\"" {
                quote = c
                cur.append(c)
            } else if c == "\n" || c == ";" || c == "|" || (c == "&" && i + 1 < it.count && it[i + 1] == "&") {
                out.append(cur)
                cur = ""
                if (c == "&" || c == "|") && i + 1 < it.count && it[i + 1] == c { i += 1 }
            } else {
                cur.append(c)
            }
            i += 1
        }
        out.append(cur)
        return out.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }

    /// Shell-ish word split that keeps quoted strings together and strips the quotes.
    static func words(_ segment: String) -> [String] {
        var out: [String] = []
        var cur = ""
        var quote: Character?
        var has = false
        for c in segment {
            if let q = quote {
                if c == q { quote = nil } else { cur.append(c) }
            } else if c == "'" || c == "\"" {
                quote = c
                has = true
            } else if c == " " || c == "\t" {
                if has || !cur.isEmpty { out.append(cur) }
                cur = ""
                has = false
            } else {
                cur.append(c)
            }
        }
        if has || !cur.isEmpty { out.append(cur) }
        return out
    }

    /// The directory a command line starts with `cd`-ing into, if any.
    static func cdTarget(_ command: String) -> String? {
        for seg in segments(command) {
            let w = words(seg)
            guard let f = w.first else { continue }
            if (f == "cd" || f == "pushd"), w.count > 1, w[1] != "-" { return w[1] }
            if !skippable.contains(f) { return nil }
        }
        return nil
    }

    static func shell(_ command: String) -> Activity {
        var a = classify(command)
        a.viaShell = true
        return a
    }

    static func classify(_ command: String) -> Activity {
        let segs = segments(command)
        var chosen: [String] = []
        for seg in segs {
            var w = words(seg)
            while let f = w.first, f.contains("="), !f.hasPrefix("-"), !f.hasPrefix("=") { w.removeFirst() }
            while let f = w.first, prefixes.contains(f) { w.removeFirst() }
            guard let f = w.first else { continue }
            if skippable.contains(f) || f.hasPrefix("#") { continue }
            chosen = w
            break
        }
        guard let first = chosen.first else { return Activity(.running, "running a command", "running a command") }
        let program = base(first)
        // Drop redirections and heredocs: "python3 - <<'EOF'" is "running python3".
        let args = Array(chosen.dropFirst().prefix { !$0.hasPrefix("<") && !$0.hasPrefix(">") && !$0.contains("<<") && !$0.hasPrefix("2>") && !$0.hasPrefix("&>") })
        let operands = args.filter { !$0.hasPrefix("-") }

        if readers.contains(program) {
            if let file = operands.last(where: { $0.contains(".") || $0.contains("/") }) {
                return Activity(.reading, "reading \(base(file))", "reading a file")
            }
            return Activity(.reading, "reading a file", "reading a file")
        }
        if program == "rg" || program == "grep" || program == "egrep" || program == "ag" || program == "ack" {
            return searching(operands.first)
        }
        if searchers.contains(program) {
            return Activity(.reading, "looking through files", "searching the code")
        }
        if program == "git", let sub = operands.first, ["grep", "log", "show", "diff", "blame"].contains(sub) {
            return Activity(.reading, "reading git \(sub)", "reading history")
        }
        if program == "curl" || program == "wget", let url = operands.first(where: { $0.hasPrefix("http") }) {
            return fetching(url)
        }
        var shown = [program]
        if managers.contains(program) {
            for a in args {
                if a.hasPrefix("-") { continue }
                shown.append(a)
                if shown.count == 3 || !(a == "run" || a == "exec" || a == "-m" || a == "x") { break }
            }
        }
        let text = clip("running " + shown.joined(separator: " "), 28)
        return Activity(.running, text, "running a command")
    }
}
