import SwiftUI
import GudiData
import GudiDomain

/// What part I4 reads from the site's data: the shelf's runs, the lift bottoms, the run shapes (Android's `ShelfData`).
/// No new data contract: it all comes from `RunsAndLifts` and the terrain.
struct RunsData {
    let runs: RunsAndLifts
    let terrain: Terrain
    let shelfRuns: [ShelfRun]
    let byKey: [String: ShelfRun]
    let bottoms: [String: Float]
    private let withLifts: [(run: ShelfRun, from: [String])]
    private let factsByKey: [String: RunFacts]

    init(runs: RunsAndLifts, terrain: Terrain) {
        self.runs = runs
        self.terrain = terrain
        var facts: [String: RunFacts] = [:]
        let named = runs.pistes.filter(\.named)
        let liftByName = Dictionary(runs.lifts.map { ($0.name, $0) }, uniquingKeysWith: { a, _ in a })
        var shelf: [ShelfRun] = []
        for p in named {
            let f = RunFacts.of(terrain, p)
            if let f { facts[p.key] = f }
            let back = p.toLifts.first
            shelf.append(ShelfRun(key: p.key, title: p.name, color: p.color, kind: p.kind, len: Int(p.len.rounded()),
                                  drop: f?.drop ?? 0, steep: f.map { RunFacts.deg($0.maxG) } ?? 0,
                                  lift: p.fromLifts.first, back: back, backMin: back.flatMap { liftByName[$0]?.dur }, top: f?.top ?? 0))
        }
        self.factsByKey = facts
        shelfRuns = shelf
        let by = Dictionary(shelf.map { ($0.key, $0) }, uniquingKeysWith: { a, _ in a })
        byKey = by
        withLifts = named.compactMap { p in by[p.key].map { (run: $0, from: p.fromLifts) } }
        var b: [String: Float] = [:]
        for l in runs.lifts {
            guard let e = Self.ends(l, terrain) else { continue }
            let h = Float(min(terrain.elev(e.0.x, e.0.y), terrain.elev(e.1.x, e.1.y)))
            b[l.name] = min(b[l.name] ?? .greatestFiniteMagnitude, h)
        }
        bottoms = b
    }

    func piste(_ key: String) -> Piste? { runs.pistes.first { $0.key == key } }
    func facts(_ key: String) -> RunFacts? { factsByKey[key] }

    /// A lift's two ends in projected metres (first and last point of its cable).
    static func ends(_ l: Lift, _ t: Terrain) -> (CGPoint, CGPoint)? {
        let line = l.line
        guard let a = line.first, let z = line.last, line.count >= 2 else { return nil }
        return (CGPoint(x: a.x, y: a.y), CGPoint(x: z.x, y: z.y))
    }

    /// The top end of a lift: the higher of its two ends.
    func top(of lift: Lift) -> CGPoint? {
        guard let (a, z) = Self.ends(lift, terrain) else { return nil }
        return terrain.elev(a.x, a.y) >= terrain.elev(z.x, z.y) ? a : z
    }

    /// K06: the runs that go down from the top station of `liftNames` (a shared station gathers every lift's runs).
    func fromStation(topOf: Set<String>) -> [ShelfRun] {
        FromStation.runs(topOf: topOf, all: withLifts.map { (run: $0.run, from: $0.from) })
    }

    /// "To go down in a film": the run's longest way down, top to bottom, in projected metres with the ground's height (x, height, y),
    /// from the pieces of its lines joined within `FilmRules.chainM` (Android's `filmLine`). nil when there is no such way.
    func filmLine(_ key: String) -> FilmLine? {
        guard let p = piste(key) else { return nil }
        let pieces: [[Float]] = p.lines.map { RunFacts.topDown(terrain, $0) }.filter { $0.count >= 2 }
            .map { l in l.flatMap { [Float($0.x), Float(terrain.elev($0.x, $0.y)), Float($0.y)] } }
            .sorted { $0[1] > $1[1] }
        return FilmRules.chain(pieces).map { FilmLine(path: $0) }
    }

    /// A run's line turned so its start is up and its end down, in a box of `w` by `h` with a margin of `m` (points).
    func shape(_ key: String, w: CGFloat, h: CGFloat, m: CGFloat) -> [[CGPoint]] {
        guard let p = piste(key) else { return [] }
        let lines = p.lines.map { RunFacts.topDown(terrain, $0) }.filter { $0.count >= 2 }
        guard let a = lines.first?.first, let zl = lines.last?.last else { return [] }
        let ang = Double.pi / 2 - atan2(zl.y - a.y, zl.x - a.x)
        let c = cos(ang), s = sin(ang)
        let turned = lines.map { l in l.map { CGPoint(x: $0.x * c - $0.y * s, y: $0.x * s + $0.y * c) } }
        let all = turned.flatMap { $0 }
        guard let x0 = all.map(\.x).min(), let x1 = all.map(\.x).max(), let y0 = all.map(\.y).min(), let y1 = all.map(\.y).max() else { return [] }
        let k = min((w - 2 * m) / max(x1 - x0, 1), (h - 2 * m) / max(y1 - y0, 1))
        let ox = (w - (x1 - x0) * k) / 2, oy = (h - (y1 - y0) * k) / 2
        return turned.map { l in l.map { CGPoint(x: ox + ($0.x - x0) * k, y: oy + ($0.y - y0) * k) } }
    }
}

/// A run's plate colour (Android's `plate`).
func runPlate(_ c: String) -> Color {
    switch c {
    case "green": return Color(red: 0x17 / 255, green: 0x8A / 255, blue: 0x4A / 255)
    case "blue": return Color(red: 0x1B / 255, green: 0x6F / 255, blue: 0xDB / 255)
    case "red": return Color(red: 0xD8 / 255, green: 0x36 / 255, blue: 0x2C / 255)
    default: return Color(red: 0x14 / 255, green: 0x17 / 255, blue: 0x1B / 255)
    }
}

/// The words on a card: colour and level (Android's `shelfKind`, `shelfBack`).
enum RunWords {
    static func colour(_ c: String) -> String {
        switch c { case "green": return S.commonColorGreen; case "blue": return S.commonColorBlue; case "red": return S.commonColorRed; default: return S.commonColorBlack }
    }
    static func level(_ c: String) -> String {
        switch c { case "red": return S.mapDifficultyIntermediate; case "black": return S.mapDifficultyHard; default: return S.mapDifficultyEasy }
    }
    static func kind(_ r: ShelfRun) -> String {
        switch r.kind {
        case "ski-way": return S.mapLegendWay
        case "beginner-area": return colour(r.color) + " · " + S.appShelfBeginner
        default: return colour(r.color) + " · " + level(r.color)
        }
    }
    static func back(_ r: ShelfRun) -> String {
        guard let b = r.back else { return S.appShelfBackNone }
        if let m = r.backMin { return S.appShelfBack(lift: b, min: m) }
        return S.appShelfBackNomin(lift: b)
    }
}
