import Foundation

/// C-1 by numbers (Pini, 14.12.2026: the camera does not centre on the new lifts and the carpet). After a tour stop's camera has
/// settled, its item's points on the screen are measured against the free band the stop frames into (under the top pill, over the
/// shelf): where the item's box centre sits, how much of the band it spans, and whether all of it is inside. Android's QA does the same
/// idea in `app/android/qa/run.sh`; this is the iPhone's own rule, read by the tour's QA readout and held by `WnFrameCheckTests`.
public enum WnFrameCheck {
    /// The box centre may sit this share of the band's width or height away from the band's middle.
    public static let centreSlack = 0.15
    /// The item must span at least this share of the band (in the band's tighter direction), unless the stage is at its closest.
    /// 0.12: a small item framed at the live model's 520 m floor (the 200 m carpet, Android .13) counts as framed (I-W4).
    public static let minSpan = 0.12
    /// Points may stick out of the band by this many points (a line's end on the band's edge).
    public static let edgeSlack = 6.0

    public struct Result: Equatable, Sendable {
        /// The box centre's offset from the band's middle, as shares of the band's width and height (+ is right and down).
        public let dx: Double, dy: Double
        /// The larger of the box's width share and height share of the band.
        public let span: Double
        /// Every point inside the band (with `edgeSlack`).
        public let inside: Bool
        /// How many points were measured (points the stage could not project are left out).
        public let n: Int
        public let ok: Bool
    }

    /// `pts`: the item's points on the screen; `width`: the screen's; `top`, `bottom`: the band between the two screen heights;
    /// `atMaxZoom`: the stage cannot frame any closer (the picture at its zoom limit), so a small item may span less.
    public static func measure(_ pts: [(x: Double, y: Double)], width: Double, top: Double, bottom: Double, atMaxZoom: Bool = false) -> Result? {
        let ok = pts.filter { $0.x.isFinite && $0.y.isFinite }
        guard ok.count >= 2, width > 1, bottom - top > 1 else { return nil }
        let bandH = bottom - top
        var x0 = Double.infinity, x1 = -Double.infinity, y0 = Double.infinity, y1 = -Double.infinity
        for p in ok { x0 = min(x0, p.x); x1 = max(x1, p.x); y0 = min(y0, p.y); y1 = max(y1, p.y) }
        let dx = ((x0 + x1) / 2 - width / 2) / width
        let dy = ((y0 + y1) / 2 - (top + bandH / 2)) / bandH
        let span = max((x1 - x0) / width, (y1 - y0) / bandH)
        let inside = x0 >= -edgeSlack && x1 <= width + edgeSlack && y0 >= top - edgeSlack && y1 <= bottom + edgeSlack
        let pass = abs(dx) <= centreSlack && abs(dy) <= centreSlack && inside && (span >= minSpan || atMaxZoom) && span <= 1.05
        return Result(dx: dx, dy: dy, span: span, inside: inside, n: ok.count, ok: pass)
    }

    /// One line for the QA readout and the log: `stop 1 carpet live dx +0.02 dy -0.05 span 0.38 in 1 OK`.
    public static func line(stop: Int, id: String, stage: String, _ r: Result?) -> String {
        guard let r else { return "stop \(stop) \(id) \(stage) no points" }
        func f(_ v: Double) -> String { (v >= 0 ? "+" : "") + String(format: "%.2f", v) }
        return "stop \(stop) \(id) \(stage) dx \(f(r.dx)) dy \(f(r.dy)) span \(String(format: "%.2f", r.span)) in \(r.inside ? 1 : 0) n \(r.n) \(r.ok ? "OK" : "FAIL")"
    }
}
