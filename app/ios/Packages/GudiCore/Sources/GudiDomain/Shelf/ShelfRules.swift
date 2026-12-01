import Foundation

/// K07, the shelf of runs ("where to?", design/handoff/2026-11-24-redesign-village-shelf-lenses, section 2): the named runs
/// as cards in one row, in one of six orders. A port of Android's redesign/ShelfRules.kt; the shared values are
/// design/handoff/2026-11-24-redesign-village-shelf-lenses/village.json and tools/fixtures/shelf.json.
public enum ShelfSort: String, Sendable, CaseIterable {
    case lift, easy, long, sun, open, snow

    /// The chips that paint the mountain by a lens (the other three light runs).
    public var lens: LensKind? {
        switch self {
        case .sun: return .sun
        case .open: return .open
        case .snow: return .snow
        default: return nil
        }
    }

    public static func of(_ id: String?) -> ShelfSort { id.flatMap { ShelfSort(rawValue: $0) } ?? .lift }

    /// The visible chips in order (decision 92: no "by lift" chip; the `lift` case stays for the grouping rule).
    public static let chips: [ShelfSort] = [.easy, .long, .sun, .open, .snow]

    /// The first-open choice from a saved id: it must be a visible chip, else by difficulty.
    public static func initial(_ id: String?) -> ShelfSort {
        id.flatMap { ShelfSort(rawValue: $0) }.flatMap { chips.contains($0) ? $0 : nil } ?? .easy
    }
}

/// One card: `steep` the steepest stretch in whole degrees, `lift` the first lift that brings you to its top (its group),
/// `back` the first lift at its bottom and its ride minutes as the data has them. `top` is the run's top height in metres.
public struct ShelfRun: Sendable, Equatable {
    public let key: String, title: String, color: String, kind: String
    public let len: Int, drop: Int, steep: Int
    public let lift: String?, back: String?, backMin: String?
    public let top: Int

    public init(key: String, title: String, color: String, kind: String, len: Int, drop: Int, steep: Int,
                lift: String?, back: String?, backMin: String?, top: Int = 0) {
        self.key = key; self.title = title; self.color = color; self.kind = kind
        self.len = len; self.drop = drop; self.steep = steep
        self.lift = lift; self.back = back; self.backMin = backMin; self.top = top
    }
}

/// A group of cards with its title: by lift (`lift`, nil for the runs with no lift in the data), by colour (`color`), the
/// longest (one group, no title of its own), in the sun and in the shade (`sun`), or open, closed and unknown (`open`).
public struct ShelfGroup: Sendable, Equatable {
    public let keys: [String]
    public let lift: String?, color: String?
    public let sun: Bool?, open: Bool?

    public init(keys: [String], lift: String? = nil, color: String? = nil, sun: Bool? = nil, open: Bool? = nil) {
        self.keys = keys; self.lift = lift; self.color = color; self.sun = sun; self.open = open
    }
}

/// A card in the row: its run key, its group, and the group's place (two groups with equal contents stay two).
public struct ShelfFlat: Sendable, Equatable {
    public let key: String
    public let group: ShelfGroup
    public let groupIndex: Int
    public init(key: String, group: ShelfGroup, groupIndex: Int) { self.key = key; self.group = group; self.groupIndex = groupIndex }
}

public enum Shelf {
    public static let colors = ["green", "blue", "red", "black"]
    private static func colorAt(_ c: String) -> Int { colors.firstIndex(of: c) ?? colors.count }

    /// A stable sort by a three-way comparison (a negative, zero or positive number).
    static func sorted<T>(_ a: [T], _ cmp: (T, T) -> Int) -> [T] {
        return a.enumerated().sorted { x, y in
            let c = cmp(x.element, y.element)
            return c != 0 ? c < 0 : x.offset < y.offset
        }.map(\.element)
    }

    private static func sgn<T: Comparable>(_ a: T, _ b: T) -> Int { a < b ? -1 : (a > b ? 1 : 0) }

