import Foundation
import GudiData

/// The merged day of a date (`DayScreen` has its rules): its recordings read together to be shown, and nothing else. It is made
/// from the recordings' own parts every time one is added or deleted; nothing of it is kept or written. Android's `DateDay.kt`.
///
/// The film, the story and the share picture of the date are in `DateDayMedia.swift`; `ready` says whether they can be shown at all.
public struct DateDay: Sendable {
    /// One recording, read alone, by the same steps as its own page. `result` and what follows only when it is analysed and in the day.
    public struct Part: Sendable {
        public var entry: DayStore.Entry, rec: DaysByDate.Rec
        public var result: DayRec.Analysis?, day: DayRec.DayModel.Day?
        public var paint = DayPaint.Day(lines: [], lifts: [])
        /// The ground under each point of the track.
        public var elev: [Float] = []
        public var segs: [DayRec.Segment] { result?.segments ?? [] }

        public init(entry: DayStore.Entry, rec: DaysByDate.Rec) { self.entry = entry; self.rec = rec }
    }

    public let date: String
    /// Every recording of the date: one that is not in the day can still have a row (`DayScreen.Blank`).
    private let all: [Part]
    /// The recordings that are in the day, in order.
    public let parts: [Part]
    public let page: DayScreen.Page
    /// Nil: nothing of the date is analysed.
    public let numbers: DayScreen.Numbers?
    public let whole: Bool
    /// Film, story and share have something to show, and no recording waits for its analysis or is being made (`DateMedia`).
    public let ready: Bool
    public let pieces: [DayScreen.Piece]
    /// All the lines, none joining two recordings, and one track in time order to find a place by its time.
    public let paint: DayPaint.Day

    public var recs: [DaysByDate.Rec] { parts.map(\.rec) }
    /// The analysed ones.
    public var read: [Part] { parts.filter { $0.day != nil } }

    public init(date: String, _ all: [Part]) {
        self.date = date; self.all = all
        let recs = DayScreen.inDay(all.map(\.rec))
        let parts = recs.compactMap { r in all.first { $0.rec.id == r.id } }
        self.parts = parts
        page = DayScreen.page(recs)
        numbers = DayScreen.numbers(recs, Dictionary(uniqueKeysWithValues: parts.compactMap { p in p.result.map { (p.rec.id, $0) } }))
        whole = DayScreen.whole(recs)
        ready = DateMedia.ready(recs, numbers)
        pieces = DayScreen.chart(recs)
        paint = Self.joined(parts.filter { $0.day != nil }.map(\.paint))
    }

    /// Where two recordings overlap (the phone's clock was changed) the track is the earlier one's, so a place is never between the two.
    private static func joined(_ ps: [DayPaint.Day]) -> DayPaint.Day {
        var from: [(t: Int64, p: Int, i: Int)] = [], end = Int64.min
        for (p, d) in ps.enumerated() {
            for (i, t) in d.track.t.enumerated() where t > end { from.append((t, p, i)) }
            end = max(end, d.track.t.last ?? end)
        }
        from.sort { ($0.t, $0.p, $0.i) < ($1.t, $1.p, $1.i) }
        let track = DayPaint.Track(t: from.map(\.t), x: from.map { ps[$0.p].track.x[$0.i] }, y: from.map { ps[$0.p].track.y[$0.i] },
                                   band: from.map { ps[$0.p].track.band[$0.i] }, down: from.map { ps[$0.p].track.down[$0.i] })
        return DayPaint.Day(lines: ps.flatMap(\.lines), lifts: ps.flatMap(\.lifts), liftT: ps.flatMap(\.liftT), track: track,
                            t0: ps.map(\.t0).min() ?? 0, t1: ps.map(\.t1).max() ?? 0)
    }

    public func part(_ id: String) -> Part? { parts.first { $0.rec.id == id } }
    public func without(_ id: String) -> DateDay { DateDay(date: date, all.filter { $0.rec.id != id }) }

    /// The timeline, each recording's rows as its own page has them.
    public func rows(runs: RunsAndLifts?, places: [(kind: String, name: String?, lat: Double, lon: Double)]) -> [DayScreen.Group] {
        DayScreen.rows(all.map(\.rec)) { r in
            guard let p = part(r.id), let day = p.day else { return [] }
            return DayRec.DayTimelineRules.rows(day: day, segs: p.segs, paint: p.paint, runs: runs, places: places, topAt: r.id == numbers?.maxId ? numbers?.maxAt : nil)
        }
    }

    // MARK: from the files

    /// The recordings that began on a date, by their start: the date is of the journal's header, so the phone's time zone never moves one.
    public static func entries(_ dir: URL, date: String) -> [DayStore.Entry] {
        ((try? DayStore(dir: dir))?.days() ?? []).filter { MomentsBook.date($0) == date }
    }

    enum Wait { case no, yes, running }

