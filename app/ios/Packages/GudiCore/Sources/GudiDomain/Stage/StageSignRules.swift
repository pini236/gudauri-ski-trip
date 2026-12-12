import Foundation

/// Where the chosen run's sign sits: its bottom corner at 86 percent of its width on the run's top point, then moved so the
/// whole plate stays at least `margin` points inside the screen (review S1: it ran off the right edge).
public enum StageSignRules {
    public static let margin = 12.0

    /// The plate's left edge for a point at `x`, a plate `w` wide, on a screen `width` wide.
    public static func left(x: Double, w: Double, width: Double) -> Double {
        let want = x - w * 0.86
        let hi = max(margin, width - margin - w)
        return min(max(want, margin), hi)
    }
}