    /// Groups in the order their keys first appear.
    static func grouped<T>(_ a: [T], by key: (T) -> String) -> [(String, [T])] {
        var order: [String] = []
        var map: [String: [T]] = [:]
        for x in a {
            let k = key(x)
            if map[k] == nil { order.append(k); map[k] = [] }
            map[k]!.append(x)
        }
        return order.map { ($0, map[$0]!) }
    }

    private static func byColorThenName(_ a: ShelfRun, _ b: ShelfRun) -> Int {
        let c = sgn(colorAt(a.color), colorAt(b.color))
        return c != 0 ? c : RunFacts.natural(a.title, b.title)
    }

    /// By lift: a group for each lift, from the village up (by the height of its bottom station, `bottom`); a run belongs to
    /// the first lift of its fromLifts, so each run shows once. In a group: green, blue, red, black, then by name. The runs
    /// with no lift in the data (parts of the map) last, without guessing a lift for them.
    public static func byLift(_ runs: [ShelfRun], bottom: (String) -> Float?) -> [ShelfGroup] {
        let with = runs.filter { $0.lift != nil }, without = runs.filter { $0.lift == nil }
        let entries = sorted(grouped(with) { $0.lift! }) { a, b in
            let c = sgn(bottom(a.0) ?? Float.greatestFiniteMagnitude, bottom(b.0) ?? Float.greatestFiniteMagnitude)
            return c != 0 ? c : sgn(a.0, b.0)
        }
        let groups = entries.map { (l, rs) in ShelfGroup(keys: sorted(rs, byColorThenName).map(\.key), lift: l) }
        return without.isEmpty ? groups : groups + [ShelfGroup(keys: sorted(without, byColorThenName).map(\.key))]
    }

    /// Easy to hard: by colour; in a colour by the steepest stretch, the gentlest first, then by name.
    public static func easyToHard(_ runs: [ShelfRun]) -> [ShelfGroup] {
        let s = sorted(runs) { a, b in
            let c = sgn(colorAt(a.color), colorAt(b.color))
            if c != 0 { return c }
            let d = sgn(a.steep, b.steep)
            return d != 0 ? d : RunFacts.natural(a.title, b.title)
        }
        return grouped(s) { $0.color }.map { (c, rs) in ShelfGroup(keys: rs.map(\.key), color: c) }
    }

    /// The longest: by length, the longest first (then by name).
    public static func longest(_ runs: [ShelfRun]) -> [ShelfGroup] {
        let s = sorted(runs) { a, b in
            let c = sgn(b.len, a.len)
            return c != 0 ? c : RunFacts.natural(a.title, b.title)
        }
        return [ShelfGroup(keys: s.map(\.key))]
    }

    /// In the sun now: the runs at least half in the sun (`sunShare`, 0 to 1), the most in the sun first; then the rest in
    /// the shade, by the same share.
    public static func bySun(_ runs: [ShelfRun], sunShare: (String) -> Float) -> [ShelfGroup] {
        let s = runs.map { ($0, sunShare($0.key)) }
        func order(_ a: (ShelfRun, Float), _ b: (ShelfRun, Float)) -> Int {
            let c = sgn(b.1, a.1)
            return c != 0 ? c : RunFacts.natural(a.0.title, b.0.title)
        }
        let sun = s.filter { $0.1 >= 0.5 }, shade = s.filter { $0.1 < 0.5 }
        var out: [ShelfGroup] = []
        if !sun.isEmpty { out.append(ShelfGroup(keys: sorted(sun, order).map { $0.0.key }, sun: true)) }
        if !shade.isEmpty { out.append(ShelfGroup(keys: sorted(shade, order).map { $0.0.key }, sun: false)) }
        return out
    }

