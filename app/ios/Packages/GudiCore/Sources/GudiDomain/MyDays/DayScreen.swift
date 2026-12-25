import Foundation

/// The day screen over several recordings of one date (step B of design/handoff/2026-12-24-days-by-date, boards DD50 to DD67).
/// Port of tools/dayrec/dayscreen.py, where the rules are written; the cases are tools/fixtures/day-screen.json, as on Android
/// (`DayScreen.kt`). It only reads, at display time: nothing on disk is merged or changed, and the moments' counters are never
/// run. A date with one recording (`Page.one`) is today's page of that recording; of these rules it has only the `heads`.
public enum DayScreen {
    /// A shorter time between two recordings is not shown.
    public static let seamMs: Int64 = 60_000
    /// The width of a seam: on the chart, and on the small strip.
    public static let seamChart = 40.0, seamStrip = 14.0
    /// All the seams together take at most this part of the chart.
    static let seamShare = 0.6

    public enum Page: String, Sendable { case one, merged, closed }

    /// The recording that ended here had no closing line, and another comes later: only its tag (DD54). Time with no recording has no row.
    public struct Cut: Equatable, Sendable { public var t: Int64, at: String }

    public enum Why: String, Sendable { case noDescents = "no_descents", noLocation = "no_location" }

    /// A recording between two of the day that has nothing to show (DD67): why, and its hours (`to` nil: its end is not known).
    public struct Blank: Equatable, Sendable { public var id: String, why: Why, t: Int64, at: String, to: String? }

    /// A recording that is not analysed: its hours only (`to` nil: being recorded now, or it has no reading).
    public struct Unread: Equatable, Sendable { public var rec: DaysByDate.Rec, t: Int64, at: String, to: String? }

    /// A row of the merged timeline.
    public enum Row: Equatable, Sendable {
        /// A row of one recording, as its own page has it.
        case own(DaysByDate.Rec, DayRec.DayTimelineRules.Row)
        case cut(Cut)
        case blank(Blank)
        case unread(Unread)

        public var t: Int64 {
            switch self { case .own(_, let r): return r.t0; case .cut(let c): return c.t; case .blank(let b): return b.t; case .unread(let u): return u.t }
        }
        public var at: String {
            switch self { case .own(let r, let x): return DaysByDate.hm(x.t0, r.tz); case .cut(let c): return c.at; case .blank(let b): return b.at; case .unread(let u): return u.at }
        }
    }

    /// The rows under one head: `date` after midnight, else before 12:00 (`part` 0) or from it (1).
    public struct Group: Equatable, Sendable {
        public var part: Int, date: String?, rows: [Row]
        public var descents: Int { rows.filter { if case .own(_, .descent) = $0 { return true }; return false }.count }
    }

    public struct Numbers: Equatable, Sendable {
        public var descents: Int, dropM: Double, distM: Double, maxKmh: Double?
        /// Whose the top speed is, and when: one pin, one bubble.
        public var maxId: String?, maxAt: Int64?
        /// Every descent was in a hole (DD64).
        public var holeOnly: Bool
        /// The time the recordings cover: an overlap counts once, the time between them never does.
        public var timeMs: Int64, spent: DayRec.DayTimelineRules.Where
        /// In hours, one decimal, half up.
        public var hours: String { let n = (timeMs + 180_000) / 360_000; return "\(n / 10).\(n % 10)" }
    }

    /// A stretch of the chart: recorded time of `ids`, or (no ids) a seam with its `minutes`, nil when no length can be said (the chart does not write them).
    public struct Piece: Equatable, Sendable {
        public var from: Int64, to: Int64, ids: [String], minutes: Int?
        public var seam: Bool { ids.isEmpty }
    }

    /// From the first reading to the last; its start alone when there is none.
    public static func span(_ r: DaysByDate.Rec) -> (from: Int64, to: Int64) { let a = r.first ?? r.start; return (a, max(a, r.end ?? a)) }

    /// The recordings that are in the day, in order. One that is not analysed is never "no descents".
    public static func inDay(_ recs: [DaysByDate.Rec]) -> [DaysByDate.Rec] {
        recs.sorted { ($0.start, $0.id) < ($1.start, $1.id) }.filter { $0.state != .ok || DaysByDate.counts($0) }
    }

