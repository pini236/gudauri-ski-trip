import Foundation
import GudiData

/// The lifts' facts (design/handoff/2026-11-21-redesign-around, Q01 to Q03), as Android's `LiveLifts`: the board's lifts,
/// the two ends of a lift on the ground (the lower first) and its rise from the height model.
public enum LiftRules {
    /// The board's lifts, in the data's order: named lifts that run.
    public static func board(_ lifts: [Lift]) -> [Lift] { lifts.filter { !$0.name.trimmingCharacters(in: .whitespaces).isEmpty && $0.status != "inactive" } }

    /// The board as shown now: with a fresh report, only the lifts it mentions (the same set as `LiftStatus.names`).
    public static func shown(_ board: [Lift], status: LiftStatus?) -> [Lift] {
        guard let status else { return board }
        let n = Set(status.names)
        return board.filter { n.contains($0.name) }
    }

    /// The runs that go down from a lift's top station: named pieces only (an unnamed map piece has no name to show, only its
    /// raw id), as Android's `LiveLifts` (`it.named && l.name in it.fromLifts`).
    public static func runsFrom(_ lift: String, pistes: [Piste]) -> [Piste] { pistes.filter { $0.named && $0.fromLifts.contains(lift) } }

    /// Bottom then top of a lift: `(x0, y0, x1, y1)`, from its line's two ends, the lower one first.
    public static func ends(_ l: Lift, elev: (Double, Double) -> Double) -> (x0: Double, y0: Double, x1: Double, y1: Double)? {
        let line = l.line
        guard line.count >= 2, let a = line.first, let b = line.last else { return nil }
        return elev(a.x, a.y) <= elev(b.x, b.y) ? (a.x, a.y, b.x, b.y) : (b.x, b.y, a.x, a.y)
    }

    /// The rise in metres from the height model, nil without a line.
    public static func rise(_ l: Lift, elev: (Double, Double) -> Double) -> Int? {
        guard let e = ends(l, elev: elev) else { return nil }
        return Int((abs(elev(e.x1, e.y1) - elev(e.x0, e.y0)) + 0.5).rounded(.down))
    }
}
