import Foundation
import GudiData

extension DayRec {
    /// A recording that never got its stop: whether it goes on by itself when the app is opened again, and what is told about how the
    /// app ended (docs/ARCHITECTURE.md, follow-up 29; docs/GROWTH.md, `dayrec_cut` and `dayrec_resume`). Pure, so each limit is tested.
    public enum CutDay {
        /// The last reading may be this old: the time without moving that stops a day, so one left on purpose does not start hours later.
        public static let freshMs: Int64 = 60 * 60_000
        /// How many times a day goes on by itself on one date; after that the person is asked.
        public static let autoMax = 3
        static let tz = "Asia/Tbilisi"

        /// The day on the disk and the phone, when the person opens the app.
        public struct Facts: Equatable, Sendable {
            /// The day's start and its last reading, epoch ms.
            public var start: Int64, last: Int64?
            /// The last reading is inside the resort's area (`IdleWatch.inside`).
            public var inside: Bool
            /// The journal's mode: a timed descent (`run`) is asked about, it does not go on by itself.
            public var mode: String?
            /// Location is allowed (when in use, or always), and precise.
            public var allowed: Bool
            /// How many times a day already went on by itself today.
            public var autos: Int

            public init(start: Int64, last: Int64?, inside: Bool, mode: String?, allowed: Bool, autos: Int) {
                self.start = start; self.last = last; self.inside = inside; self.mode = mode; self.allowed = allowed; self.autos = autos
            }
            public init(_ day: DayJournal.Day, allowed: Bool, autos: Int) {
                let p = day.points.last
                self.init(start: day.header.start, last: p?.t, inside: p.map { IdleWatch.inside(Geo.x($0.lon), Geo.y($0.lat)) } ?? false,
                          mode: day.header.mode, allowed: allowed, autos: autos)
            }
        }

        /// Goes on with no question. Only for a launch to the front: the caller sees to that.
        public static func goesOn(_ f: Facts, now: Int64) -> Bool {
            guard let last = f.last, f.inside, f.allowed, f.mode != "run", f.autos < autoMax, today(f.start, now: now) else { return false }
            // a reading from the future is a clock that was set back: how old it is cannot be known, so the person is asked
            return last <= now + 60_000 && now - last <= freshMs
        }

        /// The day began on today's date in Gudauri. "Go on" fits only such a day, or one file would hold two dates.
        /// Not used by the sheet yet: taking its button away for an older day waits for Pini (rule 7).
        public static func today(_ start: Int64, now: Int64) -> Bool { date(start) == date(now) }

        /// The date in Gudauri, yyyy-MM-dd.
        public static func date(_ t: Int64) -> String { DayUploadSummary.day(start: t, tz: tz) }

        /// Whole minutes from the last reading (or the start) to now, at most a day.
        public static func gapMin(start: Int64, last: Int64?, now: Int64) -> Int { Int(min(1440, max(0, now - (last ?? start)) / 60_000)) }

        /// Counts the times on one date; kept as one string (`2027-01-12 2`).
        public static func autos(_ kept: String?, now: Int64) -> Int {
            let p = (kept ?? "").split(separator: " ")
            return p.count == 2 && p[0] == date(now) ? Int(p[1]) ?? 0 : 0
        }
        public static func counted(_ kept: String?, now: Int64) -> String { "\(date(now)) \(autos(kept, now: now) + 1)" }
    }

    /// What the app keeps on the phone about itself while a day records, so the next launch can tell how the last one ended.
    /// No position and no time of day; removed when the day ends.
    public struct RunMark: Codable, Equatable, Sendable {
        /// The day it belongs to.
        public var start: Int64
        /// In front, or in the background, at the last change.
        public var front: Bool
        /// The system told the app that it is closing.
        public var terminated = false
        /// The app's version and build.
        public var version: String
        /// When the phone was started, epoch ms.
        public var boot: Int64

        public init(start: Int64, front: Bool, version: String, boot: Int64) {
            self.start = start; self.front = front; self.version = version; self.boot = boot
        }

        /// The phone's start time moves a little when its clock is corrected.
        static let bootSlackMs: Int64 = 120_000

        /// `dayrec_cut`'s properties (docs/GROWTH.md). `mark`: nil, or of another day, when nothing is known.
        public static func cut(_ mark: RunMark?, start: Int64, last: Int64?, now: Int64, crashed: Bool, version: String, boot: Int64) -> CutReport {
            let m = mark?.start == start ? mark : nil
            return CutReport(gapMin: CutDay.gapMin(start: start, last: last, now: now),
                             lastState: m.map { $0.front ? "foreground" : "background" } ?? "unknown",
                             crashed: crashed, terminated: m?.terminated ?? false,
                             updated: m.map { $0.version != version } ?? false,
                             rebooted: m.map { abs($0.boot - boot) > bootSlackMs } ?? false)
        }
    }

    public struct CutReport: Equatable, Sendable {
        public var gapMin: Int, lastState: String, crashed: Bool, terminated: Bool, updated: Bool, rebooted: Bool
        public var props: [String: any Sendable] {
            ["gap_min": gapMin, "last_state": lastState, "crashed": crashed, "terminated": terminated, "updated": updated, "rebooted": rebooted]
        }
    }
}
