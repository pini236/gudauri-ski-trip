import Foundation

/// The one placement rule for the lift name flag, the shelf's run name pill and the edge chip (L-2, L-3, decision 109, architect
/// condition 2). A line-for-line port of `tools/maplabels/rules.js` (the spec); `MapLabelsTests` runs every case of
/// `tools/fixtures/map-flags.json`. Screen points, origin top left. Rules in words: `tools/fixtures/README.md`, "Map labels".
public enum MapLabels {
    public static let margin = 16.0, gap = 12.0, stem = 10.0
    /// Under the back button and the top pill: a flag above the anchor never starts higher (design section 1).
    public static let topLimit = 100.0
    /// The edge chip's top when the run is above (under the top pill, design section 2).
    public static let chipTop = 108.0
    /// The edge chip shows when less than this share of the run's line is on the screen.
    public static let chipShare = 0.2
    /// The flag's look (design section 1) and the chip's height.
    public static let flagH = 32.0, chipH = 44.0
    /// "צד Kobi" beside the compass, then it folds to the circle.
    public static let kobiLabelMs = 3500.0
    /// The name pill crossfades between runs; the flag, line and quiet leave together.
    public static let crossfadeMs = 120.0, leaveMs = 200.0

    public struct Point: Equatable, Sendable { public var x: Double, y: Double; public init(x: Double, y: Double) { self.x = x; self.y = y } }
    public struct Box: Equatable, Sendable { public var x: Double, y: Double, w: Double, h: Double; public init(x: Double, y: Double, w: Double, h: Double) { self.x = x; self.y = y; self.w = w; self.h = h } }
    public struct Stem: Equatable, Sendable { public var x: Double, y1: Double, y2: Double }

    public struct Flag: Equatable, Sendable {
        public var side: String        // above | below
        public var anchored: String    // station | line
        public var anchor: Point
        public var flag: Box
        public var stem: Stem?
        public var slid: Bool
        public var lifted: Bool
    }

    public struct Chip: Equatable, Sendable {
        public var edge: String        // top | bottom | left | right
        public var chip: Box
        public var arrowDeg: Int
        public var clamped: Bool
    }

    static func clamp(_ v: Double, _ lo: Double, _ hi: Double) -> Double { max(lo, min(hi, v)) }
    /// JS `Math.round`: halves go up (towards +infinity), also for negative numbers.
    static func jsRound(_ v: Double) -> Double { (v + 0.5).rounded(.down) }
    static func r1js(_ v: Double) -> Double { jsRound(v * 10) / 10 }

    /// The name flag (lift) or tag (run): above the anchor with a stem, flipped below near the top or outside the model, never under
    /// the sheet, slid along the screen; a hidden station anchors to the line's highest visible point. nil: no flag.
    public static func flag(screenW W: Double, topLimit: Double = topLimit, sheetTop: Double, w: Double, h: Double,
                            anchor: Point, line: [Point] = [], aboveInModel: Bool = true) -> Flag? {
        var a = anchor, anchored = "station"
        if a.y >= sheetTop {
            var best: Point?
            for p in line where p.y >= 0 && p.y < sheetTop && p.x >= 0 && p.x <= W {
                if best == nil || p.y < best!.y { best = p }
            }
            guard let b = best else { return nil }
            a = b; anchored = "line"
        }
        var side = "above", top = a.y - stem - h
        if top < topLimit || !aboveInModel { side = "below"; top = a.y + stem }
        let maxTop = sheetTop - gap - h
        var lifted = false
        if top > maxTop { top = maxTop; lifted = true }
        var left = a.x - w / 2
        let maxL = W - margin - w
        let slid = left < margin || left > maxL
        left = maxL < margin ? margin : clamp(left, margin, maxL)
        let sx = clamp(a.x, left + h / 2, left + w - h / 2)
        let y1 = side == "above" ? top + h : a.y, y2 = side == "above" ? a.y : top
        return Flag(side: side, anchored: anchored, anchor: Point(x: r1js(a.x), y: r1js(a.y)),
                    flag: Box(x: r1js(left), y: r1js(top), w: w, h: h),
                    stem: y2 > y1 ? Stem(x: r1js(sx), y1: r1js(y1), y2: r1js(y2)) : nil, slid: slid, lifted: lifted)
    }

    /// The edge chip after a hand pan: only when less than 20 percent of the run is on the screen and its middle (`target`) is outside the
    /// free area (x 0...w, y chipTop...sheetTop). nil: no chip.
    public static func chip(screenW W: Double, chipTop: Double = chipTop, sheetTop: Double, w: Double, h: Double,
                            onScreen: Double, target t: Point) -> Chip? {
        let outside = t.x < 0 || t.x > W || t.y < chipTop || t.y > sheetTop
        guard onScreen < chipShare, outside else { return nil }
        let edge = t.y < chipTop ? "top" : t.y > sheetTop ? "bottom" : t.x < 0 ? "left" : "right"
        let lowest = sheetTop - gap - h
        var x: Double, y: Double, clamped = false
        if edge == "top" || edge == "bottom" {
            y = edge == "top" ? chipTop : lowest
            x = t.x - w / 2; let cx = clamp(x, margin, W - margin - w); clamped = cx != x; x = cx
        } else {
            x = edge == "left" ? margin : W - margin - w
            y = t.y - h / 2; let cy = clamp(y, chipTop, lowest); clamped = cy != y; y = cy
        }
        let deg = atan2(t.y - (y + h / 2), t.x - (x + w / 2)) * 180 / .pi
        return Chip(edge: edge, chip: Box(x: r1js(x), y: r1js(y), w: w, h: h), arrowDeg: Int(jsRound(deg)), clamped: clamped)
    }

    /// The share (0...1) of a projected line on the screen's free area: points that did not project (behind the camera) count as off.
    public static func onScreen(_ pts: [Point?], screenW W: Double, top: Double, bottom: Double) -> Double {
        guard !pts.isEmpty else { return 0 }
        let n = pts.reduce(0) { c, p in
            guard let p, p.x >= 0, p.x <= W, p.y >= top, p.y <= bottom else { return c }
            return c + 1
        }
        return Double(n) / Double(pts.count)
    }

    /// The Kobi side label beside the compass: shown for 3.5 s from arrival, then it folds to the circle (also with reduced motion,
    /// where only the needle's turn is cut). `ms` since arrival.
    public static func kobiLabelShown(ms: Double) -> Bool { ms >= 0 && ms < kobiLabelMs }

    /// Up to `n` evenly spaced points of a line (always the first and the last), so a per-frame projection stays cheap.
    public static func sample<T>(_ line: [T], n: Int = 24) -> [T] {
        guard line.count > n, n >= 2 else { return line }
        return (0..<n).map { line[Int((Double($0) * Double(line.count - 1) / Double(n - 1)).rounded())] }
    }
}
