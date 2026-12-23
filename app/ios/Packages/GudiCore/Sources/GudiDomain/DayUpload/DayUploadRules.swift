import Foundation

public enum DayUploadRules {
    public enum Network: String, Sendable { case wifi, mobile, offline = "none" }

    /// The wait after the `attempts`-th failed try; no giving up.
    public static func backoffMs(attempts: Int) -> Int64 {
        let minutes: [Int64] = [1, 5, 30, 120, 720]
        return minutes[min(max(attempts, 1), minutes.count) - 1] * 60_000
    }
}