    /// One recording's part. `result`: as its own page gets it (nil: the analysis failed); `wait`: not asked for yet, or being
    /// recorded now and never analysed here. `share`: the date's recordings share the points of one, so a day of six draws no
    /// more than a day of one.
    static func part(_ e: DayStore.Entry, _ journal: DayJournal.Day?, _ result: DayRec.Analysis?, _ wait: Wait, share: Int, elev: (Double, Double) -> Double) -> Part {
        let result = wait == .no ? result : nil
        var rec = DaysByDate.rec(e, journal, result, running: wait == .running)
        if wait == .yes { rec.state = .pending }
        var p = Part(entry: e, rec: rec)
        guard let journal, let result, DaysByDate.counts(rec) else { return p }
        p.result = result
        p.day = DayRec.DayModel.build(result, zone: TimeZone(identifier: "Asia/Tbilisi") ?? TimeZone(secondsFromGMT: 4 * 3600)!)
        p.paint = DayPaint.of(journal, segments: result.segments, max: DayPaint.maxPoints / max(share, 1))
        let tr = p.paint.track
        p.elev = tr.t.indices.map { Float(elev(Double(tr.x[$0]), Double(tr.y[$0]))) }
        return p
    }

    /// Reads a date, one recording after another: a journal is dropped before the next one is read, and only the thinned lines
    /// stay. `result` works a recording out if its result is missing; it is the analysis alone, so opening a date never runs the
    /// counters of the moments. When that takes longer than `slowMs`, `soon` gets the day so far, the rest waiting (DD65).
    public static func load(_ date: String, _ entries: [DayStore.Entry], running: Int64?, slowMs: Int64 = 1500,
                            result: @Sendable (DayStore.Entry) async -> DayRec.Analysis?, elev: @Sendable (Double, Double) -> Double,
                            journal: @Sendable (URL) -> DayJournal.Day? = { (try? Data(contentsOf: $0)).flatMap(DayJournal.read) },
                            soon: @Sendable (DateDay) async -> Void = { _ in }) async -> DateDay {
        let began = Date(), n = entries.count
        var done: [Part] = [], waiting: [Part]?
        for (i, e) in entries.enumerated() {
            if Task.isCancelled { break }
            let now = e.start == running, r = now ? nil : await result(e)
            done.append(part(e, journal(e.url), r, now ? .running : .no, share: n, elev: elev))
            if done.count < n, Date().timeIntervalSince(began) * 1000 >= Double(slowMs) {
                if waiting == nil { waiting = entries[(i + 1)...].map { part($0, journal($0.url), nil, $0.start == running ? .running : .yes, share: n, elev: elev) } }
                await soon(DateDay(date: date, done + waiting!.suffix(n - done.count)))
            }
        }
        return DateDay(date: date, done)
    }
}

/// Deletes one recording, and only that one: its journal, its result, its saved moments and its upload mark; the server's copy, if
/// any, is owed a deletion. The moments of the other recordings and the history's counters are not written. Only from the
/// user's own delete buttons (the day of a date and "Other recordings" call this same one). Saying it twice is harmless.
public enum RecordingDelete {
    public static func delete(_ start: Int64, dir: URL) {
        DayUploadStore(dir: dir).deleting(start)
        for u in [dir.appendingPathComponent("\(start).jsonl"), dir.appendingPathComponent("\(start).json"), MomentsBook.momentsURL(dir, start)] {
            try? FileManager.default.removeItem(at: u)
        }
    }
}

extension DayPaint {
    /// A recording as drawn, from its journal as read and the analysis' segments.
    public static func of(_ day: DayJournal.Day, segments: [DayRec.Segment], max maxP: Int = maxPoints) -> Day {
        build(day.points.map { Pt(t: $0.t, x: Float(Geo.x($0.lon)), y: Float(Geo.y($0.lat)), kmh: $0.spd.map { $0 * 3.6 }) },
              segments.map { Seg(type: $0.type, t0: $0.t0, t1: $0.t1) }, max: maxP)
    }
}

extension DayRec.DayTimelineRules {
    /// The rows of one recording, for its own page and for its part in the day of a date: the resort's lift names, the stops and
    /// the short hole of a descent, the place of a long break. `topAt`: when the day's top speed was.
    public static func rows(day: DayRec.DayModel.Day, segs: [DayRec.Segment], paint: DayPaint.Day, runs: RunsAndLifts?,
                            places: [(kind: String, name: String?, lat: Double, lon: Double)], topAt: Int64?) -> [Row] {
        let lifts = segs.filter { $0.type == "lift" }.map { o in
            let l = runs?.lifts.first { $0.id == o.lift }
            return LiftIn(t0: o.t0, name: l?.name ?? (o.name?.isEmpty == false ? o.name! : nil) ?? o.lift ?? "", kind: l?.kind,
                          minutes: Int((o.t1 - o.t0) / 60_000), riseM: o.riseM)
        }
        return rows(items: day.chapters.flatMap(\.items), lifts: lifts,
                    stopsOf: { d in segs.first { $0.type == "descent" && $0.t0 == d.t0 }?.stops?.count ?? 0 },
                    topAt: topAt,
                    gapOf: { d in minuteGap(lines: paint.lines.map(\.t), t0: d.t0, t1: d.t1) },
                    kindOf: { t0, after in
            let st = segs.first { $0.type == "stop" && $0.t0 == t0 }
            return breakKind(lat: st?.lat, lon: st?.lon, places: places, afterLift: after)
        })
    }
}
