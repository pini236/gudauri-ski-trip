import Foundation
import GudiData

/// My days by date (part A1 of design/handoff/2026-12-24-days-by-date): a day is a date and holds all its recordings. Port of
/// tools/dayrec/days.py, where the rules are written; the cases are tools/fixtures/days-by-date.json, as on Android
/// (`DaysByDate.kt`). It only reads: nothing recorded or saved is written here, and the moments' counters are never run.
public enum DaysByDate {
    /// Off until the merged day screen (step B) is ready on both phones: with it off the list and the menu are as before.
    /// There is no fallback list (Pini, 24.12.2026), so this and step B reach the store together. The commit that turns it on
    /// also changes the texts of `DaysByDateFlagTests`.
    public static let enabled = false

    public enum State: String, Sendable { case ok, pending, failed, running }

    /// What the phone knows of one recording; the numbers are 0 (and nil) unless it is `ok`.
    public struct Rec: Equatable, Sendable {
        public var id: String, start: Int64
        /// Its first and last reading, nil when there is none.
        public var first: Int64?, end: Int64?
        public var tz: String?, state: State
        /// At least one reading in Gudauri (the end screen's test).
        public var inside: Bool
        public var descents: Int, dropM: Double, distM: Double, maxKmh: Double?
        /// The last reading of a recording that never got its stop.
        public var cutAt: Int64?
        /// It holds the top speed record.
        public var record: Bool
        /// The time of its closing line; asked for only where there is no reading.
        public var stopAt: Int64?

        public init(id: String, start: Int64, first: Int64?, end: Int64?, tz: String?, state: State, inside: Bool, descents: Int = 0,
                    dropM: Double = 0, distM: Double = 0, maxKmh: Double? = nil, cutAt: Int64? = nil, record: Bool = false, stopAt: Int64? = nil) {
            self.id = id; self.start = start; self.first = first; self.end = end; self.tz = tz; self.state = state; self.inside = inside
            self.descents = descents; self.dropM = dropM; self.distM = distM; self.maxKmh = maxKmh; self.cutAt = cutAt; self.record = record; self.stopAt = stopAt
        }
    }

    /// numbers: there are descents. none: all analysed, no descents. hours: something is not analysed, nothing to say yet.
    public enum Show: String, Sendable { case numbers, none, hours }

    public struct DateCard: Equatable, Sendable, Identifiable {
        public var id: String { date }
        /// yyyy-MM-dd.
        public var date: String
        /// Its recordings, by start.
        public var recs: [Rec]
        public var show: Show
        public var descents: Int, dropM: Double, distM: Double, maxKmh: Double?
        public var from: String, to: String?
        /// The date of the end when it is another one.
        public var toDate: String?
        public var record: Bool, cutAt: Int64?, cutTz: String?
    }

    public struct Trip: Equatable, Sendable {
        /// The dates counted, oldest first, and the metres down of each.
        public var dates: [String], bars: [Double]
        public var descents: Int, dropM: Double, distM: Double
        public var days: Int { dates.count }
        public init(dates: [String] = [], bars: [Double] = [], descents: Int = 0, dropM: Double = 0, distM: Double = 0) {
            self.dates = dates; self.bars = bars; self.descents = descents; self.dropM = dropM; self.distM = distM
        }
    }

    /// The hour of a moment in a recording's own time zone.
    public static func hm(_ ms: Int64, _ tz: String?) -> String {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tz.flatMap { TimeZone(identifier: $0) } ?? TimeZone(identifier: "Asia/Tbilisi") ?? TimeZone(secondsFromGMT: 4 * 3600)!
        let c = cal.dateComponents([.hour, .minute], from: Date(timeIntervalSince1970: Double(ms) / 1000))
        return String(format: "%02d:%02d", c.hour!, c.minute!)
    }

    /// The dates, oldest first, each with its recordings by start (then id).
    private static func byDate(_ recs: [Rec]) -> [(date: String, recs: [Rec])] {
        Dictionary(grouping: recs.sorted { ($0.start, $0.id) < ($1.start, $1.id) }) { DayUploadSummary.day(start: $0.start, tz: $0.tz) }
            .sorted { $0.key < $1.key }.map { ($0.key, $0.value) }
    }

    // MARK: part A2, the hide rule and "Other recordings"

    /// Behind "Other recordings": only an analysed recording that has no descent, or was not in Gudauri. Not analysed, waiting
    /// to be analysed again, failed and being made now are never hidden (architect, follow-up 11, condition 6).
    public static func hidden(_ r: Rec) -> Bool { r.state == .ok && !(r.inside && r.descents > 0) }

    public enum Where: String, Sendable { case `in`, out, none }

    /// One row of "Other recordings": the date it began, where, its hours and its whole minutes (nil: no end is known).
    public struct Other: Equatable, Sendable, Identifiable {
        public var id: String, start: Int64, date: String, place: Where, descents: Int, from: String, to: String?, toDate: String?, minutes: Int?
    }

