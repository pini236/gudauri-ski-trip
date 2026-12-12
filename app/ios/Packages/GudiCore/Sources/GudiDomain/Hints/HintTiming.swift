import Foundation

/// The hint ring follows the clock: 9 s is 9 s, whatever the animation speed. Port of Android `HintTiming`;
/// values in `tools/fixtures/hint-timing.json`.
public enum HintTiming {
    public static func left(elapsedMs: Int64, totalMs: Int) -> Float {
        min(max(1 - Float(elapsedMs) / Float(totalMs), 0), 1)
    }
}
