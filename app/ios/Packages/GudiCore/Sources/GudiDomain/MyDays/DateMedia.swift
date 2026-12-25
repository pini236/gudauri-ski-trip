import Foundation

/// The film, the story and the share picture of a date with several recordings (boards DD51, DD55, DD56 of
/// design/handoff/2026-12-24-days-by-date). Port of tools/dayrec/daymedia.py, where the rules are written; the cases are
/// tools/fixtures/day-media.json, as on Android (`DateFilm.kt`, `DateStory.kt`).
///
/// Pure: no file, clock, language or history, and nothing written. The saved moments are read outside and passed in, and the
/// moments' counters are never run. A date with one recording never comes here: it keeps its own film and story.
///
/// Two roundings, not to be mixed: the film's places are whole milliseconds, half up, in integers; the story's seconds and minutes
/// go to the nearest and a half to the even one, as the engine's (`DayRec.pyRound`).
public enum DateMedia {
    public struct Media: Sendable {
        /// Film, story and share are offered.
        public var ready: Bool
        public var film: Film?
        /// Nil also when an analysed recording has no saved moments (it was cut and not closed): "of the day" could be false.
        public var story: Story?
    }

    /// `saved`: by recording id, the items of its saved moments; no entry when it has none.
    public static func media(_ recs: [DaysByDate.Rec], _ results: [String: DayRec.Analysis], saved: [String: [DayRec.Moment]], _ M: DayRec.MomentConfig) -> Media {
        let rs = DayScreen.inDay(recs)
        guard let nums = DayScreen.numbers(rs, results), ready(rs, nums) else { return Media(ready: false) }
        return Media(ready: true, film: Film(DayScreen.chart(rs), results, maxAt: nums.maxAt), story: story(rs, results, saved, nums, M))
    }

    /// Every recording of the day is analysed or failed (a failed one holds nothing), and there is a line to show.
    public static func ready(_ inDay: [DaysByDate.Rec], _ numbers: DayScreen.Numbers?) -> Bool {
        guard let numbers, !numbers.holeOnly else { return false }
        return inDay.allSatisfy { $0.state == .ok || $0.state == .failed }
    }

    // MARK: the film

    /// "The day in a minute": the film's clock over the recorded time of a date. The time between two recordings takes none.
    public struct Film: Sendable, Equatable {
        static let lengthMs: Int64 = 60_000, slowMs: Int64 = 6_000
        /// The weights of `DayPaint.film`, times four.
        private static let plain: Int64 = 1, descent: Int64 = 4, top: Int64 = 12

        public let t0: Int64
        /// The film's place at each second of the date from `t0`, whole milliseconds.
        public let ms: [Int64]
        public var length: Int64 { ms[ms.count - 1] }

        /// `pieces`: the date's chart (`DayScreen.chart`). Nil when no second of it can be shown.
        public init?(_ pieces: [DayScreen.Piece], _ results: [String: DayRec.Analysis], maxAt: Int64?) {
            guard let first = pieces.first, let last = pieces.last, last.to >= first.from else { return nil }
            let t0 = first.from, n = Int((last.to - t0) / 1000) + 1
            var w = [Int64](repeating: Self.plain, count: n)
            func secs(_ a: Int64, _ b: Int64) -> Range<Int> {
                let lo = Int(max(0, a - t0) / 1000), hi = min(n, Int(max(0, b - t0) / 1000))
                return lo..<max(lo, hi)
            }
            for r in pieces.flatMap(\.ids).compactMap({ results[$0] }) {
                let dark = r.gaps.map { secs($0.t0, $0.t1) }
                for s in r.segments where s.type == "descent" && s.gap != true {
                    for k in secs(s.t0, s.t1) where !dark.contains(where: { $0.contains(k) }) { w[k] = Self.descent }
                }
            }
            if let maxAt { for k in 0..<n where abs(t0 + Int64(k) * 1000 - maxAt) <= Self.slowMs { w[k] = Self.top } }
            for p in pieces where p.seam { for k in secs(p.from, p.to + 999) { w[k] = 0 } }
            let total = w.dropLast().reduce(0, +)
            if total == 0 { return nil }
            // the place is rounded, not the length of a second, so the last one is the whole minute
            var acc: Int64 = 0
            var ms: [Int64] = []
            ms.reserveCapacity(n)
            for x in w {
                ms.append((2 * Self.lengthMs * acc + total) / (2 * total))
                acc += x
            }
            self.t0 = t0; self.ms = ms
        }

