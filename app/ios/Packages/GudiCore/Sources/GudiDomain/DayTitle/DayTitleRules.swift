import Foundation

/// The day screen's top-bar title. The date is never cut: when the line is too wide the time range goes first, then the
/// title word. Port of Android `DayTitleRules`; values in `tools/fixtures/day-title.json`.
public enum DayTitleRules {
    public static let lastTier = 2

    /// tier 0: title · date · range, 1: title · date, 2: date only. Without a date the title stays as is.
    /// The date part is wrapped in a bidi isolate (U+2066 ... U+2069) so it never reorders inside an RTL line.
    public static func text(title: String, date: String?, range: String?, tier: Int) -> String {
        guard let date else { return title }
        let t = min(max(tier, 0), lastTier)
        let tail = (t == 0 && range != nil) ? "\(date) \u{B7} \(range!)" : date
        let body = "\u{2066}\(tail)\u{2069}"
        return t >= 2 ? body : "\(title) \u{B7} \(body)"
    }

    /// One step down when the line overflows, until the last tier.
    public static func next(tier: Int, overflow: Bool) -> Int { (overflow && tier < lastTier) ? tier + 1 : tier }
}
