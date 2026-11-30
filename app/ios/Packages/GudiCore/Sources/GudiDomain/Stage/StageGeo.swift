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
}
