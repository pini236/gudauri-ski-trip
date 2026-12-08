import Foundation

/// The live model's camera rules (A-034, A-035, A-042 to A-045; Android's `LiveOpen`, `LiveLimits` and the side logic of
/// `redesign/LiveView.kt`), pure. Values: `tools/fixtures/live-rules.json`, read by both suites. Y is up; the site's z grows south,
/// yaw 0 looks north (along -z), yaw pi is the Kobi side.
public enum LiveCamera {
    /// The orbit camera's state: the point looked at on the ground, the distance, the yaw and the pitch (radians).
    public struct State: Sendable, Equatable {
        public var tx: Float, ty: Float, tz: Float, dist: Float, yaw: Float, pitch: Float
        public init(tx: Float, ty: Float, tz: Float, dist: Float, yaw: Float, pitch: Float) { self.tx = tx; self.ty = ty; self.tz = tz; self.dist = dist; self.yaw = yaw; self.pitch = pitch }
    }

    // The opening (A-034): the code's values, not the handoff's (6,617 m at pitch 16): closer and steeper, so the runs are
    // thick enough to touch (the review of 24.11.2026). The AUDIT row marks this as a disagreement; the code wins.
    public static let openYaw: Float = 0
    public static let openDist: Float = 0.82     // times the handoff camera's distance
    public static let openPitchDeg: Float = 30
    // The Kobi side (live handoff section 10, the target on the ground)
    public static let kobiTx: Float = -60, kobiTz: Float = -2596.1, kobiDist: Float = 5690.4, kobiPitchDeg: Float = 17
    // Limits (A-035)
    public static let minDist: Float = 600
    public static let maxDist: Float = 10_000
    public static let chosenFree: Float = 0.6
    public static let framePitch: Float = 0.5
    // The turn to the other side (A-044)
    public static let turnSeconds: Float = 1.0
    public static let turnPitchLiftDeg: Float = 3.5
    public static let kobiSignWithinDeg: Float = 60
    /// A run counts as shown from an eye when at least this share of it is seen (A-043).
    public static let seenEnough: Float = 0.5

    /// The distance kept between the bounds; a step that carries the centre further than its own distance is a jump and
    /// keeps the old centre (zoom and turn still change).
    public static func step(from: State, to: State) -> State {
        let d = min(max(to.dist, minDist), maxDist)
        let jump = hypot(to.tx - from.tx, to.tz - from.tz) > max(from.dist, d)
        if jump { var s = from; s.dist = d; s.yaw = to.yaw; s.pitch = to.pitch; return s }
        var s = to; s.dist = d; return s
    }

    /// The yaw folded into (-pi, pi].
    public static func fold(_ yaw: Float) -> Float { atan2(sin(yaw), cos(yaw)) }

    /// Whether the camera looks from the Kobi side: within 60 degrees of yaw 180 (the "Kobi side" sign shows, A-045).
    public static func onKobiSide(yaw: Float) -> Bool { abs(abs(fold(yaw)) - Float.pi) <= kobiSignWithinDeg * Float.pi / 180 }

    public enum Side: String, Sendable { case keep, front, kobi }

    /// Which side to look from when a run is chosen (A-043): at least half of it seen from here keeps the view; else the wide
    /// view that shows more (the Kobi side only when it shows strictly more).
    public static func chooseSide(seenHere: Float, seenFront: Float, seenKobi: Float) -> Side {
        if seenHere >= seenEnough { return .keep }
        return seenKobi > seenFront ? .kobi : .front
    }

    /// The yaw a turn ends at, through the east: to the Kobi side from a yaw left of north goes to -pi, else +pi; back to the front it is 0.
    public static func turnEndYaw(toKobi: Bool, currentYaw: Float) -> Float { toKobi ? (fold(currentYaw) < 0 ? -Float.pi : Float.pi) : 0 }

    /// The share of a run seen from an eye (the designer's `numbers()` in `kobi_boards.py`, point by point): a ray every 30 m
    /// from the eye (lifted at least 40 m over the ground) to 6 m over each point; the point is hidden when the ground is
    /// 2 m over the ray, except in the last 60 m. `box` is the model's (x0, x1, z0, z1); rays outside it are not tested.
    public static func seen(points: [(x: Float, z: Float)], eye: (x: Float, y: Float, z: Float), elev: (Float, Float) -> Float, box: (x0: Float, x1: Float, z0: Float, z1: Float)) -> Float {
        if points.isEmpty { return 1 }
        let ey = max(eye.y, elev(eye.x, eye.z) + 40)
        var vis = 0
        for p in points {
            let y = elev(p.x, p.z) + 6
            let dx = p.x - eye.x, dy = y - ey, dz = p.z - eye.z
            let len = (dx * dx + dy * dy + dz * dz).squareRoot()
            guard len.isFinite else { continue }
            // at most 2,000 steps: a huge finite length must not overflow Int() either (I-57)
            let n = Int(min(len / 30, 2000))
            var ok = true
            if n > 1 { for i in 1..<n {
                let f = Float(i) / Float(n), px = eye.x + dx * f, pz = eye.z + dz * f
                if px < box.x0 || px > box.x1 || pz < box.z0 || pz > box.z1 { continue }
                if elev(px, pz) > ey + dy * f + 2 && (1 - f) * len > 60 { ok = false; break }
            } }
            if ok { vis += 1 }
        }
        return Float(vis) / Float(points.count)
    }
}
