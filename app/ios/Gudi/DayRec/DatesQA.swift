import Foundation
import GudiDomain

#if DEBUG
/// Made-up recordings for the list by date's screenshots (DEBUG only, `bydate=list` and `bydate=cards`): pieces of the example day
/// moved to other dates, as real journals in a folder of their own in the caches, so the shots go through the real loader. Never
/// the days' folder. `list` is board DD2, `cards` the states of DD6.
enum DatesQA {
    /// A recording: its date and hour, the example's descents in it (nil: only the ride up before the first), and how it ended.
    private struct Piece { var day: Int, h: Int, m: Int, runs: Range<Int>?, cut = false, readings = true }

    private static let sets: [String: [Piece]] = [
        "list": [
            .init(day: 11, h: 9, m: 30, runs: 0..<6), .init(day: 11, h: 11, m: 39, runs: 6..<12), .init(day: 12, h: 10, m: 0, runs: 2..<9),
            .init(day: 13, h: 9, m: 30, runs: 0..<4), .init(day: 14, h: 9, m: 12, runs: 0..<3), .init(day: 14, h: 11, m: 48, runs: 3..<5, cut: true),
            .init(day: 14, h: 14, m: 2, runs: 7..<10),
        ],
        "cards": [
            // no descents; only when it began; across midnight; six recordings; a record and a cut on one date
            .init(day: 9, h: 21, m: 10, runs: nil), .init(day: 10, h: 9, m: 5, runs: nil, readings: false), .init(day: 12, h: 23, m: 20, runs: 2..<5),
            .init(day: 13, h: 9, m: 5, runs: 0..<1), .init(day: 13, h: 10, m: 10, runs: 1..<2), .init(day: 13, h: 11, m: 20, runs: 2..<3),
            .init(day: 13, h: 13, m: 1, runs: 3..<4), .init(day: 13, h: 14, m: 5, runs: 4..<5), .init(day: 13, h: 15, m: 10, runs: 5..<6),
            .init(day: 14, h: 9, m: 12, runs: 0..<12), .init(day: 14, h: 14, m: 2, runs: 3..<4, cut: true),
        ],
    ]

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
            let start = Int64(Day(2027, 1, p.day)!.epochDay) * 86_400_000 + Int64((p.h - 4) * 60 + p.m) * 60_000
            guard let w = try? store.begin(.init(tz: "Asia/Tbilisi", resort: "gudauri", device: "qa", start: start)) else { continue }
            var last = start
            if p.readings { for var x in day.points where x.t >= a && x.t <= b { x.t += start - a; last = x.t; w.append(.point(x)) } }
            if p.cut { try? w.sync() } else { try? w.close(last, reason: "user") }
        }
    }
}
#endif
