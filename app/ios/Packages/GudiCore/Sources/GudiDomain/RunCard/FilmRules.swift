import Foundation

/// "To go down in a film" (board K12, part 4's handoff, section 14): the run's longest line, top down, with what the film's
/// sheet and rail read at a distance along it. A port of Android's redesign/FilmRules.kt; the shared cases are in
/// tools/fixtures/film.json. `path` is x, height, y triples in metres; no other data, no guess.
public final class FilmLine: Sendable {
    private let path: [Float]
    private let n: Int
    private let cum: [Float]

    public init(path: [Float]) {
        self.path = path
        n = path.count / 3
        var c = [Float](repeating: 0, count: max(path.count / 3, 1))
        if path.count / 3 > 1 {
            for i in 1..<(path.count / 3) {
                c[i] = c[i - 1] + hypot(path[i * 3] - path[i * 3 - 3], path[i * 3 + 2] - path[i * 3 - 1])
            }
        }
        cum = c
    }

    /// The line's length (when a run is partial, this, not the run's length, is what the film shows).
    public var length: Float { n < 2 ? 0 : cum[n - 1] }

    /// The point at `d` metres along the line: x, height, y.
    public func at(_ d: Float) -> [Float] {
        var out: [Float] = [0, 0, 0]
        if n == 0 { return out }
        if n == 1 { return [path[0], path[1], path[2]] }
        let dd = min(max(d, 0), length)
        var i = 0
        while i < n - 2 && cum[i + 1] < dd { i += 1 }
        let seg = max(cum[i + 1] - cum[i], 0.01)
        let f = min(max((dd - cum[i]) / seg, 0), 1)
        for j in 0..<3 { out[j] = path[i * 3 + j] + (path[(i + 1) * 3 + j] - path[i * 3 + j]) * f }
        return out
    }

    private static func round(_ x: Float) -> Int { Int((x + 0.5).rounded(.down)) }

    /// The height here, as the flight's readout (the snow 4 m under the draped line), whole metres.
    public func altAt(_ d: Float) -> Int { FilmLine.round(at(d)[1] - 4) }

    /// The slope here in whole degrees, over 30 m of the line; never negative.
    public func slopeAt(_ d: Float) -> Int {
        let a = at(max(d - 15, 0)), b = at(min(d + 15, length))
        let run = max(hypot(b[0] - a[0], b[2] - a[2]), 1)
        let deg = atan(Double(max(a[1] - b[1], 0) / run)) * 180 / Double.pi
        return FilmLine.round(Float(deg))
    }

    /// Where the camera looks at `d`: down the line (60 m behind to 120 m ahead).
    public func yawAt(_ d: Float) -> Float {
        let a = at(max(d - 60, 0)), b = at(min(d + 120, length))
        return atan2(-(b[0] - a[0]), -(b[2] - a[2]))
    }

    /// The descent in height from the top to `d`, metres (only downhill counts).
    public func dropAt(_ d: Float) -> Float { max(at(0)[1] - at(d)[1], 0) }

    /// The point on the line nearest (x, y): its distance along the line, and how far it is from the line.
    public func nearest(x: Float, y: Float) -> (at: Float, off: Float) {
        if n < 2 { return (0, Float.greatestFiniteMagnitude) }
        var best = Float.greatestFiniteMagnitude
        var atD: Float = 0
        for i in 0..<(n - 1) {
            let ax = path[i * 3], ay = path[i * 3 + 2], bx = path[(i + 1) * 3], by = path[(i + 1) * 3 + 2]
            let dx = bx - ax, dy = by - ay
            let l2 = dx * dx + dy * dy
            let t: Float = l2 < 1e-6 ? 0 : min(max(((x - ax) * dx + (y - ay) * dy) / l2, 0), 1)
            let dist = hypot(x - (ax + dx * t), y - (ay + dy * t))
            if dist < best { best = dist; atD = cum[i] + (cum[i + 1] - cum[i]) * t }
        }
        return (atD, best)
    }
}

/// A run that meets the film's line at `at` metres along it.
public struct FilmJoin: Sendable, Equatable {
    public let at: Float
    public let run: String
    public init(at: Float, run: String) { self.at = at; self.run = run }
}

public enum FilmRules {
    /// Two pieces of a run meet when one's bottom is this close to the other's top (Sportuli 2's gaps are 11 and 28 m).
    public static let chainM: Float = 30

    private struct Way { let len: Float; let steps: [[Int]] }

