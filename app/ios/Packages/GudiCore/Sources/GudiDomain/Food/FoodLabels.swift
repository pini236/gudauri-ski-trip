import Foundation

/// The food map's chips (L-1, decision 109): "all" (the default), "in the village", "on the mountain". The split is the app's
/// existing `inVillage` rule (`FoodItem.inVillage`), unchanged.
public enum FoodChip: String, CaseIterable, Sendable {
    case all, village, mountain

    /// The area name the shared fixture uses for a place (`village` or `mountain`).
    public static func area(_ inVillage: Bool) -> String { inVillage ? FoodChip.village.rawValue : FoodChip.mountain.rawValue }

    /// Whether a place is in this chip's focus ("all": every place).
    public func focuses(inVillage: Bool) -> Bool {
        switch self {
        case .all: return true
        case .village: return inVillage
        case .mountain: return !inVillage
        }
    }

    /// The list on the sheet: only the chip's places, in the order given.
    public func list(_ items: [FoodItem]) -> [FoodItem] { items.filter { focuses(inVillage: $0.inVillage) } }

    /// The count on each chip.
    public static func counts(_ items: [FoodItem]) -> [FoodChip: Int] {
        let v = items.filter(\.inVillage).count
        return [.all: items.count, .village: v, .mountain: items.count - v]
    }

    /// The QA flag `tab` of the old two tabs (0 village, 1 mountain) and the new names; anything else is "all".
    public static func qa(_ s: String?) -> FoodChip {
        switch s ?? "" {
        case "0", "village": return .village
        case "1", "mountain": return .mountain
        default: return .all
        }
    }
}

/// What the food map frames when it opens (design section 3, "Opening").
public enum FoodOpening: Equatable, Sendable {
    /// a place chosen from a station or a list elsewhere (`foodFocus`): that place, as today
    case place(String)
    /// "where am I" has a place: me and my nearest places
    case me
    /// no location: the village places (the chip stays "all")
    case village

    public static func rule(focus: String?, hasMe: Bool) -> FoodOpening {
        if let focus { return .place(focus) }
        return hasMe ? .me : .village
    }
}

/// Clusters, plain pins, names and quiet dots of the food map: the reference rule `tools/maplabels/rules.js` (`food`), held by
/// `tools/fixtures/food-clusters.json` (architect condition 3). Pure, on screen points; the screen recomputes it when the camera
/// rests, and the pins themselves follow every frame.
public enum FoodLabels {
    public static let radius = 30.0, minCluster = 3, nameW = 78.0, nameH = 30.0

    public struct Pin: Sendable {
        public let id: String, x: Double, y: Double, area: String
        public init(id: String, x: Double, y: Double, area: String) { self.id = id; self.x = x; self.y = y; self.area = area }
    }
    public struct Cluster: Equatable, Sendable {
        public let ids: [String], n: Int, x: Double, y: Double
    }
    public struct Result: Equatable, Sendable {
        public var clusters: [Cluster] = [], plain: [String] = [], named: [String] = [], quiet: [String] = [], off: [String] = []
        public static let empty = Result()
    }
    /// The free map area on the screen.
    public struct Box: Sendable {
        public let x0: Double, y0: Double, x1: Double, y1: Double
        public init(x0: Double, y0: Double, x1: Double, y1: Double) { self.x0 = x0; self.y0 = y0; self.x1 = x1; self.y1 = y1 }
    }

    /// `chip`: "all", "village" or "mountain". Places outside the chip are quiet; in-focus places outside `view` are off; the rest
    /// are taken nearest `centre` first (ties by id), each seed takes every remaining place strictly closer than 30 to it; three or
    /// more make a counted cluster at their mean, fewer are plain, and a single place is named unless its 78 x 30 box overlaps a
    /// name already placed.
    public static func place(_ pins: [Pin], chip: String, centre: (x: Double, y: Double), view v: Box) -> Result {
        var r = Result()
        var focus: [Pin] = []
        for p in pins {
            if chip != FoodChip.all.rawValue && p.area != chip { r.quiet.append(p.id) }
            else if p.x < v.x0 || p.x > v.x1 || p.y < v.y0 || p.y > v.y1 { r.off.append(p.id) }
            else { focus.append(p) }
        }
        func d(_ p: Pin, _ x: Double, _ y: Double) -> Double { hypot(p.x - x, p.y - y) }
        var left = focus.sorted { a, b in
            let da = d(a, centre.x, centre.y), db = d(b, centre.x, centre.y)
            return da != db ? da < db : a.id < b.id
        }
        var boxes: [Pin] = []
        while !left.isEmpty {
            let seed = left.removeFirst()
            let near = left.filter { d($0, seed.x, seed.y) < radius }
            let nearIds = Set(near.map(\.id))
            left.removeAll { nearIds.contains($0.id) }
            let g = [seed] + near
            if g.count >= minCluster {
                let sx = g.reduce(0) { $0 + $1.x }, sy = g.reduce(0) { $0 + $1.y }
                r.clusters.append(Cluster(ids: g.map(\.id), n: g.count, x: r1(sx / Double(g.count)), y: r1(sy / Double(g.count))))
                continue
            }
            for p in g {
                r.plain.append(p.id)
                if g.count == 1, boxes.allSatisfy({ abs($0.x - p.x) >= nameW || abs($0.y - p.y) >= nameH }) {
                    boxes.append(p); r.named.append(p.id)
                }
            }
        }
        return r
    }

    private static func r1(_ v: Double) -> Double { (v * 10).rounded() / 10 }

    /// The village layer (roads and buildings) shows on the live model only this close: screen points per metre on the ground.
    /// The painted village is 0.62 points a metre at 390 wide; the layer fades in between `layerFrom` and `layerFull`.
    public static let layerFrom = 0.25, layerFull = 0.4
    public static func layerAlpha(pointsPerMetre k: Double) -> Double {
        guard k.isFinite else { return 0 }
        return min(max((k - layerFrom) / (layerFull - layerFrom), 0), 1)
    }
}

extension VillageFrame {
    /// The picture's points per metre on the ground (village.json `proj.S`).
    public var scale: Double { s }

    /// The picture point (x, y) back to the site's metres (x east, y south) on the ground at the frame's height `zref`; nil beyond
    /// the table. The inverse of `project` (the table `F` rises with the distance north).
    public func unproject(x px: Double, y py: Double) -> (x: Double, y: Double)? {
        guard s != 0 else { return nil }
        let e = (px - w / 2) / s + c0
        let want = (yc - py) / s
        var d: Double?
        for i in 0..<(f.count - 1) {
            let a = f[i], b = f[i + 1]
            if (want >= a && want <= b) || (want <= a && want >= b) {
                let t = b == a ? 0 : (want - a) / (b - a)
                d = (Double(i) + t) * step; break
            }
        }
        guard let d else { return nil }
        let n = d + c1 - near
        // the site's metres: y is south (Geo.y = -(lat - lat0) * ky), and both share the origin 42.51, 44.495
        return (e, -n)
    }
}
