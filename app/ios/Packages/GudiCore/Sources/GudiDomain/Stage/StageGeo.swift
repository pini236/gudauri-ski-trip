import Foundation
import GudiData

/// Where a picture (in its own points) sits on the screen: screen = point * k + (x, y). Android's `PicturePlace`.
public struct PicturePlace: Sendable, Equatable {
    public let k: Double, x: Double, y: Double
    public init(k: Double, x: Double, y: Double) { self.k = k; self.x = x; self.y = y }
    public func on(_ px: Double, _ py: Double) -> (x: Double, y: Double) { (px * k + x, py * k + y) }
    public func back(_ sx: Double, _ sy: Double) -> (x: Double, y: Double) { ((sx - x) / k, (sy - y) / k) }
}

/// The geometry of the painted mountain on a screen (Android's `PeakGeo`, `redesign/PeakGeo.kt`; values in
/// `tools/fixtures/stage-geo.json`, read by both suites): the handoff's fit, the free view (pinch and drag), the widths.
public enum StageGeo {
    public static let zoomMax = 2.6
    /// The handoff's fit: k = max(width / 390, height / 844), centred (A-010).
    public static func fit(w: Double, h: Double, pictureW: Double, pictureH: Double) -> Double { max(w / pictureW, h / pictureH) }

    /// The free view at zoom `z` (1 = the fit) around the picture's point `c`; the centre is held so the picture always
    /// covers the screen.
    public static func free(w: Double, h: Double, pictureW: Double, pictureH: Double, z: Double, cx: Double, cy: Double) -> PicturePlace {
        let k = fit(w: w, h: h, pictureW: pictureW, pictureH: pictureH) * z
        let hx = w / (2 * k), hy = h / (2 * k)
        let x = min(max(cx, min(hx, pictureW / 2)), max(pictureW - hx, pictureW / 2))
        let y = min(max(cy, min(hy, pictureH / 2)), max(pictureH - hy, pictureH / 2))
        return PicturePlace(k: k, x: w / 2 - x * k, y: h / 2 - y * k)
    }

    /// `b` raised by `raise` points with the picture still covering the screen's bottom (A-176, Android `PeakGeo.raised`): scaled up
    /// about the top centre by s = max(1, (h + raise) / bottom), `bottom` being where the picture's bottom edge is in `b`
    /// (about 1.14 for 120 points), then moved up by `raise`.
    public static func raised(_ b: PicturePlace, pictureH: Double, w: Double, h: Double, raise: Double) -> PicturePlace {
        guard raise > 0 else { return b }
        let bottom = b.y + pictureH * b.k
        let s = max(1, (h + raise) / max(bottom, 1))
        return PicturePlace(k: b.k * s, x: b.x * s + w / 2 * (1 - s), y: b.y * s - raise)
    }

