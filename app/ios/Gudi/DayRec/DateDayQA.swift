import SwiftUI
import GudiDomain

#if DEBUG
/// The day of a date for the screenshots (DEBUG only, `dateday:<set>[:<ask>...]`, `qa/shots/dateday.txt`): made-up recordings, pieces of the
/// example day moved to other hours, as real journals in a folder of their own in the caches, so the shots go through the real
/// reading, page and delete. Never the days' folder. Made again for every shot (a delete's shot changes them).
enum DateDayQA {
    struct Ask { var at: String?, armed = false, hold = false, delete: Int? }

    /// A recording: its date and hour, the example's descents in it (nil: only the ride up before the first), and whether it was cut.
    /// `mins`: without a reading, from its start to its closing line.
    struct Piece { var day: Int, h: Int, m: Int, runs: Range<Int>?, cut = false, mins: Int? = nil }

    static let sets: [String: [Piece]] = [
        "one": [.init(day: 11, h: 9, m: 30, runs: 0..<6)],
        "two": [.init(day: 11, h: 9, m: 30, runs: 0..<6), .init(day: 11, h: 11, m: 39, runs: 6..<12)],
        "cut": [.init(day: 11, h: 9, m: 30, runs: 0..<6, cut: true), .init(day: 11, h: 11, m: 39, runs: 6..<12)],
        "midnight": [.init(day: 12, h: 16, m: 32, runs: 0..<2), .init(day: 12, h: 23, m: 40, runs: 2..<5)],
        // between two of the day: cut, no descents, no location (DD54, DD67)
        "reasons": [.init(day: 15, h: 9, m: 30, runs: 0..<3, cut: true), .init(day: 15, h: 11, m: 20, runs: nil), .init(day: 15, h: 12, m: 10, runs: nil, mins: 12),
                    .init(day: 15, h: 13, m: 5, runs: 7..<10)],
        // one recording across midnight, on its own page
        "late": [.init(day: 12, h: 23, m: 20, runs: 2..<5)],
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
        for p in pieces where p.runs?.upperBound ?? 1 <= runs.count {
            // from the end of the descent before it, with its rides, to a minute after its last
            let from = p.runs?.lowerBound ?? 0, a = from == 0 ? day.header.start : runs[from - 1].1 + 60_000
            let b = p.runs.map { runs[$0.upperBound - 1].1 + 60_000 } ?? runs[0].0 - 30_000
            let start = Int64(Day(2027, 1, p.day)!.epochDay) * 86_400_000 + Int64((p.h - 4) * 60 + p.m) * 60_000
            guard let w = try? store.begin(.init(tz: "Asia/Tbilisi", resort: "gudauri", device: "qa", start: start)) else { continue }
            first = first ?? start
            var last = start + Int64(p.mins ?? 0) * 60_000
            if p.mins == nil { for var x in day.points where x.t >= a && x.t <= b { x.t += start - a; last = x.t; w.append(.point(x)) } }
            if p.cut { try? w.sync() } else { try? w.close(last, reason: "user") }
        }
        return first.map { (dir, $0) }
    }

    /// A set made and analysed once and kept, so a shot waits for the page alone and not for the making of its day (a shot is taken six
    /// seconds after the launch; the warm lines of the list make the sets first). A shot that deletes gets a copy.
    static func kept(_ set: String, copy: Bool = false) async -> (dir: URL, start: Int64)? {
        let keep = UserDefaults.standard, key = "qa.dateday.\(set)", home = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        var dir = home.appendingPathComponent("qa-dateday-\(set)", isDirectory: true)
        var start = (keep.object(forKey: key) as? NSNumber)?.int64Value
        if start == nil || !FileManager.default.fileExists(atPath: dir.path) {
            let t0 = Date()
            guard let made = await make(set) else { return nil }
            let t1 = Date()
            var each: [String] = []
            for e in ((try? DayStore(dir: dir))?.days() ?? []).sorted(by: { $0.start < $1.start }) {
                let t = Date(); _ = await DayEngine.shared.final(e, dir: dir); each.append(ms(t))
                // its moments, as when a recording ends: the story of the date is told from them
                _ = await DayEngine.shared.count(e, dir: dir, trip: nil)
            }
            start = made.start
            keep.set("\(set): made \(Int(t1.timeIntervalSince(t0) * 1000)) ms, analysis \(each.joined(separator: " + ")) ms", forKey: key + ".times")
            keep.set(NSNumber(value: made.start), forKey: key)
        }
        guard let start else { return nil }
        if copy {
            let to = home.appendingPathComponent("qa-dateday-copy", isDirectory: true)
            try? FileManager.default.removeItem(at: to)
            guard (try? FileManager.default.copyItem(at: dir, to: to)) != nil else { return nil }
            dir = to
        }
        return (dir, start)
    }