    /// The recordings of the date with nothing to show that lie, even in part, between two times, each with its time zone. One outside
    /// Gudauri with descents did work: it is in "Other recordings", and nothing is said of it here.
    private static func nothing(_ all: [DaysByDate.Rec], from: Int64, to: Int64) -> [(Blank, String?)] {
        all.sorted { ($0.start, $0.id) < ($1.start, $1.id) }.filter { DaysByDate.hidden($0) && ($0.first == nil || $0.descents == 0) }.compactMap { r -> (Blank, String?)? in
            let a = span(r).from, b = r.end ?? r.stopAt
            if a >= to || (b ?? a) <= from { return nil }
            return (Blank(id: r.id, why: r.first == nil ? .noLocation : .noDescents, t: a, at: DaysByDate.hm(a, r.tz), to: b.map { DaysByDate.hm($0, r.tz) }), r.tz)
        }
    }

    public static func page(_ inDay: [DaysByDate.Rec]) -> Page { inDay.isEmpty ? .closed : inDay.count == 1 ? .one : .merged }

    /// False while a recording waits for its analysis: film, story and share wait.
    public static func whole(_ inDay: [DaysByDate.Rec]) -> Bool { !inDay.contains { $0.state == .pending } }

    private static func covered(_ spans: [(from: Int64, to: Int64)]) -> Int64 {
        var total: Int64 = 0, end = Int64.min
        for s in spans.sorted(by: { $0.from < $1.from }) { total += max(0, s.to - max(s.from, end)); end = max(end, s.to) }
        return total
    }

    /// The day's numbers, of its analysed recordings; nil when there are none. `results`: the analysis result by id.
    public static func numbers(_ inDay: [DaysByDate.Rec], _ results: [String: DayRec.Analysis]) -> Numbers? {
        let ok = inDay.filter { $0.state == .ok }
        if ok.isEmpty { return nil }
        var top: DaysByDate.Rec? // the first of equals
        for r in ok { if let v = r.maxKmh, v > top?.maxKmh ?? -.infinity { top = r } }
        let segs = ok.flatMap { results[$0.id]?.segments ?? [] }, downs = segs.filter { $0.type == "descent" }
        func secs(_ s: DayRec.Segment) -> Double { Double(s.t1 - s.t0) / 1000 }
        let ms = covered(ok.map(span))
        let spent = DayRec.DayTimelineRules.where(
            totalS: Double(ms) / 1000,
            skiS: downs.filter { $0.gap != true }.reduce(0) { $0 + (($1.movingS ?? 0) > 0 ? Double($1.movingS!) : secs($1)) },
            liftS: segs.filter { $0.type == "lift" }.reduce(0) { $0 + secs($1) },
            queueS: segs.filter { $0.type == "stop" && $0.kind == "queue" }.reduce(0) { $0 + secs($1) })
        return Numbers(descents: ok.reduce(0) { $0 + $1.descents }, dropM: ok.reduce(0) { $0 + $1.dropM }, distM: ok.reduce(0) { $0 + $1.distM },
                       maxKmh: top?.maxKmh, maxId: top?.id, maxAt: top.flatMap { results[$0.id]?.stats?.maxAt?.t },
                       holeOnly: downs.allSatisfy { $0.gap == true }, timeMs: ms, spent: spent)
    }

    /// The timeline of the date's recordings, `all` of them: the ones that are not in the day can have a row too (`Blank`).
    /// `rowsOf`: the rows of one analysed recording, made for it alone, so its rules never see a neighbour.
    public static func rows(_ all: [DaysByDate.Rec], _ rowsOf: (DaysByDate.Rec) -> [DayRec.DayTimelineRules.Row]) -> [Group] {
        let inDay = Self.inDay(all)
        guard let first = inDay.first else { return [] }
        var out: [(row: Row, tz: String?)] = []
        var said: Set<String> = []
        var before: DaysByDate.Rec? // the one with the latest end so far
        for r in inDay {
            let s = span(r)
            if let p = before {
                let e = span(p).to
                if s.from - e >= seamMs {
                    if p.cutAt != nil && p.state != .running { out.append((.cut(Cut(t: e, at: DaysByDate.hm(e, p.tz))), p.tz)) }
                    for (b, tz) in nothing(all, from: e, to: s.from) where said.insert(b.id).inserted { out.append((.blank(b), tz)) }
                }
            }
            if r.state == .ok { out += rowsOf(r).map { (.own(r, $0), r.tz) } } else {
                out.append((.unread(Unread(rec: r, t: s.from, at: DaysByDate.hm(s.from, r.tz), to: r.state == .running || r.end == nil ? nil : DaysByDate.hm(s.to, r.tz))), r.tz))
            }
            if before.map({ s.to > span($0).to }) ?? true { before = r }
        }
        // stable: at one time, the earlier recording's rows, then the gap's, then the next one's
        let sorted = out.enumerated().sorted { ($0.element.row.t, $0.offset) < ($1.element.row.t, $1.offset) }.map { $0.element }
        return heads(sorted, day: DayUploadSummary.day(start: first.start, tz: first.tz), t: { $0.row.t }, tz: { $0.tz })
            .map { Group(part: $0.part, date: $0.date, rows: $0.rows.map { $0.row }) }
    }

