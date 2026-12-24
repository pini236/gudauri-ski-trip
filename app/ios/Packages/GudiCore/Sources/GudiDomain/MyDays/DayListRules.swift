import Foundation

/// My days v2: the card's tag, and `listed`, which says whether a day holds a real descent. The list no longer hides
/// anything with it (Pini, 24.12.2026: every recording stays in the list); kept for grouping such days later.
public enum DayListRules {
    /// `descents` and `dropM` of a day's result, nil while it is not worked out.
    public static func listed(descents: Int?, dropM: Double?) -> Bool {
        guard let descents, let dropM else { return true }
        return descents > 0 && dropM >= KeepRules.minDropM
    }

    /// A cut-short day is tagged only when it is not the record day (the record tag wins).
    public static func tag(isRecordDay: Bool, cut: Bool) -> MyDaysRules.Tag { MyDaysRules.tag(isRecordDay: isRecordDay, cut: cut) }
}
