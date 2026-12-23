import Foundation

/// The upload's own files beside the days: one mark per day (`<start>.upload.json`), the queue of server deletions
/// still owed (`upload-deletes.json`). It never writes a day's journal, analysis or moments file.
public struct DayUploadStore: Sendable {
    public struct Mark: Codable, Equatable, Sendable {
        /// The recording's id on the server, kept for every retry.
        public var recId: String
        /// A put was tried at least once, so the server may hold something.
        public var begun = false
        /// Sent, or the server answered bad_shape: never again.
        public var sent = false
        /// What was sent had no analysis: sent again (the same id, the same row) if one appears.
        public var partial: Bool?
        public var attempts = 0
        public var nextAt: Int64 = 0
        /// The day (epoch days, UTC) a waiting result was last reported.
        public var waitDay: Int64 = -1

        public init(recId: String = UUID().uuidString.lowercased()) { self.recId = recId }
    }

    public let dir: URL
    /// The screen's delete and the worker's pass both change these files.
    private static let lock = NSRecursiveLock()

    public init(dir: URL) { self.dir = dir }

    private func markURL(_ start: Int64) -> URL { dir.appendingPathComponent("\(start).upload.json") }
    private var queueURL: URL { dir.appendingPathComponent("upload-deletes.json") }
    private func journalURL(_ start: Int64) -> URL { dir.appendingPathComponent("\(start).jsonl") }

    public func mark(_ start: Int64) -> Mark? {
        Self.lock.withLock {
            (try? Data(contentsOf: markURL(start))).flatMap { try? JSONDecoder().decode(Mark.self, from: $0) }
        }
    }

    /// Saves the mark. A day deleted meanwhile gets no mark back, and what may have reached the server is queued for deletion.
    @discardableResult
    public func save(_ m: Mark, _ start: Int64) -> Bool {
        Self.lock.withLock {
            guard FileManager.default.fileExists(atPath: journalURL(start).path) else {
                if m.begun { queueDelete(m.recId) }
                return false
            }
            if let d = try? JSONEncoder().encode(m) { try? d.write(to: markURL(start), options: .atomic) }
            return true
        }
    }

    /// Before a day is deleted: its server copy (if any) is owed a deletion, and the mark goes.
    public func deleting(_ start: Int64) {
        Self.lock.withLock {
            if let m = mark(start), m.begun { queueDelete(m.recId) }
            try? FileManager.default.removeItem(at: markURL(start))
        }
    }

    /// The queue's entry for "delete all my recordings".
    public static let all = "*"

    /// Before every day is deleted: one deletion of everything, when the server may hold something of this phone's
    /// (a session, or a day that was once begun), and the marks go.
    public func deletingAll(_ starts: [Int64], hasSession: Bool) {
        Self.lock.withLock {
            let begun = starts.contains { mark($0)?.begun == true }
            if hasSession || begun || !pendingDeletes().isEmpty { writeQueue([Self.all]) }
            for s in starts { try? FileManager.default.removeItem(at: markURL(s)) }
        }
    }

    public func allDeleted() { Self.lock.withLock { writeQueue([]) } }

    public func pendingDeletes() -> [String] {
        Self.lock.withLock {
            (try? Data(contentsOf: queueURL)).flatMap { try? JSONDecoder().decode([String].self, from: $0) } ?? []
        }
    }

    public func queueDelete(_ recId: String) {
        Self.lock.withLock {
            let q = pendingDeletes()
            if !q.contains(recId) { writeQueue(q + [recId]) }
        }
    }

    public func deleted(_ recId: String) {
        Self.lock.withLock { writeQueue(pendingDeletes().filter { $0 != recId }) }
    }

    private var offURL: URL { dir.appendingPathComponent("upload-off-day.json") }

    /// The last day (epoch days, UTC) an `off` answer was reported; -1 for never.
    public func offDay() -> Int64 {
        (try? Data(contentsOf: offURL)).flatMap { try? JSONDecoder().decode(Int64.self, from: $0) } ?? -1
    }

    public func setOffDay(_ day: Int64) {
        if let d = try? JSONEncoder().encode(day) { try? d.write(to: offURL, options: .atomic) }
    }

    private var closedURL: URL { dir.appendingPathComponent("upload-closed-day.json") }

    /// The last day (epoch days, UTC) `dayrec_config` said no; -1 for never.
    public func closedDay() -> Int64 {
        (try? Data(contentsOf: closedURL)).flatMap { try? JSONDecoder().decode(Int64.self, from: $0) } ?? -1
    }

    public func setClosedDay(_ day: Int64) {
        if let d = try? JSONEncoder().encode(day) { try? d.write(to: closedURL, options: .atomic) }
    }

    private func writeQueue(_ q: [String]) {
        if q.isEmpty { try? FileManager.default.removeItem(at: queueURL); return }
        if let d = try? JSONEncoder().encode(q) { try? d.write(to: queueURL, options: .atomic) }
    }
}
