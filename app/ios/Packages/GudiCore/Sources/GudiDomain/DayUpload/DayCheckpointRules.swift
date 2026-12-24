import Foundation

/// The checkpoints of a recording that is still going on (server/CONTRACT.md, "Checkpoints";
/// docs/handoff/2026-12-24-dayrec-checkpoints/APP-RULES.md), Android's `DayCheckpoint`.
public enum DayCheckpointRules {
    /// OFF until the server takes `running`: no app sends one before the migration and the function of 24.12.2026 are live.
    /// The manager turns it on after that step. DayCheckpointTests fails if it is on while a rule or a shared case is not
    /// green, or while the contract still says that no app sends checkpoints.
    public static let live = false

    /// Never more often (the contract). Also the wait before the first one, so a short recording makes no identity.
    public static let everyMs: Int64 = 15 * 60_000

    /// Whether a quarter of an hour passed since the recording began and since the last try. A time in the future is a
    /// clock that was set back: it holds nothing up.
    public static func due(start: Int64, lastTry: Int64, now: Int64) -> Bool {
        ![start, lastTry].contains { $0 <= now && now - $0 < everyMs }
    }

    /// What an answer to a checkpoint does to the next ones; the final summary has its own rules and none of this touches it.
    public enum After: Equatable, Sendable {
        /// Dropped; the next tick is the next try.
        case nextTick(reason: String)
        /// No more checkpoints of this recording.
        case stopRecording
        /// None until the next day (UTC).
        case stopToday
        /// The switch is off: asked again the next day (UTC).
        case off
        /// The id is someone else's: a new one from the next tick on.
        case newId
    }

    public static func after(_ e: ServerError) -> After {
        switch e.code {
        case "off": .off
        case "bad_shape", "invalid_input": .stopRecording
        case "rate_limited": .stopToday
        case "not_yours": .newId
        case "no_session", "not_signed_in": .nextTick(reason: "not_signed_in")
        default: .nextTick(reason: e.status == 429 ? "rate" : "server")
        }
    }
}

/// One upload pass or one checkpoint at a time, so a checkpoint in the air never lands after the delete, or after the
/// final summary, of the same recording. The recorder does not know it.
public actor DayUploadTurn {
    private var busy = false
    private var waiting: [CheckedContinuation<Void, Never>] = []

    public init() {}

    public func take() async {
        if !busy { busy = true; return }
        await withCheckedContinuation { waiting.append($0) }
    }

    public func give() {
        if waiting.isEmpty { busy = false } else { waiting.removeFirst().resume() }
    }
}
