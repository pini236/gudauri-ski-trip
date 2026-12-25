import Foundation

/// Your records, against yourself only (completion round part 1, P05, P06). The numbers come from the moments engine's
/// history (`history.best`), which the phone already keeps; the date, the run and the place from the saved day whose number
/// equals the record. A deleted day leaves the record without them. The example day never counts. Port of Android
/// `Records`; values in `tools/fixtures/records.json`. Pure.
public enum Records {
    /// One descent of a saved day: when it began and ended, how far, and the runs of its run legs.
    public struct Descent: Equatable, Sendable {
        public var t0: Int64, t1: Int64, distM: Double, runs: [String]
        /// In a hole of the recording: it has no measured length.
        public var gap: Bool
        public init(t0: Int64, t1: Int64, distM: Double, runs: [String], gap: Bool = false) { self.t0 = t0; self.t1 = t1; self.distM = distM; self.runs = runs; self.gap = gap }
    }

    /// A moment item of the day's moments (only the parts the records read).
    public struct Item: Equatable, Sendable {
        public var key: String, what: String?, ever: Bool, deg: Int, run: String?
        public init(key: String, what: String? = nil, ever: Bool = false, deg: Int = 0, run: String? = nil) {
            self.key = key; self.what = what; self.ever = ever; self.deg = deg; self.run = run
        }
    }

    /// A saved day: its id (the file's name), when it began, its analysis and its moments.
    public struct SavedDay: Equatable, Sendable {
        public var id: String, start: Int64, isDay: Bool
        public var stats: [String: Double]
        public var maxAt: (t: Int64, lat: Double, lon: Double)?
        public var descents: [Descent]
        public var items: [Item]
        public init(id: String, start: Int64, isDay: Bool = true, stats: [String: Double] = [:], maxAt: (t: Int64, lat: Double, lon: Double)? = nil,
                    descents: [Descent] = [], items: [Item] = []) {
            self.id = id; self.start = start; self.isDay = isDay; self.stats = stats; self.maxAt = maxAt; self.descents = descents; self.items = items
        }
        public static func == (a: SavedDay, b: SavedDay) -> Bool {
            a.id == b.id && a.start == b.start && a.isDay == b.isDay && a.stats == b.stats && a.descents == b.descents && a.items == b.items
                && a.maxAt?.t == b.maxAt?.t && a.maxAt?.lat == b.maxAt?.lat && a.maxAt?.lon == b.maxAt?.lon
        }
    }

    /// One row: `what` the history's key, `value` the record (nil: none yet), and where it comes from when the day is still there.
    public struct Row: Sendable {
        public var what: String, value: Double?, day: SavedDay?, runs: [String]
        public var at: (lat: Double, lon: Double)?, atT: Int64?, fresh: Bool
        /// By date (D9): the date's card, whose sum this is; `day` is then its first recording with a descent.
        public var date: DaysByDate.DateCard?
        public init(what: String, value: Double? = nil, day: SavedDay? = nil, runs: [String] = [], at: (lat: Double, lon: Double)? = nil, atT: Int64? = nil, fresh: Bool = false,
                    date: DaysByDate.DateCard? = nil) {
            self.what = what; self.value = value; self.day = day; self.runs = runs; self.at = at; self.atT = atT; self.fresh = fresh; self.date = date
        }
    }

    /// The numbers "in a day" by date (tools/dayrec/days.py `records`, rule 9; Pini, 24.12.2026): the biggest date in place of the
    /// biggest recording. A bigger record of the history stays as `rows` has it. The other rows are of one descent: as they are.
    /// All of them only from Gudauri (rule 10): the history's `best` is read through `here` and never written.
    public static func byDate(best: [String: Double], recs: [DaysByDate.Rec], days: [SavedDay]) -> [Row] {
        let away = Set(recs.filter(DaysByDate.hidden).map(\.id)), out = Set(recs.filter { DaysByDate.hidden($0) && !$0.inside }.map(\.id))
        let ours = days.filter { !away.contains($0.id) }
        let rows = Self.rows(best: here(best, ours: ours, outside: days.filter { out.contains($0.id) }), days: ours)
        // oldest first
        let cards = Array(DaysByDate.dates(recs.filter { !DaysByDate.hidden($0) }).reversed()).filter { $0.descents > 0 }
        return rows.map { r -> Row in
            let size: (DaysByDate.DateCard) -> Double
            switch r.what {
            case "drop_m": size = { $0.dropM }
            case "descents": size = { Double($0.descents) }
            case "ski_dist_m": size = { $0.distM }
            default: return r
            }
            // the first of equal ones
            guard let top = cards.max(by: { size($0) < size($1) }), size(top) > 0 else { return r }
            if let v = r.value, v > size(top) + 0.05 { return r }
            let newest = top.date == cards.last?.date && cards.dropLast().allSatisfy { size($0) < size(top) }
            let first = top.recs.first { $0.state == .ok && $0.descents > 0 }?.id
            return Row(what: r.what, value: size(top), day: ours.first { $0.id == first }, fresh: newest, date: top)
        }
    }

