import Foundation

/// People on the mountain (group live location, M-15; design note 3): where member circles, stacks and names go, in
/// screen points. The same rule as tools/peoplemarks/rules.js, held by tools/fixtures/people-marks.json. Who is drawn at
/// all is the server's answer, never decided here.
public enum PeopleMarks {
    public static let stale = 60.0, gone = 600.0
    /// A member closer than `meR` to my dot slides `slide` away from it; two circles closer than `touch` stack.
    public static let meR = 24.0, slide = 20.0, touch = 30.0
    /// A name's box, centred `nameDy` under its circle.
    public static let nameW = 90.0, nameH = 22.0, nameDy = 26.0

    public struct Box: Sendable, Equatable {
        public var x, y, w, h: Double
        public init(x: Double, y: Double, w: Double, h: Double) { self.x = x; self.y = y; self.w = w; self.h = h }
    }

    public struct View: Sendable, Equatable {
        public var x0, y0, x1, y1: Double
        public init(x0: Double, y0: Double, x1: Double, y1: Double) { self.x0 = x0; self.y0 = y0; self.x1 = x1; self.y1 = y1 }
    }

    public struct In: Sendable, Equatable {
        public var id: String, x: Double, y: Double, age: Double
        public init(id: String, x: Double, y: Double, age: Double) { self.id = id; self.x = x; self.y = y; self.age = age }
    }

    public struct Mark: Sendable, Equatable {
        public var front: String, ids: [String], n: Int
        public var x: Double, y: Double
        public var stale: Bool, slid: Bool, named: Bool
    }

    public struct Out: Sendable, Equatable {
        public var marks: [Mark]
        /// Drawing order (fronts, then "me" last, on top).
        public var order: [String]
        /// In the list, off the screen: the edge chip's candidates.
        public var off: [String]
        /// Over 10 minutes: off the map, kept in the list.
        public var gone: [String]
    }

    static func r1(_ v: Double) -> Double { (v * 10 + 0.5).rounded(.down) / 10 }
    static func dist(_ ax: Double, _ ay: Double, _ bx: Double, _ by: Double) -> Double { ((ax - bx) * (ax - bx) + (ay - by) * (ay - by)).squareRoot() }
    static func hit(_ a: Box, _ b: Box) -> Bool { abs(a.x - b.x) < (a.w + b.w) / 2 && abs(a.y - b.y) < (a.h + b.h) / 2 }

    private struct P { var id: String; var x: Double; var y: Double; var stale: Bool; var slid: Bool }

    public static func people(view: View, centre: (x: Double, y: Double), me: (x: Double, y: Double)?, members: [In], blocks: [Box]) -> Out {
        var gone: [String] = [], off: [String] = [], live: [P] = []
        for m in members {
            if m.age >= Self.gone { gone.append(m.id); continue }
            var p = P(id: m.id, x: m.x, y: m.y, stale: m.age > stale, slid: false)
            if let me {
                let dd = dist(p.x, p.y, me.x, me.y)
                if dd < meR {
                    let ux = dd > 0 ? (p.x - me.x) / dd : 1, uy = dd > 0 ? (p.y - me.y) / dd : 0
                    p.x = r1(p.x + ux * slide); p.y = r1(p.y + uy * slide); p.slid = true
                }
            }
            guard p.x >= view.x0, p.x <= view.x1, p.y >= view.y0, p.y <= view.y1 else { off.append(p.id); continue }
            live.append(p)
        }
        live.sort { a, b in
            let da = dist(a.x, a.y, centre.x, centre.y), db = dist(b.x, b.y, centre.x, centre.y)
            return da != db ? da < db : a.id < b.id
        }
        var left = live, marks: [Mark] = [], boxes = blocks
        while let seed = left.first {
            let g = left.filter { dist($0.x, $0.y, seed.x, seed.y) < touch }
            let ids = Set(g.map(\.id))
            left.removeAll { ids.contains($0.id) }
            var m = Mark(front: seed.id, ids: g.map(\.id), n: g.count, x: r1(seed.x), y: r1(seed.y),
                         stale: g.allSatisfy(\.stale), slid: seed.slid, named: false)
            let box = Box(x: m.x, y: m.y + nameDy, w: nameW, h: nameH)
            if boxes.allSatisfy({ !hit($0, box) }) { m.named = true; boxes.append(box) }
            marks.append(m)
        }
        // stale under live, then nearer the bottom on top; my dot always last
        var order = marks.sorted { a, b in
            if a.stale != b.stale { return a.stale }
            if a.y != b.y { return a.y < b.y }
            return a.front < b.front
        }.map(\.front)
        if me != nil { order.append("me") }
        return Out(marks: marks, order: order, off: off, gone: gone)
    }
}
