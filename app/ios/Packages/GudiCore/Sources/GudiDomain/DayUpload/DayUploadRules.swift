import Foundation

/// The decision for one finished ski day (server/CONTRACT.md, "Ski-day recordings upload"). The rules and cases are shared
/// with Android: tools/fixtures/dayrec-upload.json.
public enum DayUploadRules {
    public static let mobileMaxKb = 1536

    public enum Flag: String, Sendable { case on, off, unreadable }
    public enum Network: String, Sendable { case wifi, mobile, offline = "none" }
    public enum Decision: String, Sendable {
        case upload, done
        case waitWifi = "wait_wifi", waitConn = "wait_conn"
        case skipActive = "skip_active", skipOld = "skip_old", skipOff = "skip_off"
    }

    public static func decide(sent: Bool, finished: Bool, beforeVersion: Bool, flag: Flag, kb: Int, network: Network) -> Decision {
        if sent { return .done }
        if !finished { return .skipActive }
        if beforeVersion { return .skipOld }
        if flag != .on { return .skipOff }
        if network == .offline { return .waitConn }
        if network != .wifi && kb > mobileMaxKb { return .waitWifi }
        return .upload
    }

    /// The wait after the `attempts`-th failed try; no giving up (the decision never depends on it).
    public static func backoffMs(attempts: Int) -> Int64 {
        let minutes: [Int64] = [1, 5, 30, 120, 720]
        return minutes[min(max(attempts, 1), minutes.count) - 1] * 60_000
    }
}
