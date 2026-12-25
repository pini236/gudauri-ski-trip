import SwiftUI
import GudiDomain

#if DEBUG
/// The day of a date for the screenshots (DEBUG only, `dateday:<set>[:<ask>...]`, `qa/shots/dateday.txt`): made-up recordings, pieces of the
/// example day moved to other hours, as real journals in a folder of their own in the caches, so the shots go through the real
/// reading, page and delete. Never the days' folder. Made again for every shot (a delete's shot changes them).
enum DateDayQA {
    struct Ask { var at: String?, armed = false, hold = false, delete: Int? }

    /// A recording: its date and hour, the example's descents in it, and whether it was cut.
    struct Piece { var day: Int, h: Int, m: Int, runs: Range<Int>, cut = false }

    static let sets: [String: [Piece]] = [
        "one": [.init(day: 11, h: 9, m: 30, runs: 0..<6)],
        "two": [.init(day: 11, h: 9, m: 30, runs: 0..<6), .init(day: 11, h: 11, m: 39, runs: 6..<12)],
        "cut": [.init(day: 11, h: 9, m: 30, runs: 0..<6, cut: true), .init(day: 11, h: 11, m: 39, runs: 6..<12)],
        "midnight": [.init(day: 12, h: 16, m: 32, runs: 0..<2), .init(day: 12, h: 23, m: 40, runs: 2..<5)],
        "three": [.init(day: 14, h: 9, m: 12, runs: 0..<3), .init(day: 14, h: 11, m: 48, runs: 3..<5, cut: true), .init(day: 14, h: 14, m: 2, runs: 7..<10)],
        "six": (0..<6).map { .init(day: 13, h: 9 + $0, m: 5, runs: $0..<($0 + 1)) },
    ]

    /// The folder and the first recording of a set.
    static func make(_ set: String) async -> (dir: URL, start: Int64)? {
        guard let e = SampleDay.entry(), let r = await DayEngine.shared.final(e, dir: SampleDay.folder),
              let day = (try? Data(contentsOf: e.url)).flatMap(DayJournal.read) else { return nil }
        let runs = r.segments.filter { $0.type == "descent" }.map { ($0.t0, $0.t1) }
        let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("qa-dateday-\(set)", isDirectory: true)
        try? FileManager.default.removeItem(at: dir)
        guard let store = try? DayStore(dir: dir), let pieces = sets[set] else { return nil }
        var first: Int64?
        for p in pieces where p.runs.upperBound <= runs.count {
            // from the end of the descent before it, with its rides, to a minute after its last
            let a = p.runs.lowerBound == 0 ? day.header.start : runs[p.runs.lowerBound - 1].1 + 60_000, b = runs[p.runs.upperBound - 1].1 + 60_000
            let start = Int64(Day(2027, 1, p.day)!.epochDay) * 86_400_000 + Int64((p.h - 4) * 60 + p.m) * 60_000
            guard let w = try? store.begin(.init(tz: "Asia/Tbilisi", resort: "gudauri", device: "qa", start: start)) else { continue }
            first = first ?? start
            var last = start
            for var x in day.points where x.t >= a && x.t <= b { x.t += start - a; last = x.t; w.append(.point(x)) }
            if p.cut { try? w.sync() } else { try? w.close(last, reason: "user") }
        }
        return first.map { (dir, $0) }
    }
}

/// `dateday:two`, `dateday:two:seam`, `dateday:two:end:armed`, `dateday:two:hold`, `dateday:three:delete:end`.
struct DateDayQAScreen: View {
    let arg: String
    @Environment(\.ski) private var ski
    @State private var made: (dir: URL, start: Int64)?

    var body: some View {
        let ps = arg.split(separator: ":").map(String.init), set = ps.first ?? "two"
        NavigationStack {
            ZStack {
                ski.colors.snow.ignoresSafeArea()
                if let made {
                    DayOfDate(start: made.start, folder: made.dir,
                              qa: .init(at: ["seam", "midnight", "end"].first { ps.contains($0) }, armed: ps.contains("armed"), hold: ps.contains("hold"),
                                        delete: ps.contains("delete") ? DateDayQA.sets[set]?.count : nil), onBack: {})
                }
            }
        }
        .task { made = await DateDayQA.make(set) }
    }
}
#endif
