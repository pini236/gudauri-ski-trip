import Foundation

extension DayRec {
    /// What the skier is doing now, for the live screens: the last change of the live analysis, the activity before it,
    /// and the thresholds the screens use. Pure (values in `tools/fixtures/live-feed.json`, read by the iOS tests).
    public struct Feed: Equatable, Sendable {
        /// stand, walk, ski, lift, up or drive; nil before the first reading.
        public var act: String?
        /// When `act` began (the reading's clock, ms).
        public var since: Int64
        /// The activity just before (a short stop after a descent stays on the descent screen).
        public var before: String?
        public var lift: String?
        public var runs: [String]?

        public static let none = Feed(act: nil, since: 0, before: nil, lift: nil, runs: nil)

        /// The feed from the live analysis' changes: the same act in a different lift or run keeps `since` and `before`.
        public static func from(_ live: Live) -> Feed {
            var f = Feed.none
            for e in live.events {
                if e.act != f.act {
                    f = Feed(act: e.act, since: e.t, before: f.act, lift: e.lift, runs: e.runs)
                } else {
                    f.lift = e.lift; f.runs = e.runs
                }
            }
            return f
        }

        /// The live screen now.
        public func stage(now: Int64, nearLift: Bool) -> LiveStageRules.Stage {
            LiveStageRules.stage(act: act, since: since, now: now, before: before, nearLift: nearLift)
        }

        /// A break is standing for five minutes (the break card); its length in whole minutes.
        public func breakMinutes(now: Int64) -> Int? {
            guard act == "stand", now - since >= LiveStageRules.breakMs else { return nil }
            return Int((now - since) / 60_000)
        }

        /// The idle watch's notice: minutes still left before the day stops by itself (the 55-minute warning inside the
        /// resort, the 60-minute stop), rounded up; nil while it is not near.
        public static func stopWarnMinutes(leftMs: Int64) -> Int { Int((leftMs + 59_999) / 60_000) }
    }
}
