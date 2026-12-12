import Foundation

/// Round 4 of the redesign (decision 84, board L06): the day painted on the mountain, as lines of light coloured by speed.
/// Port of Android `redesign/DayPaint.kt`; values in `DayPaintTests`. Pure: built off the main thread and never sent anywhere
/// (no coordinate leaves the phone). The speed is a 5 s mean of the Doppler speed and the position a 7 s mean, for drawing
/// only; a gap of more than 10 s breaks the line; only the descents are light, the lifts a dotted chord.
public enum DayPaint {
    /// One second of the day: site metres (`Geo`) and km/h (nil: the phone could not say).
    public struct Pt: Sendable {
        public var t: Int64, x: Float, y: Float, kmh: Double?
        public init(t: Int64, x: Float, y: Float, kmh: Double?) { self.t = t; self.x = x; self.y = y; self.kmh = kmh }
    }
    /// A part of the day by the analysis: its type and times.
    public struct Seg: Sendable {
        public var type: String, t0: Int64, t1: Int64
        public init(type: String, t0: Int64, t1: Int64) { self.type = type; self.t0 = t0; self.t1 = t1 }
    }
    /// A stretch of a descent: `xy` pairs in metres, and the band (0 to 4) and time of each point.
    public struct Line: Sendable {
        public var xy: [Float], band: [Int], t: [Int64]
        public init(xy: [Float], band: [Int], t: [Int64]) { self.xy = xy; self.band = band; self.t = t }
    }
    /// The whole day thinned: time, place, band, and whether it is in a descent.
    public struct Track: Sendable {
        public var t: [Int64] = [], x: [Float] = [], y: [Float] = [], band: [Int] = [], down: [Bool] = []
        public init() {}
        public init(t: [Int64], x: [Float], y: [Float], band: [Int], down: [Bool]) { self.t = t; self.x = x; self.y = y; self.band = band; self.down = down }

        /// The place at `time`: x, y between the two points around it.
        public func at(_ time: Int64) -> (x: Float, y: Float)? {
            if t.isEmpty { return nil }
            if time <= t[0] { return (x[0], y[0]) }
            if time >= t[t.count - 1] { return (x[t.count - 1], y[t.count - 1]) }
            var lo = 0, hi = t.count - 1
            while hi - lo > 1 { let m = (lo + hi) / 2; if t[m] <= time { lo = m } else { hi = m } }
            let f = Float(time - t[lo]) / Float(max(t[hi] - t[lo], 1))
            return (x[lo] + (x[hi] - x[lo]) * f, y[lo] + (y[hi] - y[lo]) * f)
        }
    }
    /// The day as drawn: the descents' lines, the lifts' chords (x0, y0, x1, y1) with their times, the thinned track.
    public struct Day: Sendable {
        public var lines: [Line], lifts: [[Float]]
        public var liftT: [[Int64]] = []
        public var track = Track()
        public var t0: Int64 = 0, t1: Int64 = 0
        public init(lines: [Line], lifts: [[Float]], liftT: [[Int64]] = [], track: Track = Track(), t0: Int64 = 0, t1: Int64 = 0) {
            self.lines = lines; self.lifts = lifts; self.liftT = liftT; self.track = track; self.t0 = t0; self.t1 = t1
        }
        public var points: Int { lines.reduce(0) { $0 + $1.band.count } }
    }

    public static let trackMax = 1200
    public static let bands: [Double] = [20, 35, 50, 62]
    /// The light by day and at night, slow to fast, as 0xRRGGBB.
    public static let day: [UInt32] = [0xCFC2F4, 0xA98BEE, 0x7C4FE0, 0xB02FC4, 0xE0246E]
    public static let night: [UInt32] = [0x5B46A8, 0x8A6BE6, 0xB99CFF, 0xF3A6F0, 0xFFF2FA]
    public static let caseDay: UInt32 = 0xFFFFFF
    public static let caseNight: UInt32 = 0x050A16
    public static let liftDay: UInt32 = 0x22303F
    public static let liftNight: UInt32 = 0xC9D5E2
    public static let gapMs: Int64 = 10_000
    /// Up to 20k vertices in the day's buffer (the architect): two per point.
    public static let maxPoints = 10_000

