import Foundation

/// First-run hints (handoff 2026-11-26-redesign-hints, hint motion 2026-11-27): the guided sequences' rules, with no drawing.
/// A port of Android's `Hints` and the rules inside `HintSequence`; the next step of each sequence is kept on the phone only.
public enum HintRules {
    /// The mountain's six hints, in order (A-068); the ids are what the controls report themselves as.
    public static let mountain = ["run", "find", "rec", "menu", "mode", "me"]
    /// The menu's two (A-076): the trip row and the group row.
    public static let menu = ["trip", "group"]

    public static let mountainKey = "hints_mountain", menuKey = "hints_menu"
    /// 1,200 ms after the mountain is quiet (A-069).
    public static let quietMs = 1200
    /// 9 s per hint on the wall clock (Pini, 27.11), or longer from the system's recommended timeout.
    public static let hintMs = 9000

    /// The hold of one hint, ms: the larger of the base and the system's recommended timeout.
    public static func holdMs(recommendedMs: Int?) -> Int { max(hintMs, recommendedMs ?? 0) }

    /// The step after `step`, or nil when the sequence ends (`count` steps). A step that is not a step of the sequence (below 0, the
    /// finished marker, or past the end) has no next one: a second tap while the dim fades out must not walk back to step 0 (GUDI-IOS-6).
    public static func after(_ step: Int, count: Int) -> Int? { step >= 0 && step + 1 < count ? step + 1 : nil }

    /// A sequence starts only when the mountain is quiet: drawn, in the opening view, no sheet or dialog, not recording, and not an
    /// opening from a link or a notification (A-069).
    public static func ready(drawn: Bool, quietView: Bool, sheetOpen: Bool, recording: Bool, fromLink: Bool) -> Bool {
        drawn && quietView && !sheetOpen && !recording && !fromLink
    }

    /// The glide of the ring between two hints, ms: `clamp(300 + 0.4 * dist, 360, 560)` (A-073); `dist` in points.
    public static func glideMs(dist: Double) -> Int { Int(min(max(300 + 0.4 * dist, 360), 560).rounded()) }

    /// Kept in `UserDefaults`-like storage by the app: -1 once finished or closed, else the next step.
    public static let finished = -1
}