    private static func ms(_ since: Date) -> String { String(Int(Date().timeIntervalSince(since) * 1000)) }

    /// One set's line for the shot of the times: its making, each recording's first analysis, and then the page's whole reading (the ground too).
    @MainActor static func times(_ set: String, model: AppModel) async -> String {
        guard let k = await kept(set) else { return "\(set): failed" }
        let t = Date(), state = DayOfDateState()
        await state.load(k.start, folder: k.dir, model: model)
        return (UserDefaults.standard.string(forKey: "qa.dateday.\(set).times") ?? set) + ", page with results \(ms(t)) ms"
    }
}

/// `dateday:warm`: makes every set and says how long each took (for the shots only, never text of the app).
struct DateDayTimes: View {
    @Environment(AppModel.self) private var model
    @State private var lines: [String] = []
    var body: some View {
        VStack(alignment: .leading, spacing: 12) { ForEach(lines, id: \.self) { Text(verbatim: $0).font(.system(size: 14).monospaced()) } }
            .padding(16).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading).environment(\.layoutDirection, .leftToRight)
            .task {
                for set in DateDayQA.sets.keys.sorted() { lines.append(await DateDayQA.times(set, model: model)) }
                lines.append("all ready")
            }
    }
}

/// `dateday:two`, `dateday:two:seam`, `dateday:two:end:armed`, `dateday:two:hold`, `dateday:three:delete:end`; the date's story, its player,
/// its picture, its video and its film (`qa/shots/datemedia.txt`): `dateday:two:story`, `:player`, `:finale`, `:photo`, `:video`, `:film`, `:film2`.
struct DateDayQAScreen: View {
    let arg: String
    @Environment(\.ski) private var ski
    @State private var made: (dir: URL, start: Int64)?
    @State private var date: String?

    var body: some View {
        let ps = arg.split(separator: ":").map(String.init), set = ps.first ?? "two"
        NavigationStack {
            ZStack {
                ski.colors.snow.ignoresSafeArea()
                if set == "warm" { DateDayTimes() }
                if let made, let date, let what = ["story", "player", "finale", "photo", "video", "film", "film2"].first(where: { ps.contains($0) }) {
                    if what.hasPrefix("film") {
                        ReplayScreen(start: 0, date: date, folder: made.dir, qaAt: what == "film" ? 0.25 : 0.75)
                    } else {
                        StoryFlow(start: 0, date: date, folder: made.dir, playFrom: ["player": 0, "finale": 99][what], shareAtOnce: ["photo": false, "video": true][what],
                                  onSeeMountain: {}, onBack: {})
                    }
                } else if let made {
                    DayOfDate(start: made.start, folder: made.dir,
                              qa: .init(at: ["seam", "midnight", "end"].first { ps.contains($0) }, armed: ps.contains("armed"), hold: ps.contains("hold"),
                                        delete: ps.contains("delete") ? DateDayQA.sets[set]?.count : nil), onBack: {})
                }
            }
        }
        .task {
            guard set != "warm", let k = await DateDayQA.kept(set, copy: ps.contains("delete")) else { return }
            date = (try? DayStore(dir: k.dir))?.days().first { $0.start == k.start }.map(MomentsBook.date)
            made = k
        }
    }
}
#endif
