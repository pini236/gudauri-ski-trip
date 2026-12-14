import Foundation

/// P.25, the top pill (design/handoff/2026-11-27-redesign-top-pill, boards TP1 to TP7): which state each of the pill's two
/// parts shows. Pure logic, no drawing. A port of Android's redesign/TopPillModel.kt; the shared cases are in
/// tools/fixtures/top-pill.json. The forecast's ridge risk never goes in here: "stopped by wind" comes only from a fresh
/// report's `reason`.
public enum TopPill {
    /// The first lift's opening hour on TP4 ("opens tomorrow at 09:00"); the handoff's value, there is no data source for it yet.
    public static let firstLift = "09:00"
    /// From this hour a closed mountain says when it opens tomorrow.
    public static let eveningHour = 16
    public static let freshSnowCm = 5
    public static let gustsKmh = 50
    /// Longest lifts-part line, in characters, that still leaves the weather its word.
    public static let longCaption = 16
    /// The font scale from which text counts as big (Android's BigText.FROM).
    public static let bigTextFrom: Float = 1.3

    public enum LiftsKind: String, Sendable { case live, allOpen, closed, noData, count, today, late }

    /// What the lifts half needs to know of the lift report: nil when there is none. `fresh` is `LiftStatus.fresh`, `names`
    /// the main lifts, `open` how many are open, `wind` how many closed ones say "wind" as the reason.
    public struct Status: Sendable, Equatable {
        public let fresh: Bool, total: Int, open: Int, wind: Int
        public init(fresh: Bool, total: Int, open: Int, wind: Int) { self.fresh = fresh; self.total = total; self.open = open; self.wind = wind }
    }

    /// The season's opening, as the pill reads it (Android's OpeningView): countdown or opening day.
    public struct Opening: Sendable, Equatable {
        public enum Kind: String, Sendable { case countdown, openingDay }
        public let kind: Kind, days: Int, progress: Float, postponed: Bool
        public init(kind: Kind, days: Int, progress: Float, postponed: Bool) { self.kind = kind; self.days = days; self.progress = progress; self.postponed = postponed }
    }

    /// `windStopped` only from a fresh report; `progress` the wait ring (count, today, late); `days` the number inside it.
    public struct Lifts: Sendable, Equatable {
        public let kind: LiftsKind
        public let open: Int, total: Int, windStopped: Int
        public let progress: Float
        public let days: Int
        public let tomorrowAt: String?
        public let postponed: Bool

        public init(_ kind: LiftsKind, open: Int = 0, total: Int = 0, windStopped: Int = 0, progress: Float = 0, days: Int = 0,
                    tomorrowAt: String? = nil, postponed: Bool = false) {
            self.kind = kind; self.open = open; self.total = total; self.windStopped = windStopped
            self.progress = progress; self.days = days; self.tomorrowAt = tomorrowAt; self.postponed = postponed
        }
    }

    /// `status` nil when there is no report or no lift names; `lateOpen` whether a late-announced opening date is known.
    public static func lifts(status: Status?, opening: Opening?, lateOpen: Bool, localHour: Int) -> Lifts {
        // a fresh report with nothing open before the opening is still the count (the season rule): the opening is set only then
        if let s = status, s.fresh, s.total > 0, !(opening != nil && s.open == 0) {
            if s.open == 0 { return Lifts(.closed, open: 0, total: s.total, windStopped: s.wind, tomorrowAt: localHour >= eveningHour ? firstLift : nil) }
            if s.open == s.total { return Lifts(.allOpen, open: s.open, total: s.total) }
            return Lifts(.live, open: s.open, total: s.total, windStopped: s.wind)
        }
        if let o = opening, o.kind == .openingDay { return Lifts(.today, progress: 1) }
        if let o = opening, o.kind == .countdown { return Lifts(.count, progress: o.progress, days: max(o.days, 1), postponed: o.postponed) }
        if opening == nil && lateOpen { return Lifts(.late, progress: 1) }
        return Lifts(.noData)
    }

    public enum Cond: String, Sendable { case sun, clear, moon, cloud, snow, wind, fog, rain }
    public enum Line: String, Sendable { case freshSnow, gusts, snowComing, cond }

    /// `n` is the cm or the km/h of the line; `cond` is always set, it is the icon and the fallback word.
    public struct Weather: Sendable, Equatable {
        public let temp: Int, cond: Cond, line: Line, n: Int, night: Bool
        public init(temp: Int, cond: Cond, line: Line, n: Int = 0, night: Bool = false) {
            self.temp = temp; self.cond = cond; self.line = line; self.n = n; self.night = night
        }
    }

    /// WMO code to the picture; gusts over `gustsKmh` make it wind. Nil code (an old answer without it): clear by day.
    public static func cond(code: Int?, gust: Int?, night: Bool) -> Cond {
        if let g = gust, g > gustsKmh { return .wind }
        guard let c = code, c > 1 else { return night ? .moon : .sun }
        if c == 2 || c == 3 { return .cloud }
        if c == 45 || c == 48 { return .fog }
        if (71...77).contains(c) || c == 85 || c == 86 { return .snow }
        if (51...67).contains(c) || (80...82).contains(c) || c >= 95 { return .rain }
        return .cloud
    }

    /// The weather part. Line priority: fresh snow (morning only), then gusts, then the condition word; before the season the
    /// snow ahead replaces fresh snow (TP6). Nil when the forecast has no temperature: the part is then not drawn.
    public static func weather(temp: Int?, gust: Int?, snow24: Int?, code: Int?, hour: Int, preSeason: Bool, snowAhead: Int?) -> Weather? {
        guard let t = temp else { return nil }
        let night = hour < 7 || hour >= 19
        let c = cond(code: code, gust: gust, night: night)
        if preSeason, let a = snowAhead, a > 0 { return Weather(temp: t, cond: c == .wind ? c : .snow, line: .snowComing, n: a, night: night) }
        if !preSeason, let s = snow24, s >= freshSnowCm, hour < 12 { return Weather(temp: t, cond: .snow, line: .freshSnow, n: s, night: night) }
        if let g = gust, g > gustsKmh { return Weather(temp: t, cond: .wind, line: .gusts, n: g, night: night) }
        return Weather(temp: t, cond: c, line: .cond, n: 0, night: night)
    }

    /// X2: the weather half drops its word (icon and temperature only) when the lifts captions are long (English "Lifts start
    /// on 20 Dec") or the font is large, so the title and the date are never lost.
    public static func compactWeather(fontScale: Float, liftsChars: Int) -> Bool { fontScale >= bigTextFrom || liftsChars > longCaption }

    /// Characters of the longest caption the lifts half may show; the count states carry the date text, so they are the long ones.
    public static func liftsChars(_ l: Lifts) -> Int {
        switch l.kind {
        case .count, .late, .today: return 99
        default: return 0
        }
    }
}