    /// Open first (by lift inside), then the closed, then the runs with no lift report (a group with no flag).
    public static func byOpen(_ runs: [ShelfRun], bottom: (String) -> Float?, runOpen: (String) -> Bool?) -> [ShelfGroup] {
        let order = byLift(runs, bottom: bottom).flatMap(\.keys)
        var out: [ShelfGroup] = []
        for v in [Bool?.some(true), Bool?.some(false), Bool?.none] {
            let part = order.filter { runOpen($0) == v }
            if !part.isEmpty { out.append(ShelfGroup(keys: part, open: v)) }
        }
        return out
    }

    /// New snow: the most centimetres first (then by name); one group.
    public static func bySnow(_ runs: [ShelfRun], snowCm: (String) -> Double) -> [ShelfGroup] {
        let s = sorted(runs) { a, b in
            let c = sgn(snowCm(b.key), snowCm(a.key))
            return c != 0 ? c : RunFacts.natural(a.title, b.title)
        }
        return [ShelfGroup(keys: s.map(\.key))]
    }

    public static func groups(_ sort: ShelfSort, runs: [ShelfRun], bottom: (String) -> Float?, sunShare: ((String) -> Float)?,
                              runOpen: ((String) -> Bool?)? = nil, snowCm: ((String) -> Double)? = nil) -> [ShelfGroup] {
        switch sort {
        case .open: if let o = runOpen { return byOpen(runs, bottom: bottom, runOpen: o) }; return byLift(runs, bottom: bottom)
        case .snow: if let s = snowCm { return bySnow(runs, snowCm: s) }; return byLift(runs, bottom: bottom)
        case .lift: return byLift(runs, bottom: bottom)
        case .easy: return easyToHard(runs)
        case .long: return longest(runs)
        case .sun: if let s = sunShare { return bySun(runs, sunShare: s) }; return byLift(runs, bottom: bottom)
        }
    }

    /// True when the group's own title already starts with the chip's name ("In the sun now · 15" under the chip "In the sun
    /// now", "Open · 4" under "Open"): the strip then shows the group title alone, so the name is not said twice.
    public static func groupTitleLeads(_ g: ShelfGroup?) -> Bool {
        guard let g else { return false }
        return g.sun == true || g.open == true
    }

    /// The cards in order, each with its group.
    public static func flat(_ groups: [ShelfGroup]) -> [ShelfFlat] {
        return groups.enumerated().flatMap { (i, g) in g.keys.map { ShelfFlat(key: $0, group: g, groupIndex: i) } }
    }

    /// Which card the shelf opens on: the run chosen last since the app opened; else, with "where am I" on a run or a lift,
    /// that run or the first card of the lift's group; else the first card.
    public static func start(_ flat: [ShelfFlat], last: String?, hereRun: String?, hereLift: String?) -> Int {
        func at(_ k: String?) -> Int? { k.flatMap { kk in flat.firstIndex { $0.key == kk } } }
        if let i = at(last) { return i }
        if let i = at(hereRun) { return i }
        if let l = hereLift, let i = flat.firstIndex(where: { $0.group.lift == l }) { return i }
        return 0
    }

    /// A new order keeps the middle card the same run (section 2); its place in the new row.
    public static func keep(_ flat: [ShelfFlat], key: String?) -> Int { key.flatMap { k in flat.firstIndex { $0.key == k } } ?? 0 }

    /// What the mountain lights for the middle card: its group's runs by lift or by colour, the six longest by length; the
    /// lens chips light nothing (they paint).
    public static func lit(_ sort: ShelfSort, group: ShelfGroup?, flat: [ShelfFlat]) -> Set<String> {
        switch sort {
        case .lift, .easy: return Set(group?.keys ?? [])
        case .long: return Set(flat.prefix(6).map(\.key))
        default: return []
        }
    }

    /// The six longest in rank order (1 to 6), for the discs on the mountain.
    public static func ranks(_ sort: ShelfSort, flat: [ShelfFlat]) -> [String] { sort == .long ? flat.prefix(6).map(\.key) : [] }