        /// The day's time at film time `f`; never inside a seam.
        public func at(_ f: Int64) -> Int64 {
            if f <= 0 { return t0 }
            if f >= length { return t0 + Int64(ms.count - 1) * 1000 }
            var lo = 0, hi = ms.count - 1
            while hi - lo > 1 { let m = (lo + hi) / 2; if ms[m] <= f { lo = m } else { hi = m } }
            return t0 + Int64(lo) * 1000 + (f - ms[lo]) * 1000 / (ms[hi] - ms[lo])
        }

        /// The film time at the day's time `t`; all of a seam is one place.
        public func of(_ t: Int64) -> Int64 {
            if ms.count < 2 { return 0 }
            let s = min(max(t - t0, 0), Int64(ms.count - 1) * 1000), i = min(Int(s / 1000), ms.count - 2)
            return ms[i] + (ms[i + 1] - ms[i]) * (s - Int64(i) * 1000) / 1000
        }
    }

    // MARK: the story

    /// What is told of the date, as `DayRec.Moments` has it, without a history.
    public struct Story: Equatable, Sendable {
        /// By time.
        public var items: [DayRec.Moment]
        /// Indexes into items.
        public var story: [Int]
        public var share: Int?
        public var theme: String?
    }

    /// The records of one descent are told; a day's sum was one recording's, not the date's.
    private static let dayRecords: Set = ["drop_m", "descents", "ski_dist_m"]

