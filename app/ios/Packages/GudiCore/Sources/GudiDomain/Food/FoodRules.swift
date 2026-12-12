import Foundation

/// Where a place is, as the food screen says it (Android's `FoodWhere`, UX pass part 4). A blank lift is "the station's only lifts have no name".
public enum FoodWhere: Equatable, Sendable {
    case fromLift(metres: Int, lift: String)
    case nearTop(lift: String)
    case nearBottom(lift: String)
    case onRun(lift: String)
    case none
}

public struct FoodItem: Sendable, Equatable {
    public let place: Place
    public let inVillage: Bool
    public let `where`: FoodWhere
    public let height: Double
}

/// The painted village's frame (village.json `proj`, the picture's 390 x 560 points): a place is in the village when the picture draws it
/// inside the frame (decision FD). Android's `PeakData.Proj.project`. The mountain's geo is the site's own (`Geo`).
public struct VillageFrame: Sendable {
    let w: Double, h: Double, s: Double, c0: Double, c1: Double, near: Double, yc: Double, zref: Double, step: Double
    let f: [Double], c: [Double]
    /// The picture's size in points (390 x 560 today).
    public var width: Double { w }
    public var height: Double { h }

    /// `village-frame.json` as `tools/build-ios-data.py` writes it; nil when it is not that.
    public static func parse(_ data: Data) -> VillageFrame? {
        guard let o = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let w = o["W"] as? Double, let h = o["H"] as? Double, let s = o["S"] as? Double,
              let c = o["c"] as? [Double], c.count == 2, let near = o["near"] as? Double, let yc = o["y_c"] as? Double,
              let zref = o["zref"] as? Double, let step = o["step"] as? Double,
              let f = o["F"] as? [Double], let cc = o["C"] as? [Double], f.count == cc.count, f.count > 1 else { return nil }
        return VillageFrame(w: w, h: h, s: s, c0: c[0], c1: c[1], near: near, yc: yc, zref: zref, step: step, f: f, c: cc)
    }

    static let kx = 111_320 * cos(42.51 * .pi / 180), ky = 111_320.0

    /// The picture point of (lat, lon) at height `zref`; nil beyond the table.
    public func project(lat: Double, lon: Double) -> (x: Double, y: Double)? {
        let e = (lon - 44.495) * Self.kx, n = (lat - 42.51) * Self.ky
        let u = e - c0, d = n - c1 + near
        let i = d / step, i0 = Int(i.rounded(.down)), t = i - Double(i0)
        guard i0 >= 0, i0 + 1 < f.count else { return nil }
        let ff = f[i0] * (1 - t) + f[i0 + 1] * t, cc = c[i0] * (1 - t) + c[i0 + 1] * t
        return (w / 2 + s * u, yc - s * (ff + (zref - zref) * cc))
    }

    public func contains(lat: Double, lon: Double) -> Bool {
        guard let p = project(lat: lat, lon: lon) else { return false }
        return p.x >= 0 && p.x <= w && p.y >= 0 && p.y <= h
    }
}

/// The food screen's list, pure: kinds food and cafe, one row per name, the village by distance and the mountain from the top down.
public enum FoodRules {
    /// `liftName` gives a lift's name by its id (blank or nil: no name); `height` a place's ground height.
    public static func items(_ places: Places, liftName: (String) -> String?, inVillage: (Place) -> Bool, height: (Place) -> Double) -> [FoodItem] {
        var seen = Set<String>()
        let cand = places.places.filter { ($0.kind == "food" || $0.kind == "cafe") }
            .filter { p in guard let n = p.name?.trimmingCharacters(in: .whitespaces), !n.isEmpty else { return false }; return seen.insert(n.lowercased()).inserted }
        func name(_ id: String) -> String? { liftName(id).flatMap { $0.isEmpty ? nil : $0 } }
        struct At { let d: Int; let lift: String; let bottom: Bool }
        var at: [String: At] = [:]
        for s in places.stations {
            for n in places.near(s) {
                var e: (String, Bool)?
                for en in s.ends { if let nm = name(en.liftId) { e = (nm, en.bottom); break } }
                if e == nil, let f = s.ends.first { e = ("", f.bottom) }
                guard let e else { continue }
                if (at[n.place.id]?.d ?? Int.max) > n.d { at[n.place.id] = At(d: n.d, lift: e.0, bottom: e.1) }
            }
        }
        let out: [FoodItem] = cand.map { p in
            let vil = inVillage(p), a = at[p.id]
            let w: FoodWhere
            if p.slope, let ln = p.liftId.flatMap(name) { w = .onRun(lift: ln) }
            else if let a {
                if vil { w = a.lift.isEmpty ? .none : .fromLift(metres: ((a.d + 5) / 10) * 10, lift: a.lift) }
                else { w = a.bottom ? .nearBottom(lift: a.lift) : .nearTop(lift: a.lift) }
            } else { w = .none }
            return FoodItem(place: p, inVillage: vil, where: w, height: height(p))
        }
        let v = out.filter { $0.inVillage }, r = out.filter { !$0.inVillage }
        func m(_ i: FoodItem) -> Int { if case .fromLift(let m, _) = i.where { return m }; return Int.max }
        return v.enumerated().sorted { m($0.element) != m($1.element) ? m($0.element) < m($1.element) : $0.offset < $1.offset }.map(\.element)
            + r.enumerated().sorted { $0.element.height != $1.element.height ? $0.element.height > $1.element.height : $0.offset < $1.offset }.map(\.element)
    }
}

