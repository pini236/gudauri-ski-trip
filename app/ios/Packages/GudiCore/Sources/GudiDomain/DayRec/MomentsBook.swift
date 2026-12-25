import Foundation

/// The moments of the recordings in one folder: which are counted in the history, in which order, and what a story shows
/// when a date holds several recordings. Files only, no screen, so the whole of it is tested with synthetic recordings.
/// The files are described at the app's `MomentsStore`. Every recording that ended is counted once, whether or not its story
/// was opened (`uncounted`, `count`; the app's `DayCounter` calls them), so the numbers are Android's for the same days.
public struct MomentsBook {
    public static let historyFile = "moments-history.json"
    public static let appliedFile = "moments-applied.json"

    public let dir: URL
    let runs: [String: DayRec.RunInfo]
    let config: DayRec.MomentConfig
    /// The final result of a recording, kept beside its journal.
    let result: (DayStore.Entry) -> DayRec.Analysis?

    public init(dir: URL, runs: [String: DayRec.RunInfo], config: DayRec.MomentConfig,
                result: @escaping (DayStore.Entry) -> DayRec.Analysis?) {
        self.dir = dir; self.runs = runs; self.config = config; self.result = result
    }

    public static func momentsURL(_ dir: URL, _ start: Int64) -> URL { dir.appendingPathComponent("\(start).moments.json") }

    public static func history(_ dir: URL) -> DayRec.History? {
        guard let d = try? Data(contentsOf: dir.appendingPathComponent(historyFile)) else { return nil }
        return try? JSONDecoder().decode(DayRec.History.self, from: d)
    }

    public static func applied(_ dir: URL) -> Set<Int64> {
        guard let d = try? Data(contentsOf: dir.appendingPathComponent(appliedFile)),
              let a = try? JSONDecoder().decode([Int64].self, from: d) else { return [] }
        return Set(a)
    }

    /// The recordings counted in the history: the list, and the one the history itself names.
    private func done() -> Set<Int64> {
        var d = Self.applied(dir)
        if let c = Self.history(dir)?.counted { d.insert(c) }
        return d
    }

    /// The date a recording belongs to: the day it started, in its header's time zone (the server's rule).
    public static func date(_ e: DayStore.Entry) -> String { DayUploadSummary.day(start: e.start, tz: tz(e)) }

    private static func tz(_ e: DayStore.Entry) -> String? {
        var tz: String?
        if let h = try? FileHandle(forReadingFrom: e.url) {
            if let line = h.readData(ofLength: 4096).split(separator: 0x0A).first {
                tz = (try? JSONDecoder().decode(DayJournal.Header.self, from: Data(line)))?.tz
            }
            try? h.close()
        }
        return tz
    }

    /// On the last ski day "your trip" carries its day count, the one of the list and the menu (`DaysByDate.trip`), over the
    /// recordings on the phone now. A saved summary keeps its number.
    private func withDays(_ k: DayRec.TripKey?, _ ski: ClosedRange<Day>?, recording: Bool = false) -> DayRec.TripKey? {
        guard var k, k.last, let ski else { return k }
        let all = (try? DayStore(dir: dir))?.days() ?? []
        // the one being recorded now is the newest, and is not read as finished
        let now = recording ? all.last.flatMap { Self.ended($0) ? nil : $0.start } : nil
        k.days = DaysByDate.trip(all.filter { DaysByDate.inside(Self.date($0), ski) }.map {
            DaysByDate.light($0, $0.start == now ? nil : result($0), running: $0.start == now)
        }, ski: ski).days
        return k
    }

    // MARK: counting

    /// The recordings that are not in the history yet, in the order they began (the order they ended in: one records at a
    /// time). It may hold one that did not end; `count` leaves that one for later.
    public func uncounted(upTo start: Int64 = .max) -> [DayStore.Entry] {
        let d = done()
        return ((try? DayStore(dir: dir))?.days() ?? []).filter { $0.start <= start && !d.contains($0.start) }
    }

    /// Adds a recording that ended to the history, once, as Android does when a recording ends: its moments are worked out
    /// against the days before it and kept beside the journal. One that did not end (still recording, or cut and not closed)
    /// is left alone: the moments of half a day would stay for good. False when it could not be read or written (it is tried
    /// again on the next pass, and nothing after it should be counted before it).
    @discardableResult
    public func count(_ e: DayStore.Entry, skiDays: ClosedRange<Day>?) -> Bool {
        let d = done()
        guard !d.contains(e.start), Self.ended(e) else { return true }
        guard let r = result(e) else { return false }
        var h = Self.history(dir) ?? DayRec.History()
        h.counted = nil
        var out = DayRec.moments(r, history: h, runs: runs, config, trip: withDays(DayRec.tripKey(skiDays, start: e.start, tz: Self.tz(e)), skiDays),
                                 inside: DaysByDate.anyInside(e))
        // A recording older than one already counted comes in late: on a phone where only some stories were opened before the
        // days were counted by themselves. "The day before" stays the latest ski day, as it is when they are counted in order.
        if let prev = h.prev, d.contains(where: { $0 > e.start && skied($0) }) { out.history.prev = prev }
        // deleted meanwhile: it leaves nothing
        guard FileManager.default.fileExists(atPath: e.url.path) else { return true }
        var saved = out.history
        saved.counted = e.start
        guard write(Self.momentsURL(dir, e.start), out), write(dir.appendingPathComponent(Self.historyFile), saved) else { return false }
        write(dir.appendingPathComponent(Self.appliedFile), Array(d.union([e.start])).sorted())
        return true
    }

