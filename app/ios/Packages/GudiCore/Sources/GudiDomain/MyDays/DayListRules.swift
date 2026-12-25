import Foundation

/// My days v2: which stored days the list shows, and the numbers of its trip card. A day already stored without a real
/// descent (G0.3 "junk days": before the keep rule of P.23 every recording was stored) is hidden from the list, never
/// deleted here: the one-time cleanup waits for Pini. A day with no result yet (still being worked out) is shown.
public enum DayListRules {
    /// `descents` and `dropM` of a day's result, nil while it is not worked out.
    public static func listed(descents: Int?, dropM: Double?) -> Bool {
        guard let descents, let dropM else { return true }
        return descents > 0 && dropM >= KeepRules.minDropM
    }

    /// One row of the list as it is while the list by date (`DaysByDate`) is off: a card per recording.
    public struct Row: Equatable, Sendable {
        public var start: Int64, from: Int64, to: Int64?
        public var descents: Int, dropM: Double, distM: Double, maxKmh: Double?
    }

    /// The row of a recording from its result, nil when the list does not show it.
    public static func row(_ start: Int64, _ r: DayRec.Analysis?) -> Row? {
        guard let r, let s = r.stats, listed(descents: s.descents, dropM: s.dropM) else { return nil }
        let from = r.start ?? start
        return Row(start: start, from: from, to: r.end.flatMap { $0 > from ? $0 : nil }, descents: s.descents, dropM: s.dropM, distM: s.skiDistM, maxKmh: s.maxKmh)
    }

    /// A cut-short day is tagged only when it is not the record day (the record tag wins).
    public static func tag(isRecordDay: Bool, cut: Bool) -> MyDaysRules.Tag { MyDaysRules.tag(isRecordDay: isRecordDay, cut: cut) }
}