    /// A tick's height in dp (12 to 30) by its value between `lo` and `hi`; an even height when there is no spread.
    public static func tickHeight(_ v: Float, _ lo: Float, _ hi: Float) -> Float {
        if hi - lo < 1e-6 { return 20 }
        return 12 + 18 * min(max((v - lo) / (hi - lo), 0), 1)
    }

    /// Which tick a touch at `x` of `width` is on, among `n` (the first at the start side, `rtl` mirrored).
    public static func tickAt(x: Float, width: Float, n: Int, rtl: Bool) -> Int {
        if n <= 0 || width <= 0 { return 0 }
        let f = min(max(x / width, 0), 0.9999)
        return min(max(Int((rtl ? 1 - f : f) * Float(n)), 0), n - 1)
    }

    /// The length on a card: km with one decimal (half up), under 1,000 m in metres rounded to 10; `km` tells which.
    public static func length(_ m: Int) -> (text: String, km: Bool) {
        if m < 1000 { return (String(((m + 5) / 10) * 10), false) }
        let t = (m + 50) / 100
        return ("\(t / 10).\(t % 10)", true)
    }
}

/// K06, "from the station" (the handoff's section 3): the runs that go down from a top station, those whose fromLifts hold a
/// lift that ends there (a shared station gathers every lift's runs, each run once), the longest first.
public enum FromStation {
    public static func runs(topOf: Set<String>, all: [(run: ShelfRun, from: [String])]) -> [ShelfRun] {
        var seen = Set<String>()
        let hits = all.filter { $0.from.contains { topOf.contains($0) } }.map(\.run).filter { seen.insert($0.key).inserted }
        return Shelf.sorted(hits) { a, b in
            if a.len != b.len { return a.len > b.len ? -1 : 1 }
            return RunFacts.natural(a.title, b.title)
        }
    }
}

/// K06 opening by itself (the handoff's section 3): with "where am I" on, after a ride on a lift, once the location is off the
/// lift and within 80 m of that lift's top station; once for each ride.
public struct StationAuto: Sendable {
    private var riding: String?
    public init() {}

    /// `onLift` the lift the location is on now (nil off any lift); `toTop` metres from a lift's top station. The lift reached, once.
    public mutating func feed(onLift: String?, toTop: (String) -> Float?) -> String? {
        if let l = onLift { riding = l; return nil }
        guard let r = riding, let d = toTop(r), d <= 80 else { return nil }
        riding = nil
        return r
    }
}

/// What a strip tick is coloured by (the theme turns a tone into a colour).
public enum Tone: String, Sendable { case run, sun, shade, open, closed, unknown, snowHi, snowLo, none }

/// One tick of the strip: the run, its height in dp (12 to 30), its tone, and whether a group starts here (a wider gap).
public struct TickSpec: Sendable, Equatable {
    public let key: String, h: Float, tone: Tone, groupStart: Bool
    public init(key: String, h: Float, tone: Tone, groupStart: Bool) { self.key = key; self.h = h; self.tone = tone; self.groupStart = groupStart }
}

/// The big number's unit, and the caption under it (the variables are in `a` and `b`).
public enum AUnit: String, Sendable { case min, deg, km, m, pct, cm, wordOpen, wordClosed, none }
public enum Cap: String, Sendable { case back, steep, rank, sun, open, closed, snow, none }
public struct ShelfAnswer: Sendable, Equatable {
    public let num: String, unit: AUnit, cap: Cap, a: String, b: String
    public init(_ num: String, _ unit: AUnit, _ cap: Cap, a: String = "", b: String = "") {
        self.num = num; self.unit = unit; self.cap = cap; self.a = a; self.b = b
    }
}