    /// What a recording could have written in the history under a key; a recording of one descent writes no "in a day".
    private static func own(_ what: String, _ d: SavedDay) -> Double? {
        switch what {
        case "longest_m": return d.descents.filter { !$0.gap }.map(\.distM).max()
        case "steep_deg": return d.items.first { $0.key == "steepest" }.map { Double($0.deg) }
        case "max_kmh": return d.stats[what]
        default: return d.isDay ? d.stats[what] : nil
        }
    }

    /// The records as they are read: the larger of the history's and the greatest of `ours`. The history's is left out when a recording
    /// of `outside` has exactly that value and none of ours has: it was set there. (The history keeps no date of a record.) One that
    /// no recording has is of a deleted day and stays.
    public static func here(_ best: [String: Double], ours: [SavedDay], outside: [SavedDay]) -> [String: Double] {
        var out: [String: Double] = [:]
        for what in order {
            let mine = ours.compactMap { own(what, $0) }.filter { $0 > 0 }
            var old = best[what]
            if let v = old, !mine.contains(v), outside.contains(where: { own(what, $0) == v }) { old = nil }
            out[what] = (mine + [old].compactMap { $0 }).max()
        }
        return out
    }

    /// The order of the six rows (the handoff's table).
    public static let order = ["max_kmh", "longest_m", "drop_m", "descents", "ski_dist_m", "steep_deg"]

    private static func near(_ a: Double, _ b: Double) -> Bool { abs(a - b) < 0.05 * max(1.0, abs(b) / 1000.0) }

    /// The rows for `best` (`history.best`) over the saved `days` (no example day among them), oldest first. "New" is on a
    /// record set on the last day recorded: that day has a record moment for it, or it is the only day.
    public static func rows(best: [String: Double], days: [SavedDay]) -> [Row] {
        // a recording without descents is not a day here (the designer, 24.11.2026)
        let real = days.indices.filter { days[$0].isDay && !days[$0].descents.isEmpty }
        // the first of the latest starts (Kotlin `maxByOrNull`)
        var last: Int? = nil
        for i in real where last == nil || days[i].start > days[last!].start { last = i }

        func fresh(_ what: String, _ d: Int?) -> Bool {
            guard let d, d == last else { return false }
            if real.count == 1 { return true }
            return days[d].items.contains { ($0.key == "record" && $0.what == what) || (what == "steep_deg" && $0.key == "steepest" && $0.ever) }
        }
        // a whole day before one recorded at the same time, so a record is found on the day; stable
        let sorted = days.indices.sorted { a, b in
            if days[a].start != days[b].start { return days[a].start < days[b].start }
            let ka = days[a].isDay ? 0 : 1, kb = days[b].isDay ? 0 : 1
            return ka != kb ? ka < kb : a < b
        }
        return order.map { what -> Row in
            guard let v = best[what], v.isFinite else { return Row(what: what) }
            switch what {
            case "max_kmh":
                let d = sorted.first { i in days[i].stats["max_kmh"].map { near($0, v) } == true }
                let maxAt = d.flatMap { days[$0].maxAt }
                let desc = d.flatMap { i in days[i].descents.first { s in maxAt.map { $0.t >= s.t0 && $0.t <= s.t1 } == true } }
                return Row(what: what, value: v, day: d.map { days[$0] }, runs: desc?.runs ?? [],
                           at: maxAt.map { (lat: $0.lat, lon: $0.lon) }, atT: maxAt?.t, fresh: fresh(what, d))
            case "longest_m":
                for i in sorted {
                    if let s = days[i].descents.first(where: { near($0.distM, v) }) {
                        return Row(what: what, value: v, day: days[i], runs: s.runs, atT: s.t0, fresh: fresh(what, i))
                    }
                }
                return Row(what: what, value: v)
            case "descents":
                let d = sorted.first { days[$0].isDay && days[$0].descents.count == Int(v) && v > 0 }
                return Row(what: what, value: v, day: d.map { days[$0] }, fresh: fresh(what, d))
            case "drop_m", "ski_dist_m":
                let d = sorted.first { i in days[i].isDay && !days[i].descents.isEmpty && days[i].stats[what].map { near($0, v) } == true }
                return Row(what: what, value: v, day: d.map { days[$0] }, fresh: fresh(what, d))
            default: // steep_deg: the day with a "steepest" moment at that angle, and its run
                for i in sorted {
                    if let it = days[i].items.first(where: { $0.key == "steepest" && $0.deg == Int(v) }) {
                        let run = (it.run?.isEmpty == false) ? [it.run!] : []
                        return Row(what: what, value: v, day: days[i], runs: run, fresh: fresh(what, i))
                    }
                }
                return Row(what: what, value: v)
            }
        }
    }
}
