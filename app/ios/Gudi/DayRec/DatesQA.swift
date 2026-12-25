import Foundation
import GudiDomain

#if DEBUG
/// Made-up recordings for the list by date's screenshots (DEBUG only, `bydate=list` and `bydate=cards`): pieces of the example day
/// moved to other dates, as real journals in a folder of their own in the caches, so the shots go through the real loader. Never
/// the days' folder. `list` is board DD2 with the four other recordings of DD13, `cards` the states of DD6, `empty` board DD16.
enum DatesQA {
    /// A recording: its date and hour, the example's descents in it (nil: only the ride up before the first), and how it ended.
    /// `out`: moved away from Gudauri; `mins`: without a reading, from its start to its closing line; `month` 12 is of 2026.
    private struct Piece { var day: Int, h: Int, m: Int, runs: Range<Int>?, cut = false, readings = true, out = false, mins = 0, month = 1 }

    private static let others: [Piece] = [
        .init(day: 12, h: 8, m: 41, runs: nil), .init(day: 10, h: 21, m: 10, runs: nil, out: true),
        .init(day: 23, h: 16, m: 2, runs: nil, readings: false, mins: 7, month: 12), .init(day: 20, h: 10, m: 15, runs: 0..<6, out: true, month: 12),
    ]

    private static let sets: [String: [Piece]] = [
        "list": [
            .init(day: 11, h: 9, m: 30, runs: 0..<6), .init(day: 11, h: 11, m: 39, runs: 6..<12), .init(day: 12, h: 10, m: 0, runs: 2..<9),
            .init(day: 13, h: 9, m: 30, runs: 0..<4), .init(day: 14, h: 9, m: 12, runs: 0..<3), .init(day: 14, h: 11, m: 48, runs: 3..<5, cut: true),
            .init(day: 14, h: 14, m: 2, runs: 7..<10),
        ] + others,
        // deleted whole by its shot (DD92), and made again by the next launch
        "gone": [.init(day: 13, h: 9, m: 30, runs: 0..<4), .init(day: 12, h: 8, m: 41, runs: nil)],
        "empty": Array(others.prefix(2)),
        "cards": [
            // no descents, and no reading: both in the entry; across midnight; six recordings; a record and a cut on one date
            .init(day: 9, h: 21, m: 10, runs: nil), .init(day: 10, h: 9, m: 5, runs: nil, readings: false), .init(day: 12, h: 23, m: 20, runs: 2..<5),
            .init(day: 13, h: 9, m: 5, runs: 0..<1), .init(day: 13, h: 10, m: 10, runs: 1..<2), .init(day: 13, h: 11, m: 20, runs: 2..<3),
            .init(day: 13, h: 13, m: 1, runs: 3..<4), .init(day: 13, h: 14, m: 5, runs: 4..<5), .init(day: 13, h: 15, m: 10, runs: 5..<6),
            .init(day: 14, h: 9, m: 12, runs: 0..<12), .init(day: 14, h: 14, m: 2, runs: 3..<4, cut: true),
        ],
    ]

    /// The sentence of "Delete everything" by date, as the commit that turns the list on writes it in the strings
    /// (design/handoff/2026-12-24-days-by-date/README.md); nil once it is on.
    @MainActor static var sure: String? {
        guard !DaysByDate.enabled, UserDefaults.standard.string(forKey: "qa.bydate") != nil else { return nil }
        switch Strings.shared.lang.rawValue {
        case "he": return "למחוק את כל ההקלטות, גם את האחרות, ואת ההיסטוריה? לחצו שוב לאישור."
        case "ru": return "Удалить все записи, включая другие, и историю? Нажмите ещё раз для подтверждения."
        case "ka": return "წაიშალოს ყველა ჩანაწერი, სხვებიც, და ისტორია? დასადასტურებლად კვლავ დააჭირეთ."
        default: return "Delete all recordings, including Other recordings, and history? Tap again to confirm."
        }
    }

    @MainActor static func folder(_ set: String) async -> URL {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let dir = base.appendingPathComponent("qa-dates-\(set)", isDirectory: true)
        let done = dir.appendingPathComponent(MomentsBook.historyFile)
        guard !FileManager.default.fileExists(atPath: done.path), let e = SampleDay.entry(),
              let r = await DayEngine.shared.final(e, dir: SampleDay.folder) else { return dir }
        await Task.detached { write(sets[set] ?? [], from: e, r.segments.filter { $0.type == "descent" }.map { ($0.t0, $0.t1) }, to: dir) }.value
        var best = 0.0
        for x in (try? DayStore(dir: dir))?.days() ?? [] { best = max(best, await DayEngine.shared.final(x, dir: dir)?.stats?.maxKmh ?? 0) }
        var h = DayRec.History()
        h.best = ["max_kmh": best]
        try? JSONEncoder().encode(h).write(to: done)
        return dir
    }

    private static func write(_ pieces: [Piece], from e: DayStore.Entry, _ runs: [(t0: Int64, t1: Int64)], to dir: URL) {
        guard let day = (try? Data(contentsOf: e.url)).flatMap(DayJournal.read), !runs.isEmpty, let store = try? DayStore(dir: dir) else { return }
        for p in pieces {
            // from the end of the descent before it, with its rides, to a minute after its last
            let of = p.runs.map { $0.clamped(to: 0..<runs.count) } ?? 0..<0
            let a = of.lowerBound == 0 ? day.header.start : runs[of.lowerBound - 1].t1 + 60_000
            let b = p.runs == nil ? runs[0].t0 - 30_000 : runs[of.upperBound - 1].t1 + 60_000
            let start = Int64(Day(p.month == 12 ? 2026 : 2027, p.month, p.day)!.epochDay) * 86_400_000 + Int64((p.h - 4) * 60 + p.m) * 60_000
            guard let w = try? store.begin(.init(tz: "Asia/Tbilisi", resort: "gudauri", device: "qa", start: start)) else { continue }
            var last = start + Int64(p.mins) * 60_000
            if p.readings { for var x in day.points where x.t >= a && x.t <= b { x.t += start - a; last = x.t; if p.out { x.lon += 0.3 }; w.append(.point(x)) } }
            if p.cut { try? w.sync() } else { try? w.close(last, reason: "user") }
        }
    }
}
#endif