    private static func ended(_ e: DayStore.Entry) -> Bool {
        (try? Data(contentsOf: e.url)).flatMap(DayJournal.read)?.closed == true
    }

    /// Whether a counted recording is a ski day, one that "the day before" can be. One that was deleted is taken as one.
    private func skied(_ start: Int64) -> Bool {
        guard let e = (try? DayStore(dir: dir))?.days().first(where: { $0.start == start }), let r = result(e) else { return true }
        return Self.isSkiDay(r)
    }

    private static func isSkiDay(_ r: DayRec.Analysis) -> Bool { r.mode == "day" && r.segments.contains { $0.type == "descent" } }

    // MARK: showing

    /// The story of a recording as it is shown: what the engine chose, without the end of the trip when a later recording
    /// of the same date carries it (the saved moments stay as they are). A date with one recording is never changed here.
    ///
    /// The recordings that ended and are not counted yet, up to this one, are counted first, so the story is the same however
    /// it was reached. While a day is being recorded (`recording`) nothing is counted or written: a story that is not saved
    /// yet is worked out for the screen only, and so is one of a recording that did not end.
    public func story(_ e: DayStore.Entry, sample: Bool, skiDays: ClosedRange<Day>?, recording: Bool = false) -> DayRec.Moments? {
        if sample {
            // the example day is read against an empty history and never touches the real one
            guard let r = result(e) else { return nil }
            let m = DayRec.moments(r, history: nil, runs: runs, config)
            write(Self.momentsURL(dir, e.start), m)
            return m
        }
        if !recording { for x in uncounted(upTo: e.start) where !count(x, skiDays: skiDays) { break } }
        let trip = DayRec.tripKey(skiDays, start: e.start, tz: Self.tz(e))
        guard let m = moments(e, trip: { withDays(trip, skiDays, recording: recording) }) else { return nil }
        guard let day = trip?.day, Self.hasTrip(m) else { return m }
        let later = ((try? DayStore(dir: dir))?.days() ?? []).filter {
            $0.start > e.start && $0.start - e.start < 2 * 86_400_000 && Self.date($0) == day
        }.map { DayRec.TripRecording(start: $0.start, day: day, hasTrip: willHaveTrip($0)) }
        return DayRec.showsTrip(.init(start: e.start, day: day, hasTrip: true), among: later) ? m : DayRec.withoutTrip(m)
    }

    /// The saved moments of a counted recording, else worked out without saving anything.
    private func moments(_ e: DayStore.Entry, trip: () -> DayRec.TripKey?) -> DayRec.Moments? {
        let counted = done().contains(e.start)
        if counted, let m = saved(e) { return m }
        guard let r = result(e) else { return nil }
        // counted, and its file is lost: the trip's totals already hold it, so they are not added again for a summary
        return DayRec.moments(r, history: Self.history(dir), runs: runs, config, trip: counted ? nil : trip(), inside: DaysByDate.anyInside(e))
    }

    private func saved(_ e: DayStore.Entry) -> DayRec.Moments? {
        (try? Data(contentsOf: Self.momentsURL(dir, e.start))).flatMap { try? JSONDecoder().decode(DayRec.Moments.self, from: $0) }
    }

    private static func hasTrip(_ m: DayRec.Moments) -> Bool { m.items.contains { $0.key == "trip" } }

    /// Whether a later recording of a date whose earlier one has the summary has it too. Its own saved moments say so; when
    /// it is not counted yet they are not there, and a finished ski day with a descent will have it (the date is already
    /// counted, so the trip is long enough). One that is still being recorded does not take it yet.
    private func willHaveTrip(_ e: DayStore.Entry) -> Bool {
        if done().contains(e.start), let m = saved(e) { return Self.hasTrip(m) }
        guard Self.ended(e), let r = result(e) else { return false }
        return Self.isSkiDay(r)
    }

    @discardableResult
    private func write<T: Encodable>(_ url: URL, _ v: T) -> Bool {
        guard let d = try? JSONEncoder().encode(v) else { return false }
        return (try? d.write(to: url, options: .atomic)) != nil
    }
}
