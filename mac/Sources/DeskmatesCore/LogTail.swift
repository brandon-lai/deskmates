import Foundation

/// Follows a growing JSONL file by polling. Starts near the end (agents' logs
/// reach hundreds of megabytes) and survives truncation and replacement.
public final class LogTail {
    public let url: URL
    public let window: Int
    private var handle: FileHandle?
    private var inode: UInt64?
    private var offset: UInt64 = 0
    private var partial = Data()
    private var started = false
    /// Where the first read began. Everything before it was skipped.
    public private(set) var startOffset: UInt64 = 0

    public init(url: URL, window: Int = 1 << 20) {
        self.url = url
        self.window = window
    }

    deinit { try? handle?.close() }

    /// Complete lines appended since the last call. The first call returns the
    /// last `window` bytes' worth, minus the partial line at the cut.
    public func read() -> [Data] {
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: url.path(percentEncoded: false)),
              let size = (attrs[.size] as? NSNumber)?.uint64Value
        else { return [] }
        let ino = (attrs[.systemFileNumber] as? NSNumber)?.uint64Value
        var dropFirst = false
        if ino != inode {
            // New file, or the old one was replaced: start over.
            try? handle?.close()
            handle = nil
            inode = ino
            partial.removeAll()
            dropFirst = !started && size > UInt64(window)
            offset = dropFirst ? size - UInt64(window) : 0
            startOffset = offset
            started = true
        } else if size < offset {
            partial.removeAll()
            offset = 0
        }
        if handle == nil { handle = try? FileHandle(forReadingFrom: url) }
        guard handle != nil else { return [] }
        return read(size: size, dropFirstLine: dropFirst)
    }

    private func read(size: UInt64, dropFirstLine: Bool) -> [Data] {
        guard let h = handle, size > offset else { return [] }
        do {
            try h.seek(toOffset: offset)
            guard let chunk = try h.read(upToCount: Int(size - offset)), !chunk.isEmpty else { return [] }
            offset += UInt64(chunk.count)
            var buf = partial
            buf.append(chunk)
            var lines: [Data] = []
            var start = buf.startIndex
            var dropping = dropFirstLine
            while let nl = buf[start...].firstIndex(of: 0x0A) {
                if dropping {
                    dropping = false
                } else if nl > start {
                    lines.append(buf.subdata(in: start..<nl))
                }
                start = buf.index(after: nl)
            }
            partial = dropping ? Data() : buf.subdata(in: start..<buf.endIndex)
            return lines
        } catch {
            try? handle?.close()
            handle = nil
            return []
        }
    }

    /// Complete lines in `[from, to)` that contain any of `markers`, oldest
    /// first. Reads in chunks so a large range never sits in memory whole.
    public static func lines(_ url: URL, from: UInt64, to: UInt64, markers: [Data]) -> [Data] {
        guard to > from, let h = try? FileHandle(forReadingFrom: url) else { return [] }
        defer { try? h.close() }
        var out: [Data] = []
        var carry = Data()
        var pos = from
        var first = from > 0
        do {
            try h.seek(toOffset: from)
            while pos < to {
                guard let chunk = try h.read(upToCount: Int(min(4 << 20, to - pos))), !chunk.isEmpty else { break }
                pos += UInt64(chunk.count)
                var buf = carry
                buf.append(chunk)
                var start = buf.startIndex
                while let nl = buf[start...].firstIndex(of: 0x0A) {
                    let line = buf[start..<nl]
                    if first {
                        first = false
                    } else if markers.contains(where: { line.range(of: $0) != nil }) {
                        out.append(Data(line))
                    }
                    start = buf.index(after: nl)
                }
                carry = buf.subdata(in: start..<buf.endIndex)
            }
        } catch {}
        return out
    }

    /// The first line of a file, for headers like Codex's `session_meta`.
    public static func firstLine(_ url: URL, limit: Int = 1 << 20) -> Data? {
        guard let h = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? h.close() }
        var buf = Data()
        while buf.count < limit, let chunk = try? h.read(upToCount: 64 << 10), !chunk.isEmpty {
            if let nl = chunk.firstIndex(of: 0x0A) {
                buf.append(chunk[chunk.startIndex..<nl])
                return buf
            }
            buf.append(chunk)
        }
        return buf.isEmpty ? nil : buf
    }
}

func decodeLine(_ d: Data) -> [String: Any]? {
    (try? JSONSerialization.jsonObject(with: d)) as? [String: Any]
}