    public static func other(_ r: Rec) -> Other {
        let a = r.first ?? r.start, b = r.end ?? r.stopAt, date = DayUploadSummary.day(start: r.start, tz: r.tz)
        let last = b.map { DayUploadSummary.day(start: $0, tz: r.tz) }
        return Other(id: r.id, start: r.start, date: date, place: r.first == nil ? .none : r.inside ? .in : .out, descents: r.descents, from: hm(a, r.tz),
                     to: b.map { hm($0, r.tz) }, toDate: last == date ? nil : last, minutes: b.map { max(1, Int(($0 - a) / 60_000)) })
    }

    /// The hidden ones, flat, the newest first.
    public static func others(_ recs: [Rec]) -> [Other] { recs.filter(hidden).sorted { ($0.start, $0.id) > ($1.start, $1.id) }.map(other) }

    /// One card per date, the newest first, of the recordings given (the list gives it the ones that are not `hidden`).
    public static func dates(_ recs: [Rec]) -> [DateCard] { byDate(recs).map { card($0.date, $0.recs) }.reversed() }

    private static func card(_ date: String, _ rs: [Rec]) -> DateCard {
        let ok = rs.filter { $0.state == .ok }
        let n = ok.reduce(0) { $0 + $1.descents }
        var last: (at: Int64, tz: String?)?
        for r in rs { if let e = r.end, last.map({ e > $0.at }) ?? true { last = (e, r.tz) } }
        let toDate = last.map { DayUploadSummary.day(start: $0.at, tz: $0.tz) }
        let record = rs.contains(where: \.record)
        // one recording: the record wins over the cut, as before; several: both
        let cut = rs.count == 1 && record ? nil : rs.first { $0.cutAt != nil && $0.state != .running }
        return DateCard(date: date, recs: rs, show: n > 0 ? .numbers : ok.count == rs.count ? .none : .hours,
                        descents: n, dropM: ok.reduce(0) { $0 + $1.dropM }, distM: ok.reduce(0) { $0 + $1.distM }, maxKmh: ok.compactMap(\.maxKmh).max(),
                        from: hm(rs[0].first ?? rs[0].start, rs[0].tz), to: last.map { hm($0.at, $0.tz) }, toDate: toDate == date ? nil : toDate,
                        record: record, cutAt: cut?.cutAt, cutTz: cut?.tz)
    }

    /// Whether a recording makes its date a day of the trip.
    public static func counts(_ r: Rec) -> Bool { r.state == .ok && r.inside && r.descents > 0 }

    /// THE trip count, for the list, the menu and the end-of-trip summary (architect, follow-up 12): the dates with a descent
    /// in Gudauri, and the sums of those recordings. `ski`: only the trip's ski days (the summary).
    public static func trip(_ recs: [Rec], ski: ClosedRange<Day>? = nil) -> Trip {
        let days = byDate(recs.filter(counts)).filter { d in ski.map { inside(d.date, $0) } ?? true }
        let mine = days.flatMap(\.recs)
        return Trip(dates: days.map(\.date), bars: days.map { $0.recs.reduce(0) { $0 + $1.dropM } }, descents: mine.reduce(0) { $0 + $1.descents },
                    dropM: mine.reduce(0) { $0 + $1.dropM }, distM: mine.reduce(0) { $0 + $1.distM })
    }

    static func inside(_ date: String, _ ski: ClosedRange<Day>) -> Bool { ski.lowerBound.iso <= date && date <= ski.upperBound.iso }

    /// A date opens by one of its recordings: the first that is in its day, so the day of the date opens and not that recording's own end.
    public static func open(_ c: DateCard, _ go: (Rec) -> Void) { go(DayScreen.inDay(c.recs).first ?? c.recs[0]) }

    /// The lines for a card's small window, without the points that fall within `part` of the drawing's size from the one before
    /// (about a pixel there): a date with six recordings has thousands of them. A gap (NaN) and both ends stay. Only for
    /// drawing: the strip and the numbers read the whole lines.
    public static func thin(_ lines: [(xy: [Float], band: [Int])], part: Float = 1 / 200) -> [(xy: [Float], band: [Int])] {
        var x0 = Float.greatestFiniteMagnitude, x1 = -x0, y0 = x0, y1 = -x0
        for (q, _) in lines {
            for i in 0..<(q.count / 2) where !(q[i * 2].isNaN || q[i * 2 + 1].isNaN) {
                x0 = min(x0, q[i * 2]); x1 = max(x1, q[i * 2]); y0 = min(y0, q[i * 2 + 1]); y1 = max(y1, q[i * 2 + 1])
            }
        }
        if x0 > x1 { return lines }
        let step = max(x1 - x0, y1 - y0) * part
        return lines.map { q, b in
            let n = q.count / 2
            func gap(_ i: Int) -> Bool { q[i * 2].isNaN || q[i * 2 + 1].isNaN }
            var keep: [Int] = []
            for i in 0..<n {
                if let l = keep.last, i < n - 1, !gap(i), !gap(l), !gap(i + 1), hypotf(q[i * 2] - q[l * 2], q[i * 2 + 1] - q[l * 2 + 1]) < step { continue }
                keep.append(i)
            }
            return (keep.flatMap { [q[$0 * 2], q[$0 * 2 + 1]] }, keep.map { b[$0] })
        }
    }

