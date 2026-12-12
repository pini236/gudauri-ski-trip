import Foundation

/// The weather tab of "the mountain now" (Android's `redesign/NowRules.kt`): which closing tags show, what the "why" line
/// says, and the ski days' cards.
public enum NowRules {
    public struct Tag: Equatable, Sendable {
        public let lift: String, level: String?, open: Bool?
    }

    private static let order = ["high", "medium", "low"]

    /// The tags of the lifts the server estimates, high first, at most `fit`; more than that, only high and medium. A lift
    /// with MTA's report shows it instead of the estimate, after the estimates.
    public static func tags(risk: [(String, String?)], report: [String: Bool], fit: Int = 3) -> [Tag] {
        var est: [Tag] = [], rep: [Tag] = []
        for (l, lv) in risk {
            if let o = report[l] { rep.append(Tag(lift: l, level: nil, open: o)) }
            else if let lv, order.contains(lv) { est.append(Tag(lift: l, level: lv, open: nil)) }
        }
        est = est.enumerated().sorted { a, b in
            let ia = order.firstIndex(of: a.element.level!)!, ib = order.firstIndex(of: b.element.level!)!
            return ia != ib ? ia < ib : a.offset < b.offset
        }.map(\.element)
        let both = est + rep
        return both.count <= fit ? both : Array((est.filter { $0.level != "low" } + rep).prefix(fit))
    }

    public enum Why: Sendable { case estimate, report, mixed }

    public static func why(_ tags: [Tag]) -> Why? {
        if tags.isEmpty { return nil }
        if tags.allSatisfy({ $0.open != nil }) { return .report }
        if tags.contains(where: { $0.open != nil }) { return .mixed }
        return .estimate
    }

    public struct DayCard: Equatable, Sendable {
        public let date: Day, inForecast: Bool, opensOn: Day?
    }

    /// Shown only once the first ski day still to come is in the forecast; during the trip from today on. A day not yet in
    /// the forecast keeps its card, with the date the forecast reaches it.
    public static func days(skiDays: [Day], forecast: [Day], today: Day) -> [DayCard]? {
        if skiDays.isEmpty || forecast.isEmpty { return nil }
        let left = skiDays.filter { $0 >= today }
        guard let first = left.first, forecast.contains(first) else { return nil }
        let reach = forecast.count - 1
        return left.map { d in let inF = forecast.contains(d); return DayCard(date: d, inForecast: inF, opensOn: inF ? nil : d.plus(days: -reach)) }
    }

    /// During the trip the heading is "today on the mountain", else "the forecast for your ski days".
    public static func during(skiDays: [Day], today: Day) -> Bool {
        guard let a = skiDays.first, let b = skiDays.last else { return false }
        return today >= a && today <= b
    }
}