    public static func band(_ kmh: Double) -> Int { bands.filter { kmh >= $0 }.count }

    /// A centred mean of `w` values, the ends repeated (numpy's edge padding).
    static func mean(_ v: [Double], _ w: Int) -> [Double] {
        let h = w / 2, n = v.count
        return (0..<n).map { i in
            var s = 0.0
            for k in -h...h { s += v[min(max(i + k, 0), n - 1)] }
            return s / Double(w)
        }
    }

    /// First index with `t[i] >= x` (Kotlin's binarySearch insertion point, equal values first).
    private static func lower(_ t: [Int64], _ x: Int64) -> Int {
        var lo = 0, hi = t.count
        while lo < hi { let m = (lo + hi) / 2; if t[m] < x { lo = m + 1 } else { hi = m } }
        return lo
    }

    public static func build(_ pts: [Pt], _ segs: [Seg], max maxP: Int = maxPoints) -> Day {
        if pts.isEmpty { return Day(lines: [], lifts: []) }
        let kmh = mean(pts.map { $0.kmh ?? 0 }, 5)
        let xs = mean(pts.map { Double($0.x) }, 7), ys = mean(pts.map { Double($0.y) }, 7)
        let t = pts.map(\.t)
        func from(_ t0: Int64) -> Int { lower(t, t0) }
        func until(_ t1: Int64) -> Int { let i = lower(t, t1); return i < t.count && t[i] == t1 ? i + 1 : i }
        var runs: [[Int]] = []
        for s in segs where s.type == "descent" {
            let a = from(s.t0), b = min(until(s.t1), pts.count)
            var start = a
            if a + 1 <= b {
                for i in (a + 1)...b where i == b || t[i] - t[i - 1] > gapMs {
                    if i - start >= 2 { runs.append(Array(start..<i)) }
                    start = i
                }
            }
        }
        let total = runs.reduce(0) { $0 + $1.count }
        let step = total > maxP ? Int((Double(total) / Double(maxP)).rounded(.up)) : 1
        var lines: [Line] = []
        for r in runs {
            // every step-th point, and always the last, so a stretch keeps its end
            let keep = r.enumerated().filter { $0.offset % step == 0 || $0.offset == r.count - 1 }.map(\.element)
            var xy: [Float] = []
            for k in keep { xy.append(Float(xs[k])); xy.append(Float(ys[k])) }
            if keep.count >= 2 { lines.append(Line(xy: xy, band: keep.map { band(kmh[$0]) }, t: keep.map { t[$0] })) }
        }
        var lifts: [[Float]] = [], liftT: [[Int64]] = []
        for s in segs where s.type == "lift" {
            let a = from(s.t0), b = min(until(s.t1), pts.count) - 1
            if b > a { lifts.append([Float(xs[a]), Float(ys[a]), Float(xs[b]), Float(ys[b])]); liftT.append([t[a], t[b]]) }
        }
        var down = [Bool](repeating: false, count: pts.count)
        for r in runs { for i in r { down[i] = true } }
        let ts = Swift.max((pts.count + trackMax - 1) / trackMax, 1)
        var ki = Array(stride(from: 0, to: pts.count, by: ts))
        if ki.last != pts.count - 1 { ki.append(pts.count - 1) }
        let track = Track(t: ki.map { t[$0] }, x: ki.map { Float(xs[$0]) }, y: ki.map { Float(ys[$0]) },
                          band: ki.map { band(kmh[$0]) }, down: ki.map { down[$0] })
        return Day(lines: lines, lifts: lifts, liftT: liftT, track: track, t0: t[0], t1: t[t.count - 1])
    }