public enum ShelfAnswers {
    /// The strip's ticks for `sort`, in the cards' order; `sunShare` 0 to 1, `open` nil for no report, `snowCm` for the run.
    public static func ticks(_ sort: ShelfSort, flat: [ShelfFlat], by: [String: ShelfRun], sunShare: (String) -> Float?,
                             open: (String) -> Bool?, snowCm: (String) -> Double?) -> [TickSpec] {
        let rs: [(run: ShelfRun, group: Int)] = flat.compactMap { f in by[f.key].map { (run: $0, group: f.groupIndex) } }
        func spread(_ f: (ShelfRun) -> Float) -> (Float, Float) {
            let v = rs.map { f($0.run) }
            return (v.min() ?? 0, v.max() ?? 0)
        }
        let (sl, sh) = spread { Float($0.steep) }
        let (ll, lh) = spread { Float($0.len) }
        let snowMax: Float = rs.map { Float(snowCm($0.run.key) ?? 0) }.max() ?? 0
        var prev: Int? = nil
        return rs.map { (r, g) -> TickSpec in
            let start = prev != nil && prev != g
            prev = g
            switch sort {
            case .lift: return TickSpec(key: r.key, h: 20, tone: .run, groupStart: start)
            case .easy: return TickSpec(key: r.key, h: Shelf.tickHeight(Float(r.steep), sl, sh), tone: .run, groupStart: start)
            case .long: return TickSpec(key: r.key, h: Shelf.tickHeight(Float(r.len), ll, lh), tone: .run, groupStart: start)
            case .sun:
                let s = sunShare(r.key)
                return TickSpec(key: r.key, h: Shelf.tickHeight(s ?? 0, 0, 1), tone: (s ?? 0) >= 0.5 ? .sun : .shade, groupStart: start)
            case .open:
                switch open(r.key) {
                case .some(true): return TickSpec(key: r.key, h: 30, tone: .open, groupStart: start)
                case .some(false): return TickSpec(key: r.key, h: 12, tone: .closed, groupStart: start)
                case .none: return TickSpec(key: r.key, h: 12, tone: .unknown, groupStart: start)
                }
            case .snow:
                let c = snowCm(r.key) ?? 0
                let tone: Tone = c >= 10 ? .snowHi : (c >= 1 ? .snowLo : .none)
                return TickSpec(key: r.key, h: Shelf.tickHeight(Float(c), 0, snowMax), tone: tone, groupStart: start)
            }
        }
    }

    private static func round(_ x: Double) -> Int { Int((x + 0.5).rounded(.down)) }

    /// The big number of `r` for `sort` (the table of the handoff, version 2). `rank` 1 based in the longest order, `n` the number of cards.
    public static func answer(_ sort: ShelfSort, _ r: ShelfRun, rank: Int, n: Int, sunShare: Float?, open: Bool?, snowCm: Double?) -> ShelfAnswer {
        switch sort {
        case .lift:
            if let b = r.back, let m = r.backMin { return ShelfAnswer(m, .min, .back, a: b) }
            return ShelfAnswer("–", .none, .none)
        case .easy: return ShelfAnswer(String(r.steep), .deg, .steep)
        case .long:
            let (v, km) = Shelf.length(r.len)
            return ShelfAnswer(v, km ? .km : .m, .rank, a: String(rank), b: String(n))
        case .sun:
            guard let s = sunShare else { return ShelfAnswer("–", .none, .none) }
            return ShelfAnswer(String(Int((s * 100 + 0.5).rounded(.down))), .pct, .sun)
        case .open:
            switch open {
            case .some(true): return ShelfAnswer("", .wordOpen, .open, a: r.lift ?? "")
            case .some(false): return ShelfAnswer("", .wordClosed, .closed, a: r.lift ?? "")
            case .none: return ShelfAnswer("–", .none, .none)
            }
        case .snow:
            guard let c = snowCm else { return ShelfAnswer("–", .none, .none) }
            return ShelfAnswer(String(round(c)), .cm, .snow)
        }
    }

    /// Whether the snow chip has anything to paint: some run with a centimetre or more.
    public static func anySnow(_ runs: [ShelfRun], snowCm: (ShelfRun) -> Double?) -> Bool { runs.contains { (snowCm($0) ?? 0) >= 1 } }
}
