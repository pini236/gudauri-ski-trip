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

    // MARK: shape (I-W7, Pini 15.12: "make sure the positions are identical")

    /// The largest residual allowed after the best affine fit, as a share of the screen box's larger side. Rotation, scale, the
    /// camera's tilt (a squash) and the picture's painted foreshortening are free; a wrong shape or a feature in the wrong place
    /// is not. 0.10 leaves room for the live model's perspective across a wide box.
    public static let shapeSlack = 0.10

    /// `data`: anchor points in metres (the item's route start, middle and end, and the nearest real features); `screen`: the
    /// same points through the stage's `toScreen`, in the same order (nil where it could not project). Returns the largest
    /// residual of the least-squares affine fit as a share of the screen box (nil with fewer than four projected points).
    public static func shape(data: [(x: Double, y: Double)], screen: [(x: Double, y: Double)?]) -> Double? {
        var a: [(Double, Double)] = [], b: [(Double, Double)] = []
        for (d, s) in zip(data, screen) {
            guard let s, s.x.isFinite, s.y.isFinite, d.x.isFinite, d.y.isFinite else { continue }
            a.append((d.x, d.y)); b.append((s.x, s.y))
        }
        guard a.count >= 4 else { return nil }
        // centre both sets (numerically kinder), then solve [x y] M = [u v] by the normal equations
        let n = Double(a.count)
        let ax = a.map { $0.0 }.reduce(0, +) / n, ay = a.map { $0.1 }.reduce(0, +) / n
        let bx = b.map { $0.0 }.reduce(0, +) / n, by = b.map { $0.1 }.reduce(0, +) / n
        var sxx = 0.0, sxy = 0.0, syy = 0.0, sxu = 0.0, syu = 0.0, sxv = 0.0, syv = 0.0
        for (p, q) in zip(a, b) {
            let x = p.0 - ax, y = p.1 - ay, u = q.0 - bx, v = q.1 - by
            sxx += x * x; sxy += x * y; syy += y * y; sxu += x * u; syu += y * u; sxv += x * v; syv += y * v
        }
        let det = sxx * syy - sxy * sxy
        guard abs(det) > 1e-9 else { return nil }
        let m11 = (syy * sxu - sxy * syu) / det, m21 = (sxx * syu - sxy * sxu) / det
        let m12 = (syy * sxv - sxy * syv) / det, m22 = (sxx * syv - sxy * sxv) / det
        var worst = 0.0
        var x0 = Double.infinity, x1 = -Double.infinity, y0 = Double.infinity, y1 = -Double.infinity
        for (p, q) in zip(a, b) {
            let x = p.0 - ax, y = p.1 - ay
            let u = bx + x * m11 + y * m21, v = by + x * m12 + y * m22
            worst = max(worst, ((u - q.0) * (u - q.0) + (v - q.1) * (v - q.1)).squareRoot())
            x0 = min(x0, q.0); x1 = max(x1, q.0); y0 = min(y0, q.1); y1 = max(y1, q.1)
        }
        let side = max(x1 - x0, y1 - y0)
        return side > 1 ? worst / side : nil
    }

    /// The anchors of a line in metres: its start, the point halfway along its points, and its end.
    public static func anchors(_ line: [(x: Double, y: Double)]) -> [(x: Double, y: Double)] {
        guard let f = line.first, let l = line.last else { return [] }
        return line.count >= 3 ? [f, line[line.count / 2], l] : [f, l]
    }
}
