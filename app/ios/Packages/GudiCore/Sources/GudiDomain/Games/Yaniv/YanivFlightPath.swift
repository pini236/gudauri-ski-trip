import Foundation

/// A bot's card flights (I-60, I-64; `design/games-yaniv/MOTION.md`, "A bot throws / takes"; Android `CardStage.go`): where a
/// flying card is between its source and its destination at a moment, as fractions the screen turns into points.
/// - a throw: from the bot's fan to the pile, growing and turning face up, 300 ms on the out curve;
/// - a take from the deck: a back from the deck into the fan, 240 ms;
/// - a take from the pile: to the seat face up at the pile's size (300 ms), held 240 ms so everyone sees which card, then turned
///   down and shrunk into the fan (200 ms).
/// - the deal: each card from the deck to its seat face down, 250 ms, the cards 48 ms apart round the table from the starter; my
///   cards turn up after the last one lands, 55 ms apart (`delay` and `flipAt` are that card's, from `dealCues`).
/// With Reduce Motion every flight is a 200 ms fade in at its destination.
public enum YanivFlightPath {
    public enum Kind: Equatable, Sendable { case botThrow, takeDeck, takePile, deal }

    /// `move` 0 at the source, 1 at the destination; `scale` 0 the source's size, 1 the destination's; `face` 1 face up, 0 a back
    /// (the turn shows the front past one half); `alpha` the opacity.
    public struct Pose: Equatable, Sendable {
        public var move: Double, scale: Double, face: Double, alpha: Double
    }

    public static let dealMs = 250.0, dealGap = 48.0, flipGap = 55.0, travel = 300.0, deckTravel = 240.0, hold = 240.0, settle = 200.0, flipMs = 260.0, calmMs = 200.0

    /// The whole flight in milliseconds.
    public static func duration(_ k: Kind, calm: Bool, delay: Double = 0, flipAt: Double = -1) -> Double {
        if calm { return calmMs }
        switch k {
        case .deal: return max(delay + dealMs, flipAt >= 0 ? flipAt + dealMs : 0)
        case .botThrow: return travel
        case .takeDeck: return deckTravel
        case .takePile: return travel + hold + settle
        }
    }

    /// The out curve of MOTION.md, cubic-bezier(.2, .8, .2, 1) (Android `EOut`).
    public static func out(_ t: Double) -> Double { bezier(t, 0.2, 0.8, 0.2, 1) }

    /// A CSS cubic-bezier(x1, y1, x2, y2) at time t: the curve's x solved for t by bisection, then its y.
    public static func bezier(_ t: Double, _ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double) -> Double {
        if t <= 0 { return 0 }
        if t >= 1 { return 1 }
        func c(_ u: Double, _ a: Double, _ b: Double) -> Double { let v = 1 - u; return 3 * v * v * u * a + 3 * v * u * u * b + u * u * u }
        var lo = 0.0, hi = 1.0, u = t
        for _ in 0..<40 {
            let x = c(u, x1, x2)
            if abs(x - t) < 1e-7 { break }
            if x < t { lo = u } else { hi = u }
            u = (lo + hi) / 2
        }
        return c(u, y1, y2)
    }

    private static func clamp(_ v: Double) -> Double { min(1, max(0, v)) }

    /// The pose `ms` milliseconds after the flight began.
    public static func pose(_ k: Kind, ms: Double, calm: Bool, delay: Double = 0, flipAt: Double = -1) -> Pose {
        if calm {
            return Pose(move: 1, scale: 1, face: k == .botThrow || (k == .deal && flipAt >= 0) ? 1 : 0, alpha: clamp(ms / calmMs))
        }
        switch k {
        case .deal:
            if ms < delay { return Pose(move: 0, scale: 0, face: 0, alpha: 0) }
            let m = out(clamp((ms - delay) / dealMs))
            return Pose(move: m, scale: m, face: flipAt >= 0 ? out(clamp((ms - flipAt) / dealMs)) : 0, alpha: 1)
        case .botThrow:
            let m = out(clamp(ms / travel))
            return Pose(move: m, scale: m, face: out(clamp(ms / flipMs)), alpha: 1)
        case .takeDeck:
            let m = out(clamp(ms / deckTravel))
            return Pose(move: m, scale: m, face: 0, alpha: 1)
        case .takePile:
            let m = out(clamp(ms / travel))
            let s = out(clamp((ms - travel - hold) / settle))
            return Pose(move: m, scale: s, face: 1 - s, alpha: 1)
        }
    }

    /// The deal's timing (Android `tableSpots` cues): for each seat in `order` (round the table from the starter, the seats still in),
    /// row by row, a card leaves every 48 ms; my cards (seat 0, `mine` of them) turn up after the last one lands, 55 ms apart.
    /// Returns per seat the start of each of its cards, and the turn-up times of mine; `end` is when the deal is over.
    public static func dealCues(order: [Int], counts: [Int: Int], mine: Int) -> (delays: [Int: [Double]], flips: [Double], end: Double) {
        var delays: [Int: [Double]] = [:]
        var k = 0
        let rows = counts.values.max() ?? 0
        for r in 0..<rows {
            for q in order where r < (counts[q] ?? 0) {
                delays[q, default: []].append(Double(k) * dealGap)
                k += 1
            }
        }
        let after = Double(k) * dealGap + dealMs
        let flips = (0..<mine).map { after + Double($0) * flipGap }
        return (delays, flips, mine > 0 ? after + Double(mine - 1) * flipGap + dealMs : after)
    }

    /// The turn about the card's upright axis for a face value (Android `CardLayer`): 0 degrees when fully up or down, the edge on.
    public static func turnDegrees(_ face: Double) -> Double { face >= 0.5 ? (1 - face) * 180 : -face * 180 }
}
