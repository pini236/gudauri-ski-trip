import Foundation

/// The number wheels of the Yaniv score display (decision 104; `design/games-yaniv/score/README.md`). A paper drum per seat: the
/// last wheel turns one numeral per point and clicks once per point, the wheel before it moves only while the last passes from
/// 9 to 0, as in a counter. **They only display the engine's score**: nothing here decides a total.
public enum YanivWheels {
    /// The numeral position of each wheel (index 0 the units) for a value that may be between two integers while it turns.
    /// A wheel k shows the numeral `position mod 10`; a higher wheel moves only during the last step of the one below it.
    public static func positions(_ value: Double, wheels: Int = 3) -> [Double] {
        var out: [Double] = []
        var below = max(0, value)
        for _ in 0..<wheels {
            out.append(below)
            let fl = below.rounded(.down), frac = below - fl
            let units = fl.truncatingRemainder(dividingBy: 10)
            // the carry: the next wheel is at floor(below / 10) and moves only while this one goes from 9 to 10
            below = (fl - units) / 10 + (units == 9 ? frac : 0)
        }
        return out
    }

    /// The pale zero of the first stills (047). Replaced by `shown` (approved 8.12.2026: no leading zeros); kept for old callers.
    public static func isPale(wheel k: Int, value: Double) -> Bool { k > 0 && value < pow(10, Double(k)) }

    /// How many wheels a window shows for a total (approved on the stills, 8.12.2026): one per digit, at least `min`;
    /// `47` is two wheels, `133` three, the window grows a wheel when the score passes 99. Same as Android `Wheels.count`.
    public static func count(_ total: Int, min: Int = 2) -> Int { Swift.max(min, String(Swift.max(0, total)).count) }

    /// Whether a numeral is printed (no leading zeros: `47`, never `047`). On wheel k > 0 the numeral at drum index `index` (the
    /// wheel's absolute count, `floor(position) + i`) is blank while it is 0 or less; index 10 is a real 0 (the tens of 100).
    public static func shown(wheel k: Int, index: Int) -> Bool { k == 0 || index > 0 }

    /// The last 50 points before the limit (Android `danger`): the window's body and numerals turn red.
    public static func danger(total: Int, limit: Int) -> Bool { total > limit - 50 }

    /// One numeral of a drum as drawn: its vertical offset (in numeral heights), its vertical squeeze and its opacity, for a
    /// numeral `delta` places from the drum's current position. Four numerals per wheel on a cylinder, 0.85 rad apart.
    public static func numeral(delta: Double) -> (offset: Double, squeeze: Double, opacity: Double) {
        let a = delta * 0.85
        if abs(a) >= .pi / 2 { return (0, 0, 0) }
        let c = cos(a)
        return (sin(a) / 0.85, c, 0.2 + 0.8 * c * c)
    }

    // MARK: how a run of points turns

    /// A run of the wheel from one value to another: `value(at:)` for a time in seconds from its start.
    public struct Run: Equatable, Sendable {
        public enum Style: Sendable { case up, assaf, backward }
        public let from: Double, to: Double, style: Style
        public init(from: Double, to: Double, style: Style = .up) { self.from = from; self.to = to; self.style = style }
        var delta: Double { to - from }
        var points: Double { abs(delta) }
        /// Seconds the main turn takes (fast first and slow at the end for a seat's own points).
        public var turnTime: Double {
            switch style {
            case .up: return min(1.0, 0.3 + 0.018 * points)
            case .assaf: return 0.031 * points
            case .backward: return min(1.1, 0.5 + 0.005 * points)
            }
        }
        /// Then the wheel passes its stop by a fifth of a numeral and falls back: 70 ms and 150 ms.
        public var settleTime: Double { style == .up ? 0.22 : 0 }
        public var total: Double { turnTime + settleTime }
        public func value(at t: Double) -> Double {
            if points == 0 || t <= 0 { return from }
            let s: Double = delta > 0 ? 1 : -1
            let tt = turnTime
            if t < tt {
                let p = t / tt
                switch style {
                case .up: return from + (delta + 0.2 * s) * (1 - pow(1 - p, 3))
                case .assaf, .backward: return from + delta * p
                }
            }
            if style != .up || t >= total { return to }
            let q = (t - tt) / settleTime
            return to + 0.2 * s * (1 - q * q * (3 - 2 * q))
        }
        /// Every whole point crossed up to time t (for the clicks): the number of integer steps between the start and `value(at: t)`.
        public func steps(upTo t: Double) -> Int {
            let v = value(at: t)
            return Int(abs(v.rounded(.down) - from.rounded(.down)))
        }
    }

    // MARK: the strip's marks (none by colour alone)

    /// The way to the limit, 0 to 1, for the thin line under a window; the last 50 are hatched.
    public static func progress(total: Int, limit: Int) -> Double { limit <= 0 ? 0 : min(1, max(0, Double(total) / Double(limit))) }
    public static func inLast50(total: Int, limit: Int) -> Bool { total > limit - 50 && total <= limit }
    /// Seats holding the lowest total among those still in (ties share the star); nobody until someone has points (at the deal
    /// every seat is 0 and nobody leads), as Android `Wheels.leaders`.
    public static func leaders(totals: [Int], out: [Bool]) -> [Int] {
        let live = totals.indices.filter { !(out.indices.contains($0) && out[$0]) }
        if !live.contains(where: { totals[$0] > 0 }) { return [] }
        guard let low = live.map({ totals[$0] }).min() else { return [] }
        return live.filter { totals[$0] == low }
    }
    /// Each seat's place: the lowest total first, ties share a place, seats that are out after every seat still in.
    public static func places(totals: [Int], out: [Bool]) -> [Int] {
        func key(_ i: Int) -> Int { ((out.indices.contains(i) && out[i]) ? 1_000_000 : 0) + totals[i] }
        return totals.indices.map { i in 1 + totals.indices.filter { key($0) < key(i) }.count }
    }
    /// Numeral size in the strip (pt) by seats: 34 for 2 and 3, 32 for 4, 29 for 5, 24 for 6.
    public static func stripNumeralSize(seats: Int) -> Double {
        switch seats { case ...3: return 34; case 4: return 32; case 5: return 29; default: return 24 }
    }
}
