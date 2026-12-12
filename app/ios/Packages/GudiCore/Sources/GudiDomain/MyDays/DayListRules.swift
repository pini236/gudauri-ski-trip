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

    /// A cut-short day is tagged only when it is not the record day (the record tag wins).
    public static func tag(isRecordDay: Bool, cut: Bool) -> MyDaysRules.Tag { MyDaysRules.tag(isRecordDay: isRecordDay, cut: cut) }
}
