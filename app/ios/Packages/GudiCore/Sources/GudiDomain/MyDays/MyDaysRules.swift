import Foundation

/// "My ski days" and the records (P.24, handoff 2026-11-27-redesign-my-days, sections 3 and 4): the pure parts: the window
/// framing of a day card, the speed strip, the trip's bars, the wedge of the steepest descent. Port of Android
/// `MyDaysRules`; values in `tools/fixtures/my-days.json`.
public enum MyDaysRules {
    /// From this font scale on the layouts switch (Android `BigText.FROM`).
    public static let bigTextFrom: Float = 1.3

    /// A window's picture scale and offset.
    public struct Frame: Equatable, Sendable {
        public var k: Float, ox: Float, oy: Float
        public init(k: Float, ox: Float, oy: Float) { self.k = k; self.ox = ox; self.oy = oy }
    }

    /// Frames a window `w` by `h` on the picture (`vw` by `vh` points) around `pts` (lists of x, y pairs, NaN skipped): the
    /// points with a 25% margin on each side, at least the scale that covers the window, never past the picture's edge.
    /// Without a point: the whole picture, centred, at the covering scale.
    public static func frame(pts: [[Float]], w: Float, h: Float, vw: Float, vh: Float, margin: Float = 0.25) -> Frame {
        let cover = max(w / vw, h / vh)
        var a0 = Float.greatestFiniteMagnitude, a1 = -Float.greatestFiniteMagnitude
        var b0 = Float.greatestFiniteMagnitude, b1 = -Float.greatestFiniteMagnitude
        for l in pts {
            for i in 0..<(l.count / 2) {
                let x = l[i * 2], y = l[i * 2 + 1]
                if x.isNaN || y.isNaN { continue }
                a0 = min(a0, x); a1 = max(a1, x); b0 = min(b0, y); b1 = max(b1, y)
            }
        }
        if a0 > a1 { return Frame(k: cover, ox: (w - vw * cover) / 2, oy: (h - vh * cover) / 2) }
        let ew = max(a1 - a0, 1) * (1 + 2 * margin), eh = max(b1 - b0, 1) * (1 + 2 * margin)
        let k = max(cover, min(w / ew, h / eh))
        func clamp(_ v: Float, _ lo: Float, _ hi: Float) -> Float { min(max(v, lo), hi) }
        let ox = clamp(w / 2 - (a0 + a1) / 2 * k, min(w - vw * k, 0), 0)
        let oy = clamp(h / 2 - (b0 + b1) / 2 * k, min(h - vh * k, 0), 0)
        return Frame(k: k, ox: ox, oy: oy)
    }

    /// One descent as drawn: the band (0 to 4) and time of each point.
    public struct Line: Equatable, Sendable {
        public var band: [Int], t: [Int64]
        public init(band: [Int], t: [Int64]) { self.band = band; self.t = t }
    }

    /// The speed strip of a day: the bands of the descents in time order, nothing between them (no lifts).
    public static func strip(_ lines: [Line]) -> [Int] {
        lines.enumerated().sorted { a, b in
            let ta = a.element.t.first ?? 0, tb = b.element.t.first ?? 0
            return ta != tb ? ta < tb : a.offset < b.offset
        }.flatMap { $0.element.band }
    }

    /// `bands` thinned to at most `n` cells (each the fastest band it covers), so a strip draws in a fixed number of cells.
    public static func cells(_ bands: [Int], _ n: Int) -> [Int] {
        if bands.isEmpty || n <= 0 { return [] }
        if bands.count <= n { return bands }
        return (0..<n).map { c in
            let from = c * bands.count / n
            let to = max(from + 1, (c + 1) * bands.count / n)
            var m = 0
            for i in from..<min(to, bands.count) { m = max(m, bands[i]) }
            return m
        }
    }

    /// The bars' heights, 0..1, the biggest day full (a day with no drop has a stub of 0.06); empty without days.
    public static func bars(_ drops: [Double]) -> [Float] {
        guard let top = drops.max() else { return [] }
        return drops.map { top <= 0 ? 0.06 : min(max(Float($0 / top), 0.06), 1) }
    }

    /// The descent bars of the "most descents" tile: height of each descent's drop, 0..1.
    public static func descentBars(_ drops: [Double]) -> [Float] { bars(drops) }

    /// The wedge of the steepest descent: the slope's angle in degrees to the end point of a wedge `width` wide (x, y; y up).
    public static func wedge(deg: Double, width: Float = 1) -> [Float] {
        let a = min(max(deg, 0), 89) * Double.pi / 180
        return [width, Float(Double(width) * tan(a))]
    }

    /// What a day card says in its tag: a record on that day, or a cut day; the record wins when both.
    public enum Tag: String, Sendable { case none, record, cut }
    public static func tag(isRecordDay: Bool, cut: Bool) -> Tag { isRecordDay ? .record : (cut ? .cut : .none) }

    /// The trip's four numbers over the days (descents, drop m, ski km) for days with a summary.
    public struct TripSum: Equatable, Sendable { public var days: Int, descents: Int, dropM: Double, km: Double }
    /// `days`: (descents, dropM, skiDistM) per day.
    public static func sum(_ days: [(descents: Int, dropM: Double, skiM: Double)]) -> TripSum {
        TripSum(days: days.count, descents: days.reduce(0) { $0 + $1.descents }, dropM: days.reduce(0) { $0 + $1.dropM },
                km: days.reduce(0) { $0 + $1.skiM } / 1000)
    }

    /// Equal to the tolerance used for records (the day that set it).
    public static func same(_ a: Double, _ b: Double) -> Bool { abs(a - b) < 0.05 * max(1.0, abs(b) / 1000.0) }

    /// X3: the trip's four totals per row: all four, or two rows of two from font scale 1.3 (the approved rule).
    public static func statsPerRow(fontScale: Float) -> Int { fontScale >= bigTextFrom ? 2 : 4 }

    /// X3: the next smaller size of a number that does not fit (90%, never under 12).
    public static func shrink(_ size: Float) -> Float { max(12, size * 0.9) }
}
