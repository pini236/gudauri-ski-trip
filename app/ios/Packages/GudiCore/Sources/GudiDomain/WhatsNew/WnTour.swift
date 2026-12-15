import Foundation
import GudiData

/// The "new this season" tour (round 5, design/handoff/2026-12-14-new-this-season-tour/README.md): six stops in mountain
/// order, each drawing its new thing while you watch, then a clean end. Pure: the order, the timeline of one stop, the count-up,
/// the story bar and the card parts. Android's twin is `whatsnew/WnTour.kt`; both follow the same README tables.
public enum WnTour {
    /// The stops, in the order you meet them on the mountain (README "Order of the stops"): the camera turns to the Kobi face
    /// once, at the last stop, and back once at the end.
    public static let order = ["carpet", "tbars", "tatra-3", "night", "snow", "kobi-3"]
    /// The shelf key of the cover card (stop 0) and of the end, which is the cover card again with replay.
    public static let coverKey = "wn:_cover"
    /// The front items the cover frames and draws in a cascade (README "Cover").
    public static let coverItems = ["tatra-3", "tbars", "carpet"]

    // MARK: one stop's timeline (README "One stop: motion"), seconds from the camera's settle

    /// Pini, 14.12.2026: the tour moved on too fast; the draw 0.9 s became 1.2 s and the hold 3.2 s became 5.0 s (Android the same)
    public static let drawS = 1.2
    public static let countS = 0.6
    public static let starAt = 1.2
    public static let starS = 0.22
    public static let secondStarLag = 0.12
    public static let holdAt = 1.42
    public static let holdS = 5.0
    /// a card swiped to the middle by hand draws its line in 0.5 s, with no count and no hold
    public static let manualDrawS = 0.5
    public static let cascadeLag = 0.12
    public static let stationFadeS = 0.25
    /// the night stop: the veil, then the lift, then the slope
    public static let veilS = 0.9
    public static let lampLag = 0.3
    public static let lampS = 0.5
    /// the snow stop: the ice band rises over 1.7 s, the runs 0.15 s apart; a glint runs down every 2.8 s
    public static let snowRiseS = 1.7
    public static let snowLag = 0.15
    public static let glintEveryS = 2.8
    /// a stop's whole length after the settle
    public static var stopS: Double { holdAt + holdS }

    /// CSS `cubic-bezier(x1, y1, x2, y2)` at `t` (0 to 1), solved for x by Newton steps then bisection.
    public static func bezier(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double, _ t: Double) -> Double {
        let t = min(max(t, 0), 1)
        if t == 0 || t == 1 { return t }
        func c(_ a: Double, _ b: Double, _ s: Double) -> Double { let u = 1 - s; return 3 * u * u * s * a + 3 * u * s * s * b + s * s * s }
        func dc(_ a: Double, _ b: Double, _ s: Double) -> Double { let u = 1 - s; return 3 * u * u * a + 6 * u * s * (b - a) + 3 * s * s * (1 - b) }
        var s = t
        for _ in 0..<8 {
            let e = c(x1, x2, s) - t, d = dc(x1, x2, s)
            if abs(e) < 1e-6 { return c(y1, y2, s) }
            if abs(d) < 1e-6 { break }
            s -= e / d
        }
        var lo = 0.0, hi = 1.0
        s = t
        for _ in 0..<30 {
            let x = c(x1, x2, s)
            if abs(x - t) < 1e-6 { break }
            if x < t { lo = s } else { hi = s }
            s = (lo + hi) / 2
        }
        return c(y1, y2, s)
    }
    /// the draw-in easing, `cubic-bezier(.22,.61,.36,1)`
    public static func drawEase(_ t: Double) -> Double { bezier(0.22, 0.61, 0.36, 1, t) }
    /// the star's pop, `cubic-bezier(.34,1.56,.64,1)` (it overshoots 1 a little)
    public static func popEase(_ t: Double) -> Double { bezier(0.34, 1.56, 0.64, 1, t) }
    public static func easeOut(_ t: Double) -> Double { let u = 1 - min(max(t, 0), 1); return 1 - u * u * u }
    public static func easeInOut(_ t: Double) -> Double { let x = min(max(t, 0), 1); return x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2 }

