import Foundation

/// Which live screen of the ski day shows, by the activity the live analysis reports (day-gaps handoff, section 2).
/// Port of Android `LiveStage.kt`; values in `tools/fixtures/live-stage.json`. Pure: no clock, no position.
public enum LiveStageRules {
    public enum Stage: String, Sendable { case descent, lift, standing, walking, nearLift = "near_lift", pause = "break" }

    /// A short stop after a descent stays on the descent's screen.
    public static let standKeepsDescentMs: Int64 = 20_000
    /// Standing this long is a break, even next to a lift.
    public static let breakMs: Int64 = 5 * 60_000
    /// "Next to the lift": this close to a boarding station (`segments.queue_dist_m` of dayrec-params.json).
    public static let queueDistM: Float = 80
    /// "You waited" only after at least this long standing at the boarding station.
    public static let waitedMinMs: Int64 = 60_000

    public static func stage(act: String?, since: Int64, now: Int64, before: String?, nearLift: Bool) -> Stage {
        switch act {
        case "ski": return .descent
        case "lift": return .lift
        case "walk", "up": return .walking
        case "stand":
            if before == "ski" && now - since < standKeepsDescentMs { return .descent }
            if now - since >= breakMs { return .pause }
            return nearLift ? .nearLift : .standing
        default: return .standing
        }
    }

    /// The quiet screens (a sheet over the mountain): standing, walking, near a lift, break.
    public static func hasSheet(_ s: Stage) -> Bool { s == .standing || s == .walking || s == .nearLift || s == .pause }

    /// The mode chooser is hidden while descending or on the lift.
    public static func quiet(searching: Bool, act: String?) -> Bool { !searching && (act == "ski" || act == "lift") }

    /// The nearest lift whose boarding station (lower end by `elev`) is within `maxM` of (x, y); `lifts` are (id, x/y pairs).
    public static func nearBoarding(lifts: [(id: String, pts: [Float])], elev: (Float, Float) -> Float, x: Float, y: Float, maxM: Float = queueDistM) -> String? {
        var best: String?; var bestD = maxM
        for (id, p) in lifts where p.count >= 4 {
            let n = p.count
            let lowFirst = elev(p[0], p[1]) <= elev(p[n - 2], p[n - 1])
            let bx = lowFirst ? p[0] : p[n - 2], by = lowFirst ? p[1] : p[n - 1]
            let d = Float(hypot(Double(bx - x), Double(by - y)))
            if d <= bestD { bestD = d; best = id }
        }
        return best
    }
}