/// The sheet's detents and the pins' rules (P.27, 30.11.2026), pure; heights in points.
public enum FoodMap {
    public static let peak = 214.0, half = 452.0, card = 176.0
    public static let top = 60.0, pinGap = 14.0, onePlaceM = 800.0, manyPlacesM = 500.0

    /// The sheet's height after a drag ended at `h`, with `vUp` pt/s upward: the nearest stop, a fling jumps one.
    public static func settle(_ h: Double, vUp: Double, stops: [Double] = [peak, half]) -> Double {
        let s = stops.sorted()
        if vUp > 900 { return s.first { $0 > h + 1 } ?? s.last! }
        if vUp < -900 { return s.last { $0 < h - 1 } ?? s.first! }
        return s.min { abs($0 - h) < abs($1 - h) }!
    }

    /// Whether a pin at (x, y) is drawn: the whole circle on the screen, below the top limit and above the sheet's edge (less the gap).
    public static func pinShown(x: Double, y: Double, width: Double, topLimit: Double, sheetTop: Double, gap: Double, radius: Double = 0) -> Bool {
        !x.isNaN && !y.isNaN && x - radius >= 0 && x + radius <= width && y - radius >= topLimit && y + radius <= sheetTop - gap
    }

    /// The items nearest first from (x, y) metres.
    public static func byDistance(_ items: [FoodItem], x: Double, y: Double, geo: (Place) -> (Double, Double)) -> [FoodItem] {
        items.enumerated().sorted { a, b in
            let pa = geo(a.element.place), pb = geo(b.element.place)
            let da = (pa.0 - x) * (pa.0 - x) + (pa.1 - y) * (pa.1 - y), db = (pb.0 - x) * (pb.0 - x) + (pb.1 - y) * (pb.1 - y)
            return da != db ? da < db : a.offset < b.offset
        }.map(\.element)
    }

    /// The village picture's pins, spread as Android's `VillageMarks.spread`: a pin under 30 points from one already placed moves aside 34
    /// (the lower ones place first). Same order out as in.
    public static func spread(_ pins: [(x: Double, y: Double)]) -> [(x: Double, y: Double)] {
        var out = [(x: Double, y: Double)?](repeating: nil, count: pins.count)
        var placed: [(x: Double, y: Double)] = []
        for i in pins.indices.sorted(by: { pins[$0].y != pins[$1].y ? pins[$0].y < pins[$1].y : $0 < $1 }) {
            var p = pins[i]
            while placed.contains(where: { hypot($0.x - p.x, $0.y - p.y) < 30 }) { p.x += 34 }
            out[i] = p; placed.append(p)
        }
        return out.map { $0! }
    }

    /// Where the picture sits on a screen `w` x `h` with the peek sheet `peek` high: scaled to fill the width and down to the sheet's top,
    /// centred sideways (Android's `LiveFood`: `kk`, `xOff`).
    public static func pictureFit(screenW w: Double, screenH h: Double, peek: Double, picW: Double, picH: Double) -> (k: Double, xOff: Double) {
        let k = max(w / picW, (h - peek) / picH)
        return (k, (w - picW * k) / 2)
    }

    /// I7c (review V1): where the picture sits when the pins' x range `xs` should be centred (not the picture): the fill scale of `pictureFit`,
    /// the offset moved toward the pins but never so far that the picture leaves a side of the screen bare.
    public static func villageFit(screenW w: Double, screenH h: Double, peek: Double, picW: Double, picH: Double, xs: (min: Double, max: Double)?) -> (k: Double, xOff: Double) {
        let f = pictureFit(screenW: w, screenH: h, peek: peek, picW: picW, picH: picH)
        guard let xs else { return f }
        let want = w / 2 - (xs.min + xs.max) / 2 * f.k
        return (f.k, min(0, max(w - picW * f.k, want)))
    }

    /// I7c (review V1): the village pins spread inside a box. Pins closer than `minDist` push each other apart (a coincident pair
    /// along a fixed angle by index), and every step clamps back into the box, so none leaves the screen and all of them stay visible.
    /// Same order out as in; deterministic.
    public static func relax(_ pins: [(x: Double, y: Double)], minDist: Double = 30, xMin: Double, xMax: Double, yMin: Double, yMax: Double) -> [(x: Double, y: Double)] {
        var p = pins.map { (x: min(max($0.x, xMin), xMax), y: min(max($0.y, yMin), yMax)) }
        guard p.count > 1 else { return p }
        for _ in 0..<200 {
            var moved = false
            for i in p.indices { for j in p.indices where j > i {
                var dx = p[j].x - p[i].x, dy = p[j].y - p[i].y
                var d = hypot(dx, dy)
                if d >= minDist { continue }
                if d < 0.01 { let a = Double(j) * 2.399963; dx = cos(a); dy = sin(a); d = 1 }
                let push = (minDist - d) / 2 + 0.05
                p[i].x -= dx / d * push; p[i].y -= dy / d * push
                p[j].x += dx / d * push; p[j].y += dy / d * push
                moved = true
            } }
            for i in p.indices { p[i].x = min(max(p[i].x, xMin), xMax); p[i].y = min(max(p[i].y, yMin), yMax) }
            if !moved { break }
        }
        return p
    }

    /// P.28: the "+ meetup" pill on the group tile: only with a group of mine and a meetup flow to open.
    public static func meetPillShown(groups: Int, canMeet: Bool) -> Bool { groups > 0 && canMeet }
}
