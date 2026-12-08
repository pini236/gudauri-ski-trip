import Foundation

/// The forehead mode's tilt reading (spec section 3, rule 11). `n` is the vertical component of the screen's outward normal:
/// -1 the screen faces the floor, +1 the ceiling (CoreMotion: n = -gravity.z). The phone is ready when |n| < 0.25 for 0.9 s
/// (held to the forehead, screen facing the others); a result is a tilt past 0.52 (down: correct, up: skip), armed again
/// when |n| < 0.28, and at least 420 ms apart. Time is passed in, so the tests drive it.
public struct ForeheadTilt: Sendable {
    public enum Output: Equatable, Sendable { case none, ready, correct, skip }

    public private(set) var isReady = false
    private var flatSince: Double?
    private var armed = true
    private var lastResult = -1000.0

    public init() {}

    public mutating func reset() { isReady = false; flatSince = nil; armed = true; lastResult = -1000 }

    public mutating func feed(n: Double, at t: Double) -> Output {
        if !isReady {
            if abs(n) < 0.25 {
                let since = flatSince ?? t
                flatSince = since
                if t - since >= 0.9 { isReady = true; armed = true; return .ready }
            } else { flatSince = nil }
            return .none
        }
        if abs(n) < 0.28 { armed = true; return .none }
        guard armed, t - lastResult >= 0.42 else { return .none }
        if n < -0.52 { armed = false; lastResult = t; return .correct }
        if n > 0.52 { armed = false; lastResult = t; return .skip }
        return .none
    }
}