    /// Rows under one head: see `Group`.
    public struct Head<R> { public var part: Int, date: String?, rows: [R] }

    /// The heads over `rows`, which are in time order: morning and noon of `day`, and the date once a row is of a later one, so what
    /// came after midnight stays last (DD62). For the merged day and for the page of one recording.
    public static func heads<R>(_ rows: [R], day: String, t: (R) -> Int64, tz: (R) -> String?) -> [Head<R>] {
        var out: [Head<R>] = []
        for x in rows {
            let of = DayUploadSummary.day(start: t(x), tz: tz(x)), date = of > day ? of : nil
            let part = date != nil || (Int(DaysByDate.hm(t(x), tz(x)).prefix(2)) ?? 0) >= DayRec.DayTimelineRules.middayStartHour ? 1 : 0
            if let h = out.last, h.date == date, h.part == part { out[out.count - 1].rows.append(x) } else { out.append(Head(part: part, date: date, rows: [x])) }
        }
        return out
    }

    /// Whether no line leads from row `i` on: what follows it is not of the same recording. No line joins two recordings, and the
    /// last row of one that is followed by another has a little more space under it (DD53). `rows`: of the whole day.
    public static func ends(_ rows: [Row], _ i: Int) -> Bool {
        guard case .own(let r, _) = rows[i], i + 1 < rows.count else { return false }
        if case .own(let next, _) = rows[i + 1] { return next.id != r.id }
        return true
    }

    private static func wholeMin(_ ms: Int64) -> Int { Int((ms + 30_000) / 60_000) }

    /// The chart: recorded time only, of the analysed recordings. Those that touch, overlap or are less than a minute apart are one piece.
    public static func chart(_ inDay: [DaysByDate.Rec]) -> [Piece] {
        var out: [Piece] = []
        for r in inDay where r.state == .ok {
            let s = span(r)
            if let cur = out.last {
                if s.from - cur.to < seamMs {
                    out[out.count - 1].to = max(cur.to, s.to); out[out.count - 1].ids.append(r.id)
                    continue
                }
                // the time of one that is not analysed was recorded, so no length is said
                let unread = inDay.contains { $0.state != .ok && span($0).from < s.from && span($0).to >= cur.to }
                out.append(Piece(from: cur.to, to: s.from, ids: [], minutes: unread ? nil : wholeMin(s.from - cur.to)))
            }
            out.append(Piece(from: s.from, to: s.to, ids: [r.id], minutes: nil))
        }
        return out
    }

    /// Where a time is on a chart `w` wide with seams of `seam`, and back.
    public struct Axis: Sendable {
        let pieces: [Piece], w: Double
        private let s: Double, k: Double

        public init(_ pieces: [Piece], w: Double, seam: Double) {
            self.pieces = pieces; self.w = w
            let n = pieces.filter(\.seam).count
            s = n == 0 ? 0 : min(seam, DayScreen.seamShare * w / Double(n))
            k = (w - Double(n) * s) / Double(max(1, pieces.reduce(Int64(0)) { $1.seam ? $0 : $0 + $1.to - $1.from }))
        }

        func width(_ p: Piece) -> Double { p.seam ? s : Double(p.to - p.from) * k }

        public func x(_ t: Int64) -> Double {
            var x = 0.0
            for p in pieces {
                if t <= p.to { return x + width(p) * Double(max(0, t - p.from)) / Double(max(1, p.to - p.from)) }
                x += width(p)
            }
            return w
        }

        public func time(_ at: Double) -> Int64 {
            var x = 0.0
            for p in pieces {
                let size = width(p)
                if at <= x + size { return p.from + Int64(max(0, at - x) / max(size, 1e-3) * Double(p.to - p.from)) }
                x += size
            }
            return pieces.last?.to ?? 0
        }
    }
}