    /// What one stop shows `t` seconds after the settle (negative: still moving). `manual`: swiped by hand.
    public struct Frame: Equatable, Sendable {
        /// how much of the line is drawn (0 to 1)
        public var line: Double
        /// the towers and stations of a lift (0 to 1, after the cable)
        public var stations: Double
        /// the count-up (0 to 1); 1 is the final value
        public var count: Double
        /// the star scale per star (1 or 2 stars), 0 to about 1.1
        public var stars: [Double]
        /// the story bar's current segment fill (0 to 1)
        public var hold: Double
        /// the stop is over: advance
        public var done: Bool
    }

    public static func frame(_ t: Double, stars n: Int = 1, manual: Bool = false) -> Frame {
        if manual {
            let l = drawEase(t / manualDrawS)
            return Frame(line: t < 0 ? 0 : l, stations: min(max((t - manualDrawS) / stationFadeS, 0), 1), count: 1,
                         stars: (0..<max(n, 1)).map { i in t < 0 ? 0 : popEase((t - manualDrawS - Double(i) * secondStarLag) / starS) },
                         hold: 0, done: false)
        }
        guard t >= 0 else { return Frame(line: 0, stations: 0, count: 0, stars: Array(repeating: 0, count: max(n, 1)), hold: 0, done: false) }
        let stars = (0..<max(n, 1)).map { i -> Double in
            let s = (t - starAt - Double(i) * secondStarLag) / starS
            return s <= 0 ? 0 : popEase(s)
        }
        return Frame(line: drawEase(t / drawS), stations: min(max((t - drawS) / stationFadeS, 0), 1),
                     count: min(max(t / countS, 0), 1), stars: stars,
                     hold: min(max((t - holdAt) / holdS, 0), 1), done: t >= stopS)
    }

    /// The frame shown with Reduce Motion or a screen reader, and for a stop already seen: everything whole.
    public static let whole = Frame(line: 1, stations: 1, count: 1, stars: [1, 1], hold: 0, done: false)

    /// The cover's cascade: the `i`th front line draws 0.12 s after the one before.
    public static func coverLine(_ t: Double, index i: Int) -> Double { drawEase((t - Double(i) * cascadeLag) / drawS) }
    public static func coverStar(_ t: Double, index i: Int) -> Double {
        let s = (t - Double(i) * cascadeLag - starAt) / starS
        return s <= 0 ? 0 : popEase(s)
    }

    // MARK: the count-up

    /// The card's number `t` (0 to 1) of the way through its count: a decimal counts in 0.1 steps, whole metres in round steps
    /// (10 up to 300, else 50); the final value is always the published text. Anything that is not a number is shown as it is.
    public static func count(_ text: String, _ t: Double) -> String {
        if t >= 1 { return text }
        let p = min(max(t, 0), 1)
        if text.contains("."), let v = Double(text) {
            let tenths = (v * 10 * p).rounded(.down)
            return String(format: "%.1f", tenths / 10)
        }
        if let v = Int(text) {
            let step = v <= 300 ? 10 : 50
            return String((Int(Double(v) * p) / step) * step)
        }
        return text
    }

    // MARK: the story bar (README "The shelf head during the tour")

    public enum Segment: Equatable, Sendable { case seen, current(Double), coming }

    /// The six segments: `stop` is 0 for the cover, 1 to 6 for the stops, 7 for the end; `fill` the current stop's hold.
    public static func segments(stop: Int, fill: Double) -> [Segment] {
        (1...order.count).map { i in
            if stop > order.count || i < stop { return .seen }
            if i == stop { return .current(min(max(fill, 0), 1)) }
            return .coming
        }
    }

