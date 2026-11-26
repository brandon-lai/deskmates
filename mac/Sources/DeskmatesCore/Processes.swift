import Darwin
import Foundation

/// One look at the process table, through libproc. Cheap enough to take every
/// couple of seconds (about 1,000 processes, a few milliseconds).
public struct Processes: Sendable {
    public struct Proc: Sendable {
        public var pid: pid_t
        public var ppid: pid_t
        public var name: String
        public var start: Date
    }

    public private(set) var all: [pid_t: Proc] = [:]
    var children: [pid_t: [pid_t]] = [:]

    public init(_ procs: [Proc]) {
        for p in procs {
            all[p.pid] = p
            children[p.ppid, default: []].append(p.pid)
        }
    }

    public static func snapshot() -> Processes {
        var pids = [pid_t](repeating: 0, count: 8192)
        let n = Int(proc_listallpids(&pids, Int32(pids.count * MemoryLayout<pid_t>.size)))
        var out: [Proc] = []
        out.reserveCapacity(max(n, 0))
        for pid in pids.prefix(max(n, 0)) where pid > 0 {
            var info = proc_bsdinfo()
            let size = Int32(MemoryLayout<proc_bsdinfo>.size)
            guard proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, size) == size else { continue }
            let name = withUnsafeBytes(of: info.pbi_name) { raw in
                String(cString: raw.bindMemory(to: CChar.self).baseAddress!)
            }
            let start = Date(timeIntervalSince1970: Double(info.pbi_start_tvsec) + Double(info.pbi_start_tvusec) / 1e6)
            out.append(Proc(pid: pid, ppid: pid_t(info.pbi_ppid), name: name, start: start))
        }
        return Processes(out)
    }

    public static func cwd(_ pid: pid_t) -> String? {
        var vp = proc_vnodepathinfo()
        let size = Int32(MemoryLayout<proc_vnodepathinfo>.size)
        guard proc_pidinfo(pid, PROC_PIDVNODEPATHINFO, 0, &vp, size) == size else { return nil }
        let path = withUnsafeBytes(of: vp.pvi_cdir.vip_path) { raw in
            String(cString: raw.bindMemory(to: CChar.self).baseAddress!)
        }
        return path.isEmpty ? nil : path
    }

    public static func alive(_ pid: pid_t) -> Bool {
        pid > 0 && (kill(pid, 0) == 0 || errno == EPERM)
    }

    public func named(_ name: String) -> [Proc] {
        all.values.filter { $0.name == name }
    }

    /// Did `pid` start any descendant process at or after `since`?
    public func hasDescendant(of pid: pid_t, since: Date) -> Bool {
        var stack = children[pid] ?? []
        var seen: Set<pid_t> = []
        while let c = stack.popLast() {
            guard seen.insert(c).inserted, let p = all[c] else { continue }
            if p.start >= since { return true }
            stack.append(contentsOf: children[c] ?? [])
        }
        return false
    }
}
