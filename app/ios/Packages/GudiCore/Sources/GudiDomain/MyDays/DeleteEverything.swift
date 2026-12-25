import Foundation

/// "Delete everything" at the end of the list by date (design/handoff/2026-12-24-days-by-date, boards DD90 to DD97): the rules of its line
/// and what goes. Only the user's two taps call it.
extension MyDaysRules {
    /// Offered only with a list (`cards` dates; 0 while it loads and when only "Other recordings" is left), and never while a day is being
    /// recorded. Android's `MyDaysRules.deletesAll`.
    public static func deletesAll(cards: Int, recording: Bool) -> Bool { cards > 0 && !recording }
}

/// The two taps of the line. `at` is a clock that only goes forward, in seconds.
public struct DeleteAllTaps: Equatable, Sendable {
    /// Without a second tap the line rests again after this long: its sentence is long.
    public static let rests = 6.0
    /// A second tap sooner than this is a double tap, not an answer.
    public static let ignores = 0.7

    public enum Answer: Equatable, Sendable { case armed, ignored, delete, refused }

    private var since: Double?
    public init() {}
    public var armed: Bool { since != nil }

    /// While a day is being recorded nothing is armed and nothing is deleted.
    public mutating func tap(at: Double, recording: Bool) -> Answer {
        if recording { since = nil; return .refused }
        guard let s = since else { since = at; return .armed }
        if at - s < Self.ignores { return .ignored }
        since = nil
        return .delete
    }

    public mutating func rest() { since = nil }
}

extension RecordingDelete {
    /// Deletes every recording, each by the shared delete, and the history with its list of counted recordings (the records). False, and
    /// nothing is touched, while a day is being recorded. The server is owed one deletion of everything, written before any file goes, so
    /// the recordings queue none of their own; with no session and nothing ever sent it is owed nothing (`DayUploadStore.deletingAll`).
    public static func everything(dir: URL, recording: Bool, hasSession: Bool) -> Bool {
        guard !recording, let store = try? DayStore(dir: dir) else { return false }
        let starts = store.days().map(\.start)
        DayUploadStore(dir: dir).deletingAll(starts, hasSession: hasSession)
        for s in starts { delete(s, dir: dir) }
        clearHistory(dir)
        return true
    }

    /// Behind work that was already going on while everything was deleted: what it wrote of the deleted recordings goes too. A history that
    /// counts none of them is a new one, and stays.
    public static func everythingAgain(_ starts: [Int64], dir: URL) {
        for s in starts where !FileManager.default.fileExists(atPath: dir.appendingPathComponent("\(s).jsonl").path) { delete(s, dir: dir) }
        var counted = MomentsBook.applied(dir)
        if let c = MomentsBook.history(dir)?.counted { counted.insert(c) }
        if !counted.isDisjoint(with: starts) { clearHistory(dir) }
    }

    private static func clearHistory(_ dir: URL) {
        for f in [MomentsBook.historyFile, MomentsBook.appliedFile] { try? FileManager.default.removeItem(at: dir.appendingPathComponent(f)) }
    }
}