    private static func story(_ rs: [DaysByDate.Rec], _ results: [String: DayRec.Analysis], _ saved: [String: [DayRec.Moment]],
                              _ nums: DayScreen.Numbers, _ M: DayRec.MomentConfig) -> Story? {
        typealias V = DayRec.Value
        let ok = rs.filter { $0.state == .ok }.map(\.id)
        if ok.contains(where: { saved[$0] == nil }) { return nil }
        let had = ok.flatMap { id in saved[id]!.map { (id: id, m: $0) } }
        let segs = ok.map { results[$0]?.segments ?? [] }
        let downs = segs.flatMap { $0 }.filter { $0.type == "descent" }
        let queues = segs.map { $0.filter { $0.type == "stop" && $0.kind == "queue" } }
        let queueS = queues.flatMap { $0 }.map { DayRec.pyRound(DayRec.sec($0.t0, $0.t1)) }, queueSum = queueS.reduce(0, +)
        let oneQueued = queues.filter { !$0.isEmpty }.count <= 1
        let end = rs.map { DayScreen.span($0).to }.max() ?? 0
        var out: [DayRec.Moment] = []

        func of(_ key: String) -> [DayRec.Moment] { had.map(\.m).filter { $0.key == key } }
        func add(_ m: DayRec.Moment, _ t: Int64? = nil, _ change: [String: V] = [:]) {
            let t = t ?? m.t
            out.append(DayRec.Moment(key: m.key, t: t, seed: DayRec.seed(m.key, t), p: m.p.merging(change) { $1 }))
        }
        /// By the text of `by`, in the order they come.
        func groups(_ key: String, _ by: String) -> [(of: String, all: [DayRec.Moment])] {
            var g: [(of: String, all: [DayRec.Moment])] = []
            for m in of(key) {
                let k = str(m, by) ?? ""
                if let i = g.firstIndex(where: { $0.of == k }) { g[i].all.append(m) } else { g.append((k, [m])) }
            }
            return g
        }
        func earliest(_ ms: [DayRec.Moment]) -> DayRec.Moment? { greatest(ms) { -$0.t } }

        // each is about its own moment
        for k in ["fall", "offpiste"] { of(k).forEach { add($0) } }
        for g in groups("all_color", "color") { add(g.all[0]) }

        // the best of the day, once
        if let x = had.first(where: { $0.m.key == "fastest" && $0.id == nums.maxId }) {
            if x.m.p["nth"] != nil {
                let before = segs[..<ok.firstIndex(of: x.id)!].reduce(0) { $0 + $1.filter { $0.type == "descent" }.count }
                let nth = int(x.m, "nth") + before
                add(x.m, nil, ["nth": .int(nth), "of": .int(downs.count), "when": .str(2 * nth <= downs.count ? "early" : "late")])
            } else { add(x.m) }
        }
        if let m = greatest(of("longest_descent"), { num($0, "dist_m") }) { add(m) }
        if let m = greatest(of("queue"), { num($0, "s") }) { add(m, nil, ["total_s": .int(queueSum), "count": .int(queueS.count)]) }
        if let m = greatest(of("steepest"), { num($0, "deg") }) {
            add(m, nil, ["ever": .bool(of("steepest").contains { num($0, "deg") == num(m, "deg") && flag($0, "ever") })])
        }

        // the first of the day, whichever recording it is in
        for g in groups("first_color", "color") {
            add(earliest(g.all)!, nil, ["first_ever": .bool(g.all.contains { flag($0, "first_ever") }), "n": .int(g.all.reduce(0) { $0 + int($1, "n") }),
                                        "day_n": .int(g.all.map { int($0, "day_n") }.min()!)])
        }
        let new = of("new_runs")
        if let m = earliest(new) {
            var runs: [String] = []
            for r in new.flatMap({ names($0, "runs") }) where !runs.contains(r) { runs.append(r) }
            add(m, nil, ["runs": .names(runs), "done": .int(new.map { int($0, "done") }.max()!)])
        }
        // a record of one descent: the greatest, against what was the best before the date
        for g in groups("record", "what") where !dayRecords.contains(g.of) {
            add(greatest(g.all) { num($0, "value") }!, nil, ["before": .num(g.all.map { num($0, "before") }.min()!)])
        }

        // the sums of the date
        if let m = of("drop_compare").first, let ref = M.dropRefs.first(where: { M.dropTimes[0] <= nums.dropM / $0.m && nums.dropM / $0.m <= M.dropTimes[1] }) {
            add(m, end, ["ref": .str(ref.id), "times": .num(DayRec.round(nums.dropM / ref.m, 1)), "drop_m": .num(nums.dropM)])
        }
        if let m = of("time_split").first {
            let stats = ok.compactMap { results[$0]?.stats }
            func minutes(_ s: Int) -> V { .int(DayRec.pyRound(Double(s) / 60)) }
            add(m, end, ["ski": minutes(stats.reduce(0) { $0 + $1.skiS }), "lift_min": minutes(stats.reduce(0) { $0 + $1.liftS }), "queue": minutes(queueSum)])
        }
        // the favourite run, counted over the date
        let mine = of("favorite").map { m in (m: m, ts: downs.filter { DayRec.mainRuns($0, 1).first == str(m, "run") }.map(\.t0)) }
        if let f = greatest(mine, { $0.ts.count }), let t = f.ts.min(), Double(f.ts.count) >= M.insights.favoriteShare * Double(downs.count) {
            add(f.m, t, ["n": .int(f.ts.count), "of": .int(downs.count)])
        }

        // when the queues are short is known only when all of them are in one recording
        if oneQueued, let m = of("queue_pattern").first { add(m) }
        // the last one said, if it is still true of the whole date; not an earlier one in its place
        if let m = of("tomorrow").last {
            let done = Set(downs.flatMap { $0.legs ?? [] }.flatMap(\.runs))
            var rides: [String: Int] = [:]
            for s in segs.flatMap({ $0 }) where s.type == "lift" { if let n = s.name, !n.isEmpty { rides[n, default: 0] += 1 } }
            let holds: Bool
            switch str(m, "kind") {
            case "new_run":
                let n = rides[str(m, "lift") ?? ""]
                holds = !done.contains(str(m, "run") ?? "") && n != nil && n == rides.values.max()
            case "finish_color": holds = done.isDisjoint(with: names(m, "runs"))
            default: holds = oneQueued
            }
            if holds { add(m, end) }
        }
        // the end of the trip is said once
        if let m = of("trip").last { add(m, end) }

        let c = DayRec.choose(out, M)
        // a day record that is not told still says what kind of day it was
        let quiet = of("record").filter { dayRecords.contains(str($0, "what") ?? "") }
        return Story(items: c.items, story: c.story, share: c.share, theme: DayRec.theme(c.items + quiet, descents: downs.count, M))
    }

    /// The first of the equal ones, which is the earlier recording's.
    private static func greatest<T, K: Comparable>(_ xs: [T], _ by: (T) -> K) -> T? {
        var best: (x: T, k: K)?
        for x in xs { let k = by(x); if best.map({ k > $0.k }) ?? true { best = (x, k) } }
        return best?.x
    }

    private static func num(_ m: DayRec.Moment, _ k: String) -> Double { if case .num(let v)? = m.p[k] { return v }; return 0 }
    private static func int(_ m: DayRec.Moment, _ k: String) -> Int { Int(num(m, k)) }
    private static func flag(_ m: DayRec.Moment, _ k: String) -> Bool { m.p[k] == .bool(true) }
    private static func str(_ m: DayRec.Moment, _ k: String) -> String? { if case .str(let v)? = m.p[k] { return v }; return nil }
    private static func names(_ m: DayRec.Moment, _ k: String) -> [String] {
        guard case .list(let a)? = m.p[k] else { return [] }
        return a.compactMap { if case .str(let s) = $0 { return s }; return nil }
    }
}
