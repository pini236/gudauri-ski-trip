import Foundation

/// P.23 (handoff 2026-11-27-redesign-my-days, section 1): a recording is kept only if it holds a real descent: a descent
/// segment with a drop of at least `minDropM` (`min_descent_drop_m` of `tools/fixtures/dayrec-params.json`), with at least
/// one reading inside the resort's box. A part of a descent counts. Port of Android `KeepRules`; values in
/// `tools/fixtures/keep-rules.json`. Pure: nothing here writes the days store.
public enum KeepRules {
    /// `min_descent_drop_m` of `dayrec-params.json`.
    public static let minDropM = 20.0
    /// A day that ended this recently is "just ended": the rule applies to it, never to days saved earlier.
    public static let freshMs: Int64 = 30 * 60_000

    public struct Seg: Equatable, Sendable {
        public var type: String, t0: Int64, t1: Int64, dropM: Double
        public init(type: String, t0: Int64, t1: Int64, dropM: Double) { self.type = type; self.t0 = t0; self.t1 = t1; self.dropM = dropM }
    }

    /// `box`: `[minX, minY, maxX, maxY]` of the resort in site metres; with no box (no data) the place is not judged.
    public static func hasRealDescent(segs: [Seg], t: [Int64], x: [Float], y: [Float], box: [Float]?, minDrop: Double = minDropM) -> Bool {
        segs.contains { s in
            s.type == "descent" && s.dropM >= minDrop &&
                (box == nil || t.indices.contains { i in t[i] >= s.t0 && t[i] <= s.t1 && atResort(box, x[i], y[i]) })
        }
    }

    /// True when a reading is near the resort; with no box nothing is trusted (Android `WhereRules.atResort`).
    public static func atResort(_ box: [Float]?, _ x: Float, _ y: Float) -> Bool {
        guard let b = box, b.count == 4 else { return false }
        return x >= b[0] && x <= b[2] && y >= b[1] && y <= b[3]
    }

    public static func fresh(endMs: Int64, nowMs: Int64) -> Bool { (0...freshMs).contains(nowMs - endMs) }
}