    /// I-W4 (C-1 on the picture): the zoom and centre that put the picture box (`x0...x1`, `y0...y1`, picture points, padded 1.25)
    /// in the middle of the band `top...bottom` (screen points) *after* the sheet's raise (`raised`), not before it. The raise
    /// scales the picture about the top centre and lifts it, so framing for the un-raised picture left every item high and too big.
    /// Solved by a few fixed-point steps (the raise's scale depends on where the picture's bottom edge lands); the centre is then the
    /// clamped one, so the picture still covers the screen (an item on the picture's edge stays off centre). `zoomFloor` ≥ 1.
    public static func frameRaised(x0: Double, y0: Double, x1: Double, y1: Double, w: Double, h: Double, pictureW: Double, pictureH: Double,
                                   top: Double, bottom: Double, raise: Double, zoomFloor: Double = 1) -> (z: Double, cx: Double, cy: Double)? {
        let avail = h - top - bottom
        guard w > 0, h > 0, avail > 40 else { return nil }
        let f = fit(w: w, h: h, pictureW: pictureW, pictureH: pictureH)
        let bw = max(x1 - x0, 1) * 1.25, bh = max(y1 - y0, 1) * 1.25
        let want = min(w / bw, avail / bh)            // the final screen points per picture point
        let bx = (x0 + x1) / 2, by = (y0 + y1) / 2
        let ty = top + avail / 2
        // the centre for a zoom: raised screen y = s * (k * (by - cy) + h / 2) - raise, screen x = s * k * (bx - cx) + w / 2
        func centreFor(_ z: Double) -> (x: Double, y: Double) {
            var cy = by
            for _ in 0..<8 {
                let p = free(w: w, h: h, pictureW: pictureW, pictureH: pictureH, z: z, cx: bx, cy: cy)
                let s = raised(p, pictureH: pictureH, w: w, h: h, raise: raise).k / p.k
                cy = by - ((ty + raise) / s - h / 2) / (f * z)
            }
            return centre(w: w, h: h, free(w: w, h: h, pictureW: pictureW, pictureH: pictureH, z: z, cx: bx, cy: cy))
        }
        // the box on the screen for a zoom: centred (within 0.1 of the band) and inside it
        func good(_ z: Double, _ c: (x: Double, y: Double)) -> Bool {
            let r = raised(free(w: w, h: h, pictureW: pictureW, pictureH: pictureH, z: z, cx: c.x, cy: c.y), pictureH: pictureH, w: w, h: h, raise: raise)
            let a = r.on(x0, y0), b = r.on(x1, y1)
            return abs((a.y + b.y) / 2 - ty) <= 0.1 * avail && abs((a.x + b.x) / 2 - w / 2) <= 0.1 * w
                && min(a.x, b.x) >= 0 && max(a.x, b.x) <= w && min(a.y, b.y) >= top && max(a.y, b.y) <= h - bottom
        }
        var z = min(max(want / f, max(1, zoomFloor)), zoomMax)
        for _ in 0..<8 {
            let c = centreFor(z)
            let p = free(w: w, h: h, pictureW: pictureW, pictureH: pictureH, z: z, cx: c.x, cy: c.y)
            let s = raised(p, pictureH: pictureH, w: w, h: h, raise: raise).k / p.k
            z = min(max(want / (f * s), max(1, zoomFloor)), zoomMax)
        }
        let c = centreFor(z)
        if good(z, c) { return (z, c.x, c.y) }
        // near the picture's edge the centre is held (the picture covers the screen): a little closer lets the box reach the middle
        var zz = z
        while zz < zoomMax - 1e-9 {
            zz = min(zz + 0.02, zoomMax)
            let c2 = centreFor(zz)
            if good(zz, c2) { return (zz, c2.x, c2.y) }
        }
        return (z, c.x, c.y)
    }

    /// The picture's point at the middle of the screen in `p`.
    public static func centre(w: Double, h: Double, _ p: PicturePlace) -> (x: Double, y: Double) { p.back(w / 2, h / 2) }

    /// A pinch (A-019): lines, stations and towers grow with the picture by z^0.62, so their multiplier on the
    /// picture's points is z^-0.38; names do not grow at all.
    public static func lineScale(_ z: Double) -> Double { pow(z, -0.38) }

    /// The size of a name on the screen in points, from a size in picture points: it follows the fit, not the pinch.
    public static func labelSize(_ picturePts: Double, fit: Double) -> Double { picturePts * fit }

    /// Names never on one another: a box clashes when it overlaps one already placed (Android's `LabelRules`).
    public struct Box: Sendable, Equatable {
        public let l: Double, t: Double, r: Double, b: Double
        public init(l: Double, t: Double, r: Double, b: Double) { self.l = l; self.t = t; self.r = r; self.b = b }
        public func overlaps(_ o: Box) -> Bool { l < o.r && o.l < r && t < o.b && o.t < b }
    }
    public static func clashes(_ box: Box, _ taken: [Box]) -> Bool { taken.contains { $0.overlaps(box) } }

    /// The tap in picture points, through the one shared rule (the contract's radius in screen points, A-012).
    public static func pick(_ view: PeakContract.View, radius: Double, place: PicturePlace, sx: Double, sy: Double) -> String? {
        let p = place.back(sx, sy)
        return view.tap(x: p.x, y: p.y, radius: radius / place.k)
    }

    /// The screen distance of the run `pick` would choose there, or nil (WN tap rule, `WnRules.approxWins`).
    public static func pickDistance(_ view: PeakContract.View, radius: Double, place: PicturePlace, sx: Double, sy: Double) -> Double? {
        let p = place.back(sx, sy)
        return view.tapHit(x: p.x, y: p.y, radius: radius / place.k).map { $0.d * place.k }
    }
}
