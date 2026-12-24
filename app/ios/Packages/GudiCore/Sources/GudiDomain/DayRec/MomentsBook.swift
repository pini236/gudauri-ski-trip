import Foundation

/// The moments of the recordings in one folder: which are counted in the history, in which order, and what a story shows
/// when a date holds several recordings. Files only, no screen, so the whole of it is tested with synthetic recordings.
/// The files are described at the app's `MomentsStore`.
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

    /// The date a recording belongs to: the day it started, in its header's time zone (the server's rule).
    public static func date(_ e: DayStore.Entry) -> String {
        var tz: String?
        if let h = try? FileHandle(forReadingFrom: e.url) {
            if let line = h.readData(ofLength: 4096).split(separator: 0x0A).first {
                tz = (try? JSONDecoder().decode(DayJournal.Header.self, from: Data(line)))?.tz
            }
            try? h.close()
        }
        return DayUploadSummary.day(start: e.start, tz: tz)
    }

    /// The story of a recording as it is shown: what the engine chose, without the end of the trip when a later recording
    /// of the same date carries it (the saved moments stay as they are). A date with one recording is never changed here.
    public func story(_ e: DayStore.Entry, sample: Bool, trip: DayRec.TripKey?) -> DayRec.Moments? {
        guard !sample, var trip else { return counted(e, sample: sample, trip: trip) }
        let day = Self.date(e)
        trip.day = day
        let same = ((try? DayStore(dir: dir))?.days() ?? []).filter {
            $0.start != e.start && abs($0.start - e.start) < 2 * 86_400_000 && Self.date($0) == day
        }
        // the earlier recordings of the date count first, or this one's totals would miss them (a story is worked out when
        // it is opened, and the skier may open only the last)
        let done = Self.applied(dir)
        if !done.contains(e.start) {
            for x in same where x.start < e.start && !done.contains(x.start) { _ = counted(x, sample: false, trip: trip) }
        }
        guard let m = counted(e, sample: false, trip: trip) else { return nil }
        guard Self.hasTrip(m) else { return m }
        let later = same.filter { $0.start > e.start }.map { DayRec.TripRecording(start: $0.start, day: day, hasTrip: willHaveTrip($0)) }
        return DayRec.showsTrip(.init(start: e.start, day: day, hasTrip: true), among: later) ? m : DayRec.withoutTrip(m)
    }

    private static func hasTrip(_ m: DayRec.Moments) -> Bool { m.items.contains { $0.key == "trip" } }

    /// Whether a later recording of a date whose earlier one has the summary has it too. Its own saved moments say so; when
    /// its story was never opened they are not there yet, and a finished ski day with a descent will have it (the date is
    /// already counted, so the trip is long enough). One that is still being recorded does not take it yet.
    private func willHaveTrip(_ e: DayStore.Entry) -> Bool {
        if Self.applied(dir).contains(e.start), let d = try? Data(contentsOf: Self.momentsURL(dir, e.start)),
           let m = try? JSONDecoder().decode(DayRec.Moments.self, from: d) { return Self.hasTrip(m) }
        guard let day = (try? Data(contentsOf: e.url)).flatMap(DayJournal.read), day.closed, let r = result(e) else { return false }
        return r.mode == "day" && r.segments.contains { $0.type == "descent" }
    }

    /// What the engine chose for a recording, worked out once and kept beside the journal. The example day never touches
    /// the real history.
    private func counted(_ e: DayStore.Entry, sample: Bool, trip: DayRec.TripKey?) -> DayRec.Moments? {
        guard let r = result(e) else { return nil }
        let saved = Self.momentsURL(dir, e.start)
        let done = sample ? [] : Self.applied(dir)
        if done.contains(e.start), let d = try? Data(contentsOf: saved),
           let m = try? JSONDecoder().decode(DayRec.Moments.self, from: d), m.moments == config.version { return m }
        let out = DayRec.moments(r, history: sample ? nil : Self.history(dir), runs: runs, config, trip: sample ? nil : trip)
        write(saved, out)
        guard !sample else { return out }
        write(dir.appendingPathComponent(Self.historyFile), out.history)
        write(dir.appendingPathComponent(Self.appliedFile), Array(done.union([e.start])).sorted())
        return out
    }

    private func write<T: Encodable>(_ url: URL, _ v: T) {
        if let d = try? JSONEncoder().encode(v) { try? d.write(to: url, options: .atomic) }
    }
}