    /// The film's line: the run's pieces (each top down, x, height, y) joined where one ends at, or one branches off, the
    /// next one's top (within `chainM`), the longest such way down. Nothing is drawn between two pieces.
    public static func chain(_ pieces: [[Float]]) -> [Float]? {
        let ps = pieces.filter { $0.count >= 6 }
        if ps.isEmpty { return nil }
        let cums: [[Float]] = ps.map { l in
            var c = [Float](repeating: 0, count: l.count / 3)
            if c.count > 1 { for i in 1..<c.count { c[i] = c[i - 1] + hypot(l[i * 3] - l[i * 3 - 3], l[i * 3 + 2] - l[i * 3 - 1]) } }
            return c
        }
        func from(_ p: Int, _ a: Int, _ seen: Set<Int>) -> Way {
            let l = ps[p], n = l.count / 3, c = cums[p]
            var top = Way(len: c[n - 1] - c[a], steps: [[p, a, n - 1]])
            for q in ps.indices where !seen.contains(q) {
                // where along this piece the other one starts (its top within chainM of a point here, past a)
                var k = -1
                var gap = chainM
                for i in a..<n {
                    let g = hypot(ps[q][0] - l[i * 3], ps[q][2] - l[i * 3 + 2])
                    if g <= gap { gap = g; k = i }
                }
                if k < 0 { continue }
                var seen2 = seen
                seen2.insert(q)
                let rest = from(q, 0, seen2)
                let w = Way(len: c[k] - c[a] + rest.len, steps: [[p, a, k]] + rest.steps)
                if w.len > top.len { top = w }
            }
            return top
        }
        var way: Way? = nil
        for p in ps.indices {
            let w = from(p, 0, [p])
            if way == nil || w.len > way!.len { way = w }
        }
        var out: [Float] = []
        for st in way!.steps {
            let l = ps[st[0]]
            for i in st[1]...st[2] {
                if out.count >= 3 && hypot(l[i * 3] - out[out.count - 3], l[i * 3 + 2] - out[out.count - 1]) < 0.5 { continue }
                for j in 0..<3 { out.append(l[i * 3 + j]) }
            }
        }
        return out.count >= 6 ? out : nil
    }

    /// The film's pace: a steady 10 m a second along the line, times the speed; a value to show, not a measurement.
    public static let base: Float = 10
    /// The speed button: ×8 first, then ×2, ×4, and round.
    public static let speeds = [8, 2, 4]
    public static func nextSpeed(_ s: Int) -> Int {
        let i = speeds.firstIndex(of: s) ?? -1
        return speeds[(max(i, 0) + 1) % speeds.count]
    }

    /// A run's end within this of the line meets it (the rule of the connections in the data).
    public static let joinM: Float = 60

    /// Where other runs meet the line: for each end (top and bottom) of each other run, the nearest point of the line, only
    /// when within `joinM`; the run's name once, at its first meeting. `ends`: the run's name with its end points (x, y).
    public static func joins(line: FilmLine, selfName: String, ends: [(name: String, pts: [[Float]])]) -> [FilmJoin] {
        var out: [String: Float] = [:]
        for (name, pts) in ends where name != selfName {
            for p in pts {
                let (at, off) = line.nearest(x: p[0], y: p[1])
                if off <= joinM { out[name] = min(out[name] ?? Float.greatestFiniteMagnitude, at) }
            }
        }
        return out.map { FilmJoin(at: $0.value, run: $0.key) }.sorted { $0.at != $1.at ? $0.at < $1.at : $0.run < $1.run }
    }

    /// The next meeting ahead of `d` and how far, rounded to 10 m, or nil after the last. A meeting under 5 m ahead is behind you already.
    public static func next(_ joins: [FilmJoin], _ d: Float) -> (metres: Int, run: String)? {
        guard let j = joins.first(where: { $0.at - d >= 5 }) else { return nil }
        return (Int(((j.at - d) / 10 + 0.5).rounded(.down)) * 10, j.run)
    }

    /// The rail's steps for the screen reader: 100 m along the line.
    public static let stepM: Float = 100

    /// A tick for each 100 m of height lost. `lastBand` is the 100 m band of the last tick; the result is the new band (or
    /// the same), and whether to tick. At ×8 no more than one tick in 150 ms (`sinceMs` since the last one).
    public static func tick(line: FilmLine, d: Float, lastBand: Int, sinceMs: Int64, speed: Int) -> (band: Int, tick: Bool) {
        let band = Int(line.dropAt(d) / 100)
        if band == lastBand { return (band, false) }
        if speed >= 8 && sinceMs < 150 { return (lastBand, false) }
        return (band, true)
    }

    /// Whether the slope here is 25 degrees or more.
    public static func strong(line: FilmLine, d: Float) -> Bool { line.slopeAt(d) >= 25 }
}

/// The flight strip's clock and bar (RK6; Android's `RideFilm`): the dot goes down the film's line at `FilmRules.base` times the
/// speed, a step never longer than 0.1 s; the bar's fraction comes from a touch, from the start side (mirrored in a
/// right-to-left layout). Shared cases: tools/fixtures/film.json, "clock".
public enum FilmClock {
    /// Starts by itself after this long (not with reduced motion, nor with a screen reader).
    public static let startDelayMs = 600
    /// The card comes back this long after the dot reaches the bottom.
    public static let closeDelayMs = 500
    /// The strip has no speed button (Pini, 30.11.2026): it flies at the first speed.
    public static var speed: Int { FilmRules.speeds[0] }

    public static func advance(d: Float, length: Float, speed: Int, dt: Float) -> (d: Float, ended: Bool) {
        let nd = min(max(d + FilmRules.base * Float(speed) * min(max(dt, 0), 0.1), 0), length)
        return (nd, nd >= length)
    }

    public static func atEnd(d: Float, length: Float) -> Bool { d >= length - 0.5 }

    public static func fraction(d: Float, length: Float) -> Float { length > 0 ? min(max(d / length, 0), 1) : 0 }

    /// How far along the line a touch at `x` of a bar `width` wide is, 0 to 1.
    public static func touch(x: Float, width: Float, rtl: Bool) -> Float {
        guard width > 0 else { return 0 }
        let f = min(max(x / width, 0), 1)
        return rtl ? 1 - f : f
    }
}