    /// The stop's colour kind for its seen segment: a run blue, a lift ink, night the lamp, snow the snow blue.
    public enum Tint: Sendable { case run, lift, night, snow }
    public static func tint(_ item: WhatsNew.Item) -> Tint {
        switch item.kind {
        case .run: return .run
        case .lift: return .lift
        case .night: return .night
        default: return .snow
        }
    }

    /// The tour's stops that exist in this data, in tour order.
    public static func stops(_ d: WhatsNew.Data) -> [String] { order.filter { id in d.item(id).map(\.announced) == true } }

    /// The shelf keys of the "new" lens: the cover, then the stops.
    public static func keys(_ d: WhatsNew.Data) -> [String] { [coverKey] + stops(d).map(WnRules.key) }

    // MARK: the cards (README "Cards: what each says")

    /// One row of a two-row number: a value, its unit key (`m` or `km`), and a word after it (a lift's name, `new`, `guns`).
    public struct Row: Equatable, Sendable {
        public enum Unit: Sendable { case m, km, guns }
        public let value: String
        public let unit: Unit
        public let name: String?
        public init(value: String, unit: Unit, name: String?) { self.value = value; self.unit = unit; self.name = name }
    }

    /// The T-bars as two rows, MTA's metres and the lift's short name ("600 m Tatra", "800 m Snow Park").
    public static func liftRows(_ d: WhatsNew.Data, _ item: WhatsNew.Item) -> [Row] {
        item.routes.compactMap { d.route($0) }.compactMap { r in
            r.mtaLenM.map { Row(value: String($0), unit: .m, name: shortLiftName(r.name)) }
        }
    }

    /// "T-bar (Tatra)" -> "Tatra"; a name without brackets as it is.
    public static func shortLiftName(_ n: String) -> String {
        guard let a = n.firstIndex(of: "("), let b = n.lastIndex(of: ")"), a < b else { return n }
        return String(n[n.index(after: a)..<b]).trimmingCharacters(in: .whitespaces)
    }

    /// The snow card's two rows: MTA's new km (called new) and the guns (never called new).
    public static func snowRows(_ item: WhatsNew.Item) -> [Row] {
        var out: [Row] = []
        if let km = item.extra["snowNewKm"] { out.append(Row(value: WnRules.km(km), unit: .km, name: nil)) }
        if let g = item.extra["guns"] { out.append(Row(value: String(Int(g)), unit: .guns, name: nil)) }
        return out
    }

    /// The snow card's foot: the run families of the snowmaking refs ("Soliko", "Kikilo"), in order, without their numbers.
    public static func snowFamilies(_ item: WhatsNew.Item) -> [String] {
        var seen = Set<String>()
        return item.refs.map { r in
            let parts = r.split(separator: " ")
            if parts.count > 1, Int(parts.last!) != nil { return parts.dropLast().joined(separator: " ") }
            return r
        }.filter { seen.insert($0).inserted }
    }

    /// The night card's facts row: the newly lit slope.
    public static func nightSlope(_ item: WhatsNew.Item) -> String? { item.place ?? item.refs.first }

    /// The cover's sum: how many announced new runs and new lifts (each route of a lift item is one lift).
    public static func sum(_ d: WhatsNew.Data) -> (runs: Int, lifts: Int) {
        let a = d.announced
        return (a.filter { $0.kind == .run }.count, a.filter { $0.kind == .lift }.reduce(0) { $0 + max($1.routes.count, 1) })
    }

    // MARK: text fit (README "Text fit", rules 2 and 3)

    /// The card's text column and the title's room after the colour bar.
    public static let column = 136.0
    public static let titleRoom = 124.0
    /// The title is 17 when it fits with 8 to spare, else 14.
    public static func titleSize(width17: Double) -> Double { width17 + 8 <= titleRoom ? 17 : 14 }
}