    // MARK: from the files

    /// A recording for the list, from its journal as read and its result (nil: it could not be analysed).
    public static func rec(_ e: DayStore.Entry, _ day: DayJournal.Day?, _ result: DayRec.Analysis?, running: Bool, record: Bool = false) -> Rec {
        let last = day?.points.last?.t
        // a closed journal that was read whole and holds no location at all: there is nothing to analyse, and nothing failed
        let nowhere = day.map { $0.points.isEmpty && $0.closed && !$0.cut && $0.dropped == 0 } ?? false
        return make(e.start, day?.header.tz, result, missing: nowhere ? .ok : .failed, running: running,
                    inside: day?.points.contains { DayRec.IdleWatch.inside(Geo.x($0.lon), Geo.y($0.lat)) } ?? false,
                    first: day?.points.first?.t, end: last, cutAt: day?.closed == false ? last : nil, record: record,
                    stopAt: nowhere ? day?.events.last?.t : nil)
    }

    private static func make(_ start: Int64, _ tz: String?, _ result: DayRec.Analysis?, missing: State, running: Bool, inside: Bool,
                             first: Int64? = nil, end: Int64? = nil, cutAt: Int64? = nil, record: Bool = false, stopAt: Int64? = nil) -> Rec {
        // a recording with no reading at all has no numbers (`stats` nil): nothing was worked out
        let st = running ? nil : result?.stats
        return Rec(id: String(start), start: start, first: first, end: end, tz: tz, state: running ? .running : st == nil ? missing : .ok, inside: inside,
                   descents: st?.descents ?? 0, dropM: st?.dropM ?? 0, distM: st?.skiDistM ?? 0, maxKmh: st?.maxKmh, cutAt: cutAt, record: record, stopAt: stopAt)
    }

    /// For a count only: the result as it is given, and the journal only until its first reading in Gudauri (nothing of it is
    /// read when there is no descent to count).
    public static func light(_ e: DayStore.Entry, _ result: DayRec.Analysis?, running: Bool) -> Rec {
        guard !running, (result?.stats?.descents ?? 0) > 0, let data = try? Data(contentsOf: e.url, options: .mappedIfSafe) else {
            return make(e.start, nil, result, missing: .pending, running: running, inside: false)
        }
        let (tz, inside) = place(data)
        return make(e.start, tz, result, missing: .pending, running: running, inside: inside)
    }

    /// A journal's time zone, and whether it has a reading in Gudauri: read only until the first one.
    private static func place(_ data: Data) -> (tz: String?, inside: Bool) {
        var tz: String?, inside = false, at = data.startIndex, top = true
        let d = JSONDecoder()
        while at < data.endIndex, !inside {
            let nl = data[at...].firstIndex(of: 0x0A) ?? data.endIndex
            let line = Data(data[at..<nl])
            if top { tz = (try? d.decode(DayJournal.Header.self, from: line))?.tz; top = false }
            // an event line has no position, so it is not a point
            else if let p = try? d.decode(DayJournal.Point.self, from: line) { inside = DayRec.IdleWatch.inside(Geo.x(p.lon), Geo.y(p.lat)) }
            at = nl < data.endIndex ? data.index(after: nl) : data.endIndex
        }
        return (tz, inside)
    }

    /// Whether a recording has a reading in Gudauri, from its journal; one that cannot be read is taken as if it has.
    static func anyInside(_ e: DayStore.Entry) -> Bool { (try? Data(contentsOf: e.url, options: .mappedIfSafe)).map { place($0).inside } ?? true }

    /// How long a recording was, on its end screen (DD25, DD29): "12:04", and from an hour hours and minutes, "3:28".
    public static func length(ms: Int64) -> String {
        let m = max(0, ms) / 60_000
        return m < 60 ? DayRec.LiveNumbers.elapsed(ms: ms) : String(format: "%d:%02d", Int(m / 60), Int(m % 60))
    }

    /// How many days, and the metres skied, for the menu: the trip count over the saved results (nothing is analysed or
    /// written). `running`: the recording being made now.
    public static func count(_ dir: URL, running: Int64?) -> (days: Int, distM: Double) {
        let t = trip(((try? DayStore(dir: dir))?.days() ?? []).map { e in
            let saved = (try? Data(contentsOf: dir.appendingPathComponent("\(e.start).json"))).flatMap { try? JSONDecoder().decode(DayRec.Analysis.self, from: $0) }
            return light(e, saved, running: e.start == running)
        })
        return (t.days, t.distM)
    }
}
