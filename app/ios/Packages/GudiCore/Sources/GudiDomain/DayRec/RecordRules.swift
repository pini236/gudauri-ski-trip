import Foundation

extension DayRec {
    /// Small rules of the recorder, pure, so they are tested without a phone.
    public enum RecordRules {
        /// How long after the start the system may still hand over a reading it kept from before.
        public static let oldMs: Int64 = 60_000

        /// A reading from before the recording started (or went on): the place the system remembered, not where the skier is.
        /// It is not written. Only in the first minute: after it a reading is new whatever its clock says, so a phone whose clock
        /// is wrong, or is set back in the middle, loses a minute at most and never the day.
        public static func old(_ t: Int64, started: Int64, now: Int64) -> Bool { t < started && now >= started && now - started < oldMs }

        /// The length of a cut day for `dayrec_stop` (docs/GROWTH.md): from its start to its last reading, in whole minutes.
        public static func cutMinutes(start: Int64, last: Int64?) -> Int { Int(max(0, (last ?? start) - start) / 60_000) }

        /// How often the day's numbers are worked out: every 30 seconds while someone can see them, every five minutes in the pocket.
        public static func numbersEvery(background: Bool) -> TimeInterval { background ? 300 : 30 }
    }
}
