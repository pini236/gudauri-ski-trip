import Foundation

/// The floating run card's gestures and run-to-run order (Android's `PullRules.axis` and `NowRules.neighbour`/`window`).
public enum CardNav {
    public enum Axis: Sendable { case none, vertical, horizontal }

    /// One axis per gesture, decided once at the first slop crossing in either axis: the larger movement wins (a tie is
    /// sideways). Once decided, a horizontal swipe never moves the card vertically and the other way round.
    public static func axis(dx: Double, dy: Double, slop: Double) -> Axis {
        if max(abs(dx), abs(dy)) <= slop { return .none }
        return abs(dy) > abs(dx) ? .vertical : .horizontal
    }

    /// The next or previous run on the shelf's order (by colour, then name), or nil at either end.
    public static func neighbour(_ order: [String], key: String, step: Int) -> String? {
        guard let i = order.firstIndex(of: key), order.indices.contains(i + step) else { return nil }
        return order[i + step]
    }

    /// The dots under the card: at most `size` (seven), the current one in the middle when it can be.
    public static func window(count: Int, at: Int, size: Int = 7) -> Range<Int> {
        if count <= size { return 0..<max(count, 0) }
        let start = min(max(at - size / 2, 0), count - size)
        return start..<(start + size)
    }
}
