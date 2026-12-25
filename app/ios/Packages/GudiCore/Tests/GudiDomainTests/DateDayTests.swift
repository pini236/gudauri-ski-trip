import XCTest
import GudiData
@testable import GudiDomain

/// The day of a date from the files of a phone (step B). The rules alone are in `DayScreenTests`. Synthetic recordings only.
/// Android's `DateDayTest`.
final class DateDayTests: XCTestCase {
    private typealias TL = DayRec.DayTimelineRules
    private var dir: URL!
    private static let site: (terrain: Terrain, runs: RunsAndLifts, net: DayRec.Net, params: DayRec.Params) = {
        func d(_ p: String) -> Data { try! Data(contentsOf: Repo.root.appendingPathComponent(p)) }
        let t = try! Terrain.parse(d("site/data/terrain.json")), p = try! DayRec.Params(d("tools/fixtures/dayrec-params.json"))
        return (t, try! RunsAndLifts.decode(d("site/data/runs-and-lifts.json")), try! DayRec.Net(runsAndLifts: d("site/data/runs-and-lifts.json"), terrain: t, params: p), p)
    }()

    override func setUpWithError() throws {
        dir = FileManager.default.temporaryDirectory.appendingPathComponent("dateday-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    }
    override func tearDown() { try? FileManager.default.removeItem(at: dir) }

    // MARK: a phone

    private static func log(_ name: String) throws -> DayJournal.Day {
        try XCTUnwrap(DayJournal.read(Data(contentsOf: Repo.root.appendingPathComponent("tools/fixtures/dayrec-logs/\(name).jsonl"))))
    }

    /// The reference's log moved to a time, analysed by the app's own analyser, and its moments counted, as when a recording ends.
    @discardableResult
    private func put(_ name: String, _ day: Int, _ h: Int, _ m: Int = 0, tz: String = "Asia/Tbilisi", cut: Bool = false, analysed: Bool = true) throws -> DayStore.Entry {
        let off = TimeZone(identifier: tz)!.secondsFromGMT(for: Date(timeIntervalSince1970: Double(Day(2027, 1, day)!.epochDay) * 86_400))
        let start = Int64(Day(2027, 1, day)!.epochDay) * 86_400_000 + Int64(h * 60 + m) * 60_000 - Int64(off) * 1000
        var d = try Self.log(name)
        let by = start - d.header.start
        d.header.start = start; d.header.tz = tz
        var out = DayJournal.encode(.header(d.header))
        for var p in d.points { p.t += by; out.append(DayJournal.encode(.point(p))) }
        if !cut { out.append(DayJournal.encode(.event(.init(.stop, t: (d.points.last?.t ?? 0) + by, reason: "user")))) }
        try out.write(to: dir.appendingPathComponent("\(start).jsonl"))
        let e = try XCTUnwrap(DayStore(dir: dir).days().first { $0.start == start })
        if analysed {
            try JSONEncoder().encode(final(name, by)).write(to: dir.appendingPathComponent("\(start).json"))
            XCTAssertTrue(book().count(e, skiDays: Day(2027, 1, 11)!...Day(2027, 1, 14)!))
        }
        return e
    }
    /// Each log is analysed once; the times of the result are moved with the log's.
    nonisolated(unsafe) private static var finals: [String: Data] = [:]
    private func final(_ name: String, _ by: Int64) throws -> DayRec.Analysis {
        let d = try Self.finals[name] ?? JSONEncoder().encode(DayRec.Analyzer(net: Self.site.net, params: Self.site.params).final(Self.log(name), holes: true))
        Self.finals[name] = d
        func moved(_ x: Any, _ k: String = "") -> Any {
            if let o = x as? [String: Any] { return Dictionary(uniqueKeysWithValues: o.map { ($0.key, moved($0.value, $0.key)) }) }
            if let a = x as? [Any] { return a.map { moved($0) } }
            if ["t", "t0", "t1", "start", "end"].contains(k), let n = x as? NSNumber { return NSNumber(value: n.int64Value + by) }
            return x
        }
        return try JSONDecoder().decode(DayRec.Analysis.self, from: JSONSerialization.data(withJSONObject: moved(JSONSerialization.jsonObject(with: d))))
    }
    private static func saved(_ e: DayStore.Entry) -> DayRec.Analysis? {
        (try? Data(contentsOf: e.url.deletingPathExtension().appendingPathExtension("json"))).flatMap { try? JSONDecoder().decode(DayRec.Analysis.self, from: $0) }
    }
    private func book() -> MomentsBook { MomentsBook(dir: dir, runs: Self.site.net.runs, config: Self.site.params.moments!, result: Self.saved) }

    private func open(_ date: String, running: DayStore.Entry? = nil) async -> DateDay {
        let t = Self.site.terrain
        return await DateDay.load(date, DateDay.entries(dir, date: date), running: running?.start, result: { Self.saved($0) }, elev: { t.elev($0, $1) })
    }
    private func rows(_ d: DateDay) -> [DayScreen.Row] { d.rows(runs: Self.site.runs, places: []).flatMap(\.rows) }
    private func disk() throws -> [String: Data] {
        try Dictionary(uniqueKeysWithValues: FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil).map { ($0.lastPathComponent, try Data(contentsOf: $0)) })
    }

    // MARK: one recording: today's page

    private func text(_ r: TL.Row) -> String {
        switch r {
        case .lift(let t, let n, let k, let m, let rise, let q): return "\(t) lift \(n) \(k ?? "-") \(m) \(rise ?? -1) queue \(q)"
        case .queue(let t, let m): return "\(t) queue \(m)"
        case .walk(let t, let d): return "\(t) walk \(d)"
        case .rest(let t, let m, let k): return "\(t) break \(m) \(k)"
        case .descent(let d, let stops, let top, let gap):
            return "\(d.t0) descent \(d.t1) \(d.runs.joined(separator: ",")) \(d.distM) \(d.dropM) \(d.maxKmh ?? -1) stops \(stops) top \(top) gap \(gap ?? -1) hole \(d.gap) \(d.holeMinutes)"
        }
    }

    /// What today's page of a recording is made of: the numbers, the timeline's rows, the story's moments, the lines and the summary it shares.
    private func page(_ e: DayStore.Entry, _ rowsOf: (DayRec.DayModel.Day, [DayRec.Segment], DayPaint.Day) -> [TL.Row], _ paintOf: (DayJournal.Day, [DayRec.Segment]) -> DayPaint.Day) throws -> String {
        let r = try XCTUnwrap(Self.saved(e)), day = DayRec.DayModel.build(r, zone: TimeZone(identifier: "Asia/Tbilisi")!)
        let paint = paintOf(try XCTUnwrap(DayJournal.read(Data(contentsOf: e.url))), r.segments), s = day.summary
        var out = ["numbers \(s.start) \(s.end) \(s.descents) \(s.lifts) \(s.dropM) \(s.distM) \(s.maxKmh ?? -1) \(s.maxAt ?? -1) hours \(TL.hours(startMs: s.start, endMs: s.end))"]
        out += rowsOf(day, r.segments, paint).map(text)
        let m = try XCTUnwrap(book().story(e, sample: false, skiDays: Day(2027, 1, 11)!...Day(2027, 1, 14)!))
        let enc = JSONEncoder(); enc.outputFormatting = [.sortedKeys]
        out.append("story " + String(decoding: try enc.encode(m), as: UTF8.self))
        let sum = paint.lines.reduce(Float(0)) { $1.xy.reduce($0, +) }
        out.append("share lines \(paint.lines.count) lifts \(paint.lifts.count) points \(paint.points) sum \(Int(sum)) track \(paint.track.t.count) \(paint.t0) \(paint.t1)")
        return out.joined(separator: "\n") + "\n"
    }

    /// day-page-golden.txt was written by the page's code as it was before the rows moved out of `DayRidgePage` (25.12.2026), over
    /// the example day (`full_day`) and two more reference logs.
    func testOneRecordingIsTheSamePage() async throws {
        var got = ""
        for (n, d, h, m) in [("full_day", 11, 9, 30), ("queue_and_hut", 12, 10, 0), ("run_short_stop", 13, 23, 58)] {
            let e = try put(n, d, h, m)
            let alone = await open("2027-01-\(d)")
            XCTAssertEqual(alone.page, .one, n)
            got += "== \(n)\n" + (try page(e, { TL.rows(day: $0, segs: $1, paint: $2, runs: Self.site.runs, places: [], topAt: $0.summary.maxAt) }, { DayPaint.of($0, segments: $1) }))
        }
        let golden = Repo.root.appendingPathComponent("app/ios/Packages/GudiCore/Tests/GudiDomainTests/Golden/day-page-golden.txt")
        XCTAssertEqual(got.split(separator: "\n"), try String(contentsOf: golden, encoding: .utf8).split(separator: "\n"))
    }

    /// The heads of the page of one recording: as they were when it does not cross midnight (DD59), and what came after midnight last
    /// when it does (DD62), in the words of Android's day-midnight-golden.txt.
    func testOneRecordingOverMidnight() throws {
        func rows(_ e: DayStore.Entry) throws -> (day: String, rows: [TL.Row]) {
            let r = try XCTUnwrap(Self.saved(e)), day = DayRec.DayModel.build(r, zone: TimeZone(identifier: "Asia/Tbilisi")!)
            let paint = DayPaint.of(try XCTUnwrap(DayJournal.read(Data(contentsOf: e.url))), segments: r.segments)
            return (DayUploadSummary.day(start: day.summary.start, tz: nil), TL.rows(day: day, segs: r.segments, paint: paint, runs: Self.site.runs, places: [], topAt: day.summary.maxAt))
        }
        func heads(_ x: (day: String, rows: [TL.Row])) -> [DayScreen.Head<TL.Row>] { DayScreen.heads(x.rows, day: x.day, t: { $0.t0 }, tz: { _ in nil }) }
        for (n, d, h, m) in [("full_day", 11, 9, 30), ("queue_and_hut", 12, 11, 40), ("run_short_stop", 13, 0, 2)] {
            let x = try rows(put(n, d, h, m)), now = heads(x)
            // the heads as the page makes them with the list by date off
            var was: [(part: Int, rows: [String])] = []
            for r in x.rows {
                let p = Int(((r.t0 + 4 * 3_600_000) / 3_600_000) % 24) < TL.middayStartHour ? 0 : 1
                if was.last?.part != p { was.append((p, [])) }
                was[was.count - 1].rows.append(text(r))
            }
            XCTAssertTrue(now.allSatisfy { $0.date == nil }, n)
            XCTAssertEqual(now.map(\.part), was.map { $0.part }, n)
            XCTAssertEqual(now.map { $0.rows.map(text) }, was.map { $0.rows }, n)
        }
        var got = ""
        for (n, d, h, m) in [("full_day", 15, 22, 0), ("queue_and_hut", 16, 23, 40), ("run_short_stop", 17, 23, 58)] {
            got += "== \(n) \(String(format: "%02d:%02d", h, m))\n"
            for x in try heads(rows(put(n, d, h, m))) {
                let count = x.rows.filter { if case .descent = $0 { return true }; return false }.count
                got += "head \(x.date ?? (x.part == 0 ? "morning" : "noon")) \(count)\n"
                for r in x.rows { got += "\(DaysByDate.hm(r.t0, nil)) \(text(r).split(separator: " ")[1])\n" }
            }
        }
        let golden = Repo.root.appendingPathComponent("app/android/app/src/test/resources/day-midnight-golden.txt")
        XCTAssertEqual(got.split(separator: "\n"), try String(contentsOf: golden, encoding: .utf8).split(separator: "\n"))
    }

    // MARK: several

    func testWhatHasNothingToShowBetweenThem() async throws {
        let a = try put("run_single", 12, 9, cut: true), b = try put("lift_basic", 12, 10), c = try put("run_single", 12, 11)
        func said(_ d: DateDay) -> [String] {
            rows(d).compactMap { r in
                switch r { case .cut: return "cut"; case .blank(let x): return "\(x.why.rawValue) \(x.id)"; default: return nil }
            }
        }
        let d = await open("2027-01-12")
        XCTAssertEqual(d.recs.map(\.start), [a.start, c.start])
        XCTAssertEqual(said(d), ["cut", "no_descents \(b.start)"])
        // deleting one of the day keeps what is known of the rest of the date
        let e = try put("run_single", 12, 14)
        let more = await open("2027-01-12")
        XCTAssertEqual(said(more.without(String(e.start))), said(d))
        XCTAssertEqual(said(d.without(String(b.start))), ["cut"], "nothing between them any more: the tag alone")
        // no location at all: its hours, from its start to its closing line
        let first = try put("run_single", 13, 9); try put("run_single", 13, 11)
        let t = first.start + 80 * 60_000
        let none = DayJournal.encode(.header(.init(tz: "Asia/Tbilisi", resort: "gudauri", device: "test", start: t))) + DayJournal.encode(.event(.init(.stop, t: t + 25 * 60_000, reason: "user")))
        try none.write(to: dir.appendingPathComponent("\(t).jsonl"))
        let day = await open("2027-01-13")
        let blanks = rows(day).compactMap { r -> DayScreen.Blank? in if case .blank(let x) = r { return x }; return nil }
        XCTAssertEqual(blanks, [.init(id: String(t), why: .noLocation, t: t, at: "10:20", to: "10:45")])
    }

    func testTheDayIsReadAndNothingIsWritten() async throws {
        let a = try put("full_day", 11, 9, 30), b = try put("queue_and_hut", 11, 17)
        let before = try disk()
        XCTAssertNotNil(before[MomentsBook.historyFile]); XCTAssertNotNil(before["\(a.start).moments.json"])
        for _ in 0..<2 {
            let d = await open("2027-01-11"), all = rows(d), n = try XCTUnwrap(d.numbers)
            XCTAssertEqual(d.page, .merged); XCTAssertTrue(d.ready)
            let ra = Self.saved(a)!.stats!, rb = Self.saved(b)!.stats!
            XCTAssertEqual(n.descents, ra.descents + rb.descents); XCTAssertEqual(n.dropM, ra.dropM + rb.dropM, accuracy: 0.01)
            // no line of one recording reaches into the other
            let end = DayScreen.span(d.recs[0]).to, next = DayScreen.span(d.recs[1]).from
            XCTAssertTrue(d.paint.lines.allSatisfy { $0.t.last! <= end || $0.t.first! >= next })
            XCTAssertEqual(d.paint.track.t, d.paint.track.t.sorted()); XCTAssertNotNil(d.paint.track.at(n.maxAt!))
            XCTAssertEqual(all.filter { if case .own(_, .descent(_, _, true, _)) = $0 { return true }; return false }.count, 1, "one top speed")
            XCTAssertEqual(d.pieces.filter(\.seam).count, 1)
            XCTAssertTrue(all.allSatisfy { if case .own = $0 { return true }; return false }, "time with no recording has no row")
        }
        XCTAssertEqual(try disk(), before, "opening a day, twice, changes no file: not the moments, not their counters")
    }

    /// The film, the story and the share picture of a date: from what is saved, and nothing is written or counted for them.
    func testTheFilmAndTheStoryOfTheDate() async throws {
        let M = Self.site.params.moments!
        let a = try put("full_day", 11, 9, 30), b = try put("queue_and_hut", 11, 17)
        let before = try disk()
        for _ in 0..<2 {
            let d = await open("2027-01-11"), n = try XCTUnwrap(d.numbers), saved = MomentsBook.saved(dir, d)
            XCTAssertEqual(Set(saved.keys), [String(a.start), String(b.start)])
            let m = d.media(saved: saved, M), story = try XCTUnwrap(m.story).shown, film = try XCTUnwrap(d.film)
            XCTAssertTrue(m.ready); XCTAssertEqual(m.film, film)
            XCTAssertEqual(story.items.filter { $0.key == "fastest" }.count, 1, "the best of the day once")
            XCTAssertTrue(story.story.allSatisfy { story.items.indices.contains($0) })
            let s = d.summary
            XCTAssertEqual(s.descents, n.descents); XCTAssertEqual(s.maxAt, n.maxAt); XCTAssertEqual(s.dropM, n.dropM); XCTAssertNotNil(s.maxLat)
            XCTAssertEqual([s.start, s.end], [DayScreen.span(d.recs[0]).from, DayScreen.span(d.recs[1]).to])
            // the video is the film: a minute, never in the time between the recordings, from the first reading to the last
            let seam = try XCTUnwrap(d.pieces.first(where: \.seam)), clock: any DayClock = film
            let shown = (0...1800).map { clock.at(Float($0) * 1000 / 30, of: 60_000) }
            XCTAssertEqual(shown.first, s.start); XCTAssertEqual(shown, shown.sorted())
            XCTAssertTrue(shown.allSatisfy { $0 <= seam.from || $0 >= seam.to - 1000 })
            // the numbers so far only grow, stand still between the recordings, and end as the date's own
            let far = shown.map(d.soFar)
            XCTAssertEqual(far.first?.descents, 0); XCTAssertEqual(far.first?.dropM, 0)
            XCTAssertTrue(zip(far, far.dropFirst()).allSatisfy { $0.descents <= $1.descents && $0.dropM <= $1.dropM })
            let first = try XCTUnwrap(d.read[0].result?.stats), before = d.soFar(seam.from), after = d.soFar(seam.to - 1), end = d.soFar(s.end)
            XCTAssertEqual(before.descents, first.descents); XCTAssertEqual(before.dropM, first.dropM, accuracy: 0.01)
            XCTAssertEqual(after.descents, before.descents); XCTAssertEqual(after.dropM, before.dropM)
            XCTAssertEqual(end.descents, n.descents); XCTAssertEqual(end.dropM, n.dropM, accuracy: 0.01)
            // half of a descent's time is half of its metres
            let whole = d.read[0].segs.first { $0.type == "descent" }!, half = d.soFar((whole.t0 + whole.t1) / 2)
            XCTAssertEqual(half.descents, 1); XCTAssertEqual(half.dropM, (whole.dropM ?? 0) / 2, accuracy: 0.1)
            XCTAssertTrue(shown.contains { $0 <= seam.from }); XCTAssertTrue(shown.contains { $0 >= seam.to })
        }
        XCTAssertEqual(try disk(), before, "nothing is written: not the moments, not their counters")

        // one that is being recorded, or was not read yet: not offered (DD65); one with no saved moments: the film alone
        let day = await open("2027-01-11"), now = await open("2027-01-11", running: b)
        XCTAssertNil(now.film); XCTAssertFalse(now.media(saved: MomentsBook.saved(dir, now), M).ready)
        try FileManager.default.removeItem(at: MomentsBook.momentsURL(dir, b.start))
        let cut = day.media(saved: MomentsBook.saved(dir, day), M)
        XCTAssertNil(cut.story); XCTAssertNotNil(cut.film)
        // one recording is left: its own film and story, not these
        let one = day.without(String(b.start))
        XCTAssertNil(one.film); XCTAssertFalse(one.media(saved: MomentsBook.saved(dir, one), M).ready)
    }

    /// The film of one recording is the one it always had: every frame of the video and of the card, over the page's reference days.
    func testTheFilmOfOneRecordingIsTheSame() throws {
        for n in ["full_day", "queue_and_hut", "run_short_stop"] {
            let day = try Self.log(n), r = try final(n, 0), sum = DayRec.DayModel.build(r, zone: TimeZone(identifier: "Asia/Tbilisi")!).summary
            let film = DayPaint.film(DayPaint.of(day, segments: r.segments), maxAt: sum.maxAt), clock: any DayClock = film
            for f in 0..<1800 {
                // the two lines as they were in `ShareVideo` and `ShareSheet` before a film could be a date's
                XCTAssertEqual(clock.at(Float(f) * 1000 / Float(30), of: Float(60 * 1000)), film.at(Float(f) * 1000 / Float(30) * (film.length / Float(60 * 1000))))
                let posMs = Int64(f) * 33, durMs: Int64 = 60_000
                XCTAssertEqual(clock.at(Float(posMs), of: Float(durMs)), film.at(Float(posMs) * (film.length / Float(durMs))))
            }
        }
    }

    /// Two recordings that overlap (the phone's clock was changed): the track is the earlier one's, so a place is never between the two.
    func testTheTrackOfRecordingsThatOverlap() async throws {
        let a = try put("full_day", 15, 9), b = try put("full_day", 15, 10)
        let d = await open("2027-01-15"), end = d.parts[0].paint.track.t.last!
        XCTAssertEqual(d.recs.map(\.start), [a.start, b.start])
        XCTAssertGreaterThan(end, d.parts[1].paint.track.t[0])
        XCTAssertEqual(d.paint.track.t.filter { $0 <= end }, d.parts[0].paint.track.t)
        XCTAssertEqual(d.paint.track.t, d.paint.track.t.sorted())
    }

    func testARecordingDeleted() async throws {
        let a = try put("run_single", 12, 9), b = try put("full_day", 12, 10, 30), c = try put("queue_and_hut", 12, 17, 30)
        let up = DayUploadStore(dir: dir)
        var mark = DayUploadStore.Mark(); mark.begun = true
        XCTAssertTrue(up.save(mark, b.start)); XCTAssertTrue(up.save(.init(), c.start))
        let three = await open("2027-01-12"), before = try disk()
        RecordingDelete.delete(b.start, dir: dir)
        let after = try disk()
        XCTAssertFalse(after.keys.contains { $0.hasPrefix("\(b.start)") }, "nothing is left of it")
        XCTAssertEqual(up.pendingDeletes(), [mark.recId], "its row on the server, and only its")
        XCTAssertEqual(after.filter { $0.key != "upload-deletes.json" }, before.filter { !$0.key.hasPrefix("\(b.start)") }, "nothing else is written")
        // put together again from what is left: the same as read afresh
        let two = three.without(b.start.description), fresh = await open("2027-01-12")
        XCTAssertEqual(two.recs.map(\.id), [a, c].map { String($0.start) }); XCTAssertEqual(two.page, .merged)
        XCTAssertEqual(two.numbers, fresh.numbers); XCTAssertEqual(rows(two), rows(fresh)); XCTAssertEqual(two.pieces, fresh.pieces)
        XCTAssertLessThan(two.numbers!.descents, three.numbers!.descents)
        let one = two.without(String(a.start))
        XCTAssertEqual(one.page, .one); XCTAssertEqual(one.without(String(c.start)).page, .closed)
        RecordingDelete.delete(b.start, dir: dir)
        XCTAssertEqual(try disk(), after, "twice is harmless")
    }

    func testOneThatIsNotAnalysed() async throws {
        let a = try put("full_day", 13, 9, 30), b = try put("run_single", 13, 17, analysed: false)
        let failed = await open("2027-01-13")
        XCTAssertEqual(failed.recs.map(\.state), [.ok, .failed]); XCTAssertTrue(failed.whole)
        XCTAssertEqual(failed.numbers?.descents, Self.saved(a)!.stats!.descents)
        // being recorded: its beginning only, and it was not analysed here
        let now = await open("2027-01-13", running: b)
        guard case .unread(let u)? = rows(now).last else { return XCTFail("no row") }
        XCTAssertEqual(u.rec.state, .running); XCTAssertNil(u.to); XCTAssertTrue(now.whole)
        XCTAssertNil(Self.saved(b))
        // nothing of the date is analysed: no number at all
        _ = try put("run_single", 14, 9, analysed: false); _ = try put("run_single", 14, 12, analysed: false)
        let none = await open("2027-01-14")
        XCTAssertNil(none.numbers); XCTAssertEqual(none.paint.points, 0); XCTAssertTrue(none.pieces.isEmpty); XCTAssertEqual(rows(none).filter { if case .unread = $0 { return true }; return false }.count, 2)
    }

    /// Collects what happens, from the loader's closures.
    private final class Log: @unchecked Sendable {
        private let lock = NSLock(); private var xs: [String] = []
        func add(_ s: String) { lock.withLock { xs.append(s) } }
        var all: [String] { lock.withLock { xs } }
    }

    /// One recording after another, and while it is slow the day so far is shown, the rest waiting in their places (DD65).
    func testTheyAreReadOneAtATimeAndShownAsTheyCome() async throws {
        for h in [9, 12, 15] { try put("run_single", 11, h) }
        let es = DateDay.entries(dir, date: "2027-01-11"), log = Log(), t = Self.site.terrain
        @Sendable func n(_ s: Int64) -> Int { es.firstIndex { $0.start == s }! }
        let d = await DateDay.load("2027-01-11", es, running: nil, slowMs: 0, result: { log.add("result \(n($0.start))"); return Self.saved($0) }, elev: { t.elev($0, $1) },
                                   journal: { u in log.add("read \(n(Int64(u.deletingPathExtension().lastPathComponent)!))"); return (try? Data(contentsOf: u)).flatMap(DayJournal.read) },
                                   soon: { d in log.add("show " + d.recs.map(\.state.rawValue).joined(separator: " ") + " \(d.whole) \(d.numbers?.descents ?? -1)") })
        XCTAssertEqual(log.all, ["result 0", "read 0", "read 1", "read 2", "show ok pending pending false 1", "result 1", "read 1", "show ok ok pending false 2", "result 2", "read 2"])
        XCTAssertEqual(d.recs.map(\.state), [.ok, .ok, .ok]); XCTAssertTrue(d.whole)
    }

    func testSixRecordingsDrawNoMoreThanOne() async throws {
        for h in stride(from: 8, through: 18, by: 2) { try put("full_day", 14, h) }
        let d = await open("2027-01-14")
        XCTAssertEqual(d.parts.count, 6)
        XCTAssertLessThanOrEqual(d.paint.points, DayPaint.maxPoints); XCTAssertLessThanOrEqual(d.paint.track.t.count, 6 * (DayPaint.trackMax + 1))
        XCTAssertEqual(d.numbers?.descents, 6 * d.parts[0].rec.descents)
    }

    /// The day began before the flight: its hours are of its own zone, and the time between them is the real one.
    func testTwoTimeZones() async throws {
        try put("run_single", 10, 10, tz: "Asia/Jerusalem"); try put("run_single", 10, 18)
        let d = await open("2027-01-10")
        XCTAssertEqual(d.recs.map(\.tz), ["Asia/Jerusalem", "Asia/Tbilisi"])
        let seam = try XCTUnwrap(d.pieces.first(where: \.seam)?.minutes)
        let a = DayScreen.span(d.recs[0]), b = DayScreen.span(d.recs[1])
        XCTAssertEqual(seam, Int((b.from - a.to + 30_000) / 60_000))
        func min(_ s: String) -> Int { let p = s.split(separator: ":").map { Int($0)! }; return p[0] * 60 + p[1] }
        XCTAssertEqual(Double(min(DaysByDate.hm(b.from, d.recs[1].tz)) - min(DaysByDate.hm(a.to, d.recs[0].tz)) - seam), 120, accuracy: 1, "the clock moves two hours")
    }
}