    /// "The day in a minute" (board L08): the film's clock; `ms` is, for each second of the day from `t0`, the film's time.
    public struct Film: Sendable {
        public var t0: Int64, ms: [Float]
        public init(t0: Int64, ms: [Float]) { self.t0 = t0; self.ms = ms }
        public var length: Float { ms.last ?? 0 }
        /// The day's time at film time `f` (ms).
        public func at(_ f: Float) -> Int64 {
            if ms.isEmpty { return t0 }
            let top = ms.count - 1
            if f <= 0 { return t0 }
            if f >= ms[top] { return t0 + Int64(top) * 1000 }
            var lo = 0, hi = top
            while hi - lo > 1 { let m = (lo + hi) / 2; if ms[m] <= f { lo = m } else { hi = m } }
            let k = (f - ms[lo]) / Swift.max(ms[hi] - ms[lo], 1e-3)
            return t0 + Int64((Float(lo) + k) * 1000)
        }
        /// The film time at the day's time `t`.
        public func of(_ t: Int64) -> Float {
            if ms.count < 2 { return 0 }
            let s = Swift.min(Swift.max(Float(t - t0) / 1000, 0), Float(ms.count - 1))
            let i = Swift.max(Swift.min(Int(s), ms.count - 2), 0)
            return ms[i] + (ms[i + 1] - ms[i]) * (s - Float(i))
        }
    }

    /// A second of a descent counts once, any other second a quarter, the `slow` ms around the top speed three times.
    public static func film(_ d: Day, maxAt: Int64?, seconds: Float = 60, slow: Int64 = 6_000) -> Film {
        if d.t1 <= d.t0 { return Film(t0: d.t0, ms: [0]) }
        let n = Int((d.t1 - d.t0) / 1000) + 1
        var w = [Float](repeating: 0.25, count: n)
        for l in d.lines where l.t.count >= 2 {
            for i in 0..<(l.t.count - 1) {
                let a = Int((l.t[i] - d.t0) / 1000), b = Int((l.t[i + 1] - d.t0) / 1000)
                if a < Swift.min(b, n) { for k in a..<Swift.min(b, n) where k >= 0 { w[k] = 1 } }
            }
        }
        if let m = maxAt { for k in 0..<n where abs(d.t0 + Int64(k) * 1000 - m) <= slow { w[k] = 3 } }
        var sum: Float = 0
        for k in 0..<(n - 1) { sum += w[k] }
        if sum <= 0 { return Film(t0: d.t0, ms: [Float](repeating: 0, count: n)) }
        var ms = [Float](repeating: 0, count: n)
        var acc: Float = 0
        for k in 1..<n { acc += w[k - 1] / sum * seconds * 1000; ms[k] = acc }
        return Film(t0: d.t0, ms: ms)
    }

    /// The box of the day's lines, in metres: x0, y0, x1, y1.
    public static func box(_ d: Day) -> [Float]? {
        var x0 = Float.greatestFiniteMagnitude, y0 = Float.greatestFiniteMagnitude
        var x1 = -Float.greatestFiniteMagnitude, y1 = -Float.greatestFiniteMagnitude
        for l in d.lines { for i in 0..<(l.xy.count / 2) {
            x0 = Swift.min(x0, l.xy[i * 2]); x1 = Swift.max(x1, l.xy[i * 2]); y0 = Swift.min(y0, l.xy[i * 2 + 1]); y1 = Swift.max(y1, l.xy[i * 2 + 1])
        } }
        return x0 > x1 ? nil : [x0, y0, x1, y1]
    }

    /// A lift's chord as a dotted line: short pieces along it (8 m on, 40 m period).
    public static func dots(_ c: [Float], on: Float = 8, period: Float = 40) -> [[Float]] {
        let len = hypot(c[2] - c[0], c[3] - c[1])
        if len < 1 { return [] }
        var out: [[Float]] = []
        var d: Float = 0
        while d < len {
            let e = Swift.min(d + on, len)
            let f0 = d / len, f1 = e / len
            out.append([c[0] + (c[2] - c[0]) * f0, c[1] + (c[3] - c[1]) * f0, c[0] + (c[2] - c[0]) * f1, c[1] + (c[3] - c[1]) * f1])
            d += period
        }
        return out
    }
}
