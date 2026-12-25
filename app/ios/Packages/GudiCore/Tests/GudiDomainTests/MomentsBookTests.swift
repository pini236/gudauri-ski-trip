import XCTest
import GudiData
@testable import GudiDomain

/// The end of the trip on a date with several recordings, on SYNTHETIC recordings only: real files in a temporary folder
/// (a journal each), with the reference's expected analyses as their results. No phone, no real ski day.
final class MomentsBookTests: XCTestCase {
    private let tbilisi: Int64 = 4 * 3_600_000
    private var dir: URL!
    private var finals: [String: DayRec.Analysis] = [:]
    private var runs: [String: DayRec.RunInfo] = [:]
    private var config: DayRec.MomentConfig!
    private var results: [Int64: DayRec.Analysis] = [:]

    override func setUpWithError() throws {
        let l = try DayRecMomentsTests.loadFixtures()
        runs = l.runs; config = l.M
        for (n, f) in l.finals { finals[n] = try DayRecMomentsTests.analysis(f) }
        dir = FileManager.default.temporaryDirectory.appendingPathComponent("moments-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        results = [:]
    }

    override func tearDown() { try? FileManager.default.removeItem(at: dir) }

    private func ms(_ day: Int, _ h: Int, _ m: Int = 0) -> Int64 {
        Int64(Day(2027, 1, day)!.epochDay) * 86_400_000 + Int64(h * 60 + m) * 60_000 - tbilisi
    }

    /// A recording on disk; `closed` false is one the app was cut in the middle of, or that still runs.
    /// Its one reading is in Gudauri, or not.
    private func record(_ start: Int64, _ name: String, closed: Bool = true, inside: Bool = true, mode: String = "day") throws {
        let store = try DayStore(dir: dir)
        let w = try store.begin(.init(tz: "Asia/Tbilisi", resort: "gudauri", device: "test", start: start, mode: mode))
        w.append(.point(.init(t: start, lat: inside ? 42.48 : 41.7, lon: 44.48, hacc: 5)))
        if closed { try w.close(start + 600_000, reason: "user") } else { try w.sync() }
        results[start] = finals[name]
    }

    private func book() -> MomentsBook {
        let results = self.results
        return MomentsBook(dir: dir, runs: runs, config: config, result: { results[$0.start] })
    }

    private func entry(_ start: Int64) throws -> DayStore.Entry { try XCTUnwrap(DayStore(dir: dir).days().first { $0.start == start }) }

    /// Closes the recording that was left open.
    private func close(_ start: Int64) throws {
        let w = try DayStore(dir: dir).resume(entry(start), at: start + 300_000)
        try w.close(start + 600_000, reason: "crash_recovery")
    }

    /// The trip's ski days in January 2027.
    private func ski(_ a: Int, _ b: Int) -> ClosedRange<Day> { Day(2027, 1, a)!...Day(2027, 1, b)! }

    /// Opens a story. The trip ends on the 14th.
    private func show(_ start: Int64, tripStart: Int = 11, recording: Bool = false) throws -> DayRec.Moments {
        try XCTUnwrap(book().story(entry(start), sample: false, skiDays: ski(tripStart, 14), recording: recording))
    }

    /// What the app does when a recording ends and when it opens (`DayCounter`), with no story opened.
    private func pass(_ days: ClosedRange<Day>?) throws {
        let b = book()
        for e in b.uncounted() { XCTAssertTrue(b.count(e, skiDays: days)) }
    }

    private func files() throws -> [String: Data] {
        try Dictionary(uniqueKeysWithValues: FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)
            .map { ($0.lastPathComponent, try Data(contentsOf: $0)) })
    }

    private func trip(_ m: DayRec.Moments) -> [String: DayRec.Value]? { m.items.first { $0.key == "trip" }?.p }

    /// Every index still points at a moment, and the end of the trip is nowhere in what is shown.
    private func assertHidden(_ m: DayRec.Moments, line: UInt = #line) {
        XCTAssertNil(trip(m), line: line)
        XCTAssertTrue(m.story.allSatisfy(m.items.indices.contains), line: line)
        let shown = StoryRules.fill(keys: m.items.map(\.key), story: m.story) { _ in true }
        XCTAssertFalse((shown.cards + shown.more).contains { m.items[$0].key == "trip" }, line: line)
    }

    func testOneRecordingADateIsExactlyTheEngine() throws {
        let days = [(ms(13, 9), "shared_tatra", false), (ms(14, 9), "run_single", true)]
        var h: DayRec.History?
        for (s, n, last) in days {
            try record(s, n)
            let got = try show(s)
            var want = DayRec.moments(finals[n]!, history: h, runs: runs, config, trip: .init(start: "2027-01-11", last: last))
            h = want.history
            XCTAssertEqual(got.items, want.items); XCTAssertEqual(got.story, want.story)
            XCTAssertEqual(got.share, want.share); XCTAssertEqual(got.theme, want.theme)
            // the history differs only by the added dates
            want.history.trip?.byDay = got.history.trip?.byDay
            XCTAssertEqual(got.history, want.history)
        }
        XCTAssertEqual(trip(try show(ms(14, 9)))?["days"], .num(2))
    }

    /// The book asks the journal itself where it was: a day with no reading in Gudauri is counted, and sets no best.
    func testARecordingOutsideGudauriSetsNoBest() throws {
        try record(ms(11, 9), "run_single"); try pass(ski(11, 14))
        let best = try XCTUnwrap(MomentsBook.history(dir)).best
        XCTAssertFalse(best.isEmpty)
        try record(ms(12, 9), "full_day", inside: false); try pass(ski(11, 14))
        let after = try XCTUnwrap(MomentsBook.history(dir))
        XCTAssertEqual(after.best, best); XCTAssertEqual(after.days, 2)
        try record(ms(13, 9), "full_day"); try pass(ski(11, 14))
        XCTAssertGreaterThan(try XCTUnwrap(MomentsBook.history(dir)?.best["longest_m"]), best["longest_m"] ?? 0)
        XCTAssertTrue(try show(ms(13, 9)).items.contains { $0.key == "record" && $0.p["what"] == .str("longest_m") })
    }

    func testTwoRecordingsOnTheLastDay() throws {
        try record(ms(13, 9), "shared_tatra")
        _ = try show(ms(13, 9))
        try record(ms(14, 9), "run_single")
        XCTAssertEqual(trip(try show(ms(14, 9)))?["days"], .num(2))   // the last so far
        let saved = try Data(contentsOf: MomentsBook.momentsURL(dir, ms(14, 9)))
        try record(ms(14, 13), "run_single")
        let p = try XCTUnwrap(trip(try show(ms(14, 13))))
        XCTAssertEqual(p["days"], .num(2))
        XCTAssertEqual(p["drop"], .num((537.2 + 2 * 544.9).rounded()))
        assertHidden(try show(ms(14, 9)))
        XCTAssertEqual(try Data(contentsOf: MomentsBook.momentsURL(dir, ms(14, 9))), saved)   // the saved moments are not rewritten
        // the run of both recordings of the date is one day on it
        XCTAssertEqual(MomentsBook.history(dir)?.trip?.runs["Goodaura 1"], 1)
    }

    /// Opening only the afternoon still gives the totals of the whole date; the morning, opened after, is not counted twice.
    func testOnlyTheLastIsOpened() throws {
        try record(ms(13, 9), "shared_tatra")
        _ = try show(ms(13, 9))
        try record(ms(14, 9), "run_single"); try record(ms(14, 13), "run_single")
        XCTAssertEqual(trip(try show(ms(14, 13)))?["drop"], .num((537.2 + 2 * 544.9).rounded()))
        let h = MomentsBook.history(dir)
        assertHidden(try show(ms(14, 9)))
        XCTAssertEqual(MomentsBook.history(dir), h)
    }

    func testThreeRecordingsOnTheLastDay() throws {
        try record(ms(13, 9), "shared_tatra")
        _ = try show(ms(13, 9))
        for hour in [9, 12, 15] { try record(ms(14, hour), "run_single") }
        let p = try XCTUnwrap(trip(try show(ms(14, 15))))
        XCTAssertEqual(p["days"], .num(2))
        assertHidden(try show(ms(14, 9))); assertHidden(try show(ms(14, 12)))
    }

    /// A trip of one date is one ski day however many recordings: under trip_min_days, so no summary.
    func testASplitDayAloneIsNotATrip() throws {
        try record(ms(14, 9), "run_single"); try record(ms(14, 13), "shared_tatra")
        XCTAssertNil(trip(try show(ms(14, 9), tripStart: 14)))
        XCTAssertNil(trip(try show(ms(14, 13), tripStart: 14)))
        XCTAssertEqual(MomentsBook.history(dir)?.trip?.days, 1)
        XCTAssertEqual(MomentsBook.history(dir)?.days, 2)   // the all-time counter stays per recording
    }

    /// A kept recording with no descent, or a one-descent measurement, never takes the summary away.
    func testALaterRecordingWithoutTheSummaryDoesNotHideIt() throws {
        try record(ms(13, 9), "shared_tatra")
        _ = try show(ms(13, 9))
        try record(ms(14, 9), "run_single"); try record(ms(14, 13), "lift_basic"); try record(ms(14, 15), "run_from_middle")
        XCTAssertNotNil(trip(try show(ms(14, 9))))
        XCTAssertNil(trip(try show(ms(14, 13))))
        XCTAssertNil(trip(try show(ms(14, 15))))
    }

    /// Cut and resumed: one file with its first start, so still one recording and one day.
    func testACutRecordingResumed() throws {
        try record(ms(13, 9), "shared_tatra")
        _ = try show(ms(13, 9))
        try record(ms(14, 9), "run_single", closed: false)
        let store = try DayStore(dir: dir)
        let w = try store.resume(XCTUnwrap(store.interrupted()).0, at: ms(14, 11))
        try w.close(ms(14, 12), reason: "user")
        XCTAssertEqual(store.days().count, 2)
        XCTAssertEqual(trip(try show(ms(14, 9)))?["days"], .num(2))
        // a later one takes the summary when it ends, not while it is recorded
        try record(ms(14, 14), "run_single", closed: false)
        XCTAssertNotNil(trip(try show(ms(14, 9))))
        let w2 = try store.resume(XCTUnwrap(store.interrupted()).0, at: ms(14, 15))
        try w2.close(ms(14, 16), reason: "user")
        assertHidden(try show(ms(14, 9)))
    }

    /// Past midnight a recording still belongs to the date it started, and the next one to its own.
    func testAcrossMidnight() throws {
        try record(ms(13, 23, 30), "shared_tatra"); try record(ms(14, 0, 30), "run_single")
        XCTAssertEqual(try DayStore(dir: dir).days().map(MomentsBook.date), ["2027-01-13", "2027-01-14"])
        XCTAssertNil(trip(try show(ms(13, 23, 30))))
        XCTAssertEqual(trip(try show(ms(14, 0, 30)))?["days"], .num(2))
    }

    /// Stories opened out of order: the date is counted once whenever its recordings are opened.
    func testOpenedOutOfOrder() throws {
        for s in [ms(12, 9), ms(13, 9), ms(12, 13)] { try record(s, "run_single") }
        for s in [ms(12, 9), ms(13, 9), ms(12, 13)] { _ = try show(s) }
        XCTAssertEqual(MomentsBook.history(dir)?.trip?.days, 2)
        XCTAssertEqual(MomentsBook.history(dir)?.trip?.runs["Goodaura 1"], 2)
    }

    /// A history from a version before the dates keeps its numbers and goes on from there.
    func testAnOldHistory() throws {
        let old = #"{"start":"2027-01-11","days":2,"drop_m":1000,"runs":{"Goodaura 1":2},"first":{}}"#
        var h = DayRec.History()
        h.days = 2; h.trip = try JSONDecoder().decode(DayRec.TripTotals.self, from: Data(old.utf8))
        try JSONEncoder().encode(h).write(to: dir.appendingPathComponent(MomentsBook.historyFile))
        try record(ms(13, 9), "run_single")
        _ = try show(ms(13, 9))
        let t = MomentsBook.history(dir)?.trip
        XCTAssertEqual(t?.days, 3); XCTAssertEqual(t?.runs["Goodaura 1"], 3); XCTAssertEqual(t?.dropM, 1544.9)
    }

    // MARK: every day counts when its recording ends (W7)

    private func fixture(_ n: String) throws -> [String: Any] {
        try JSONSerialization.jsonObject(with: Data(contentsOf: DayRecMomentsTests.url("tools/fixtures/\(n).json"))) as! [String: Any]
    }
    private func json<T: Encodable>(_ v: T?) throws -> Any {
        guard let v else { return NSNull() }
        return try JSONSerialization.jsonObject(with: JSONEncoder().encode(v), options: .fragmentsAllowed)
    }

    /// Days of the reference chains (the numbers Android is held to), recorded with no story opened; then only the last one is
    /// opened. Its story, the whole history and every day's saved moments are the reference's, exactly.
    private func playChain(_ name: String, days: ClosedRange<Day>?, first: Int) throws {
        let chain = try fixture("dayrec-moments")[name] as! [[String: Any]]
        let starts = chain.indices.map { ms(first + $0, 9) }
        for (i, c) in chain.enumerated() { try record(starts[i], c["final"] as! String) }
        var last = try XCTUnwrap(book().story(entry(starts.last!), sample: false, skiDays: days))
        last.history.trip?.byDay = nil   // newer than this fixture
        XCTAssertNil(DayRecMomentsTests.diff(chain.last!["expected"]!, try json(last), name))
        for (i, c) in chain.enumerated() {
            var m = try JSONDecoder().decode(DayRec.Moments.self, from: Data(contentsOf: MomentsBook.momentsURL(dir, starts[i])))
            m.history.trip?.byDay = nil
            XCTAssertNil(DayRecMomentsTests.diff(c["expected"]!, try json(m), "\(name)[\(i)]"))
        }
        var h = try XCTUnwrap(MomentsBook.history(dir))
        XCTAssertEqual(h.counted, starts.last!)
        h.counted = nil; h.trip?.byDay = nil
        XCTAssertNil(DayRecMomentsTests.diff((chain.last!["expected"] as! [String: Any])["history"]!, try json(h), name))
        XCTAssertEqual(MomentsBook.applied(dir), Set(starts))
    }

    func testThreeDaysOnlyTheLastOpenedIsTheReference() throws { try playChain("trip_chain", days: ski(11, 13), first: 11) }
    func testDaysWithNoTripOnlyTheLastOpenedIsTheReference() throws { try playChain("chain", days: nil, first: 11) }

    /// The scenarios Android's store is tested with (dayrec-moments-days.json), each recording counted when it ends and no
    /// story opened until the end: the same totals, summary and place it is shown in.
    func testTheAndroidScenariosWithNoStoryOpened() throws {
        let fx = try fixture("dayrec-moments-days")
        let root = dir!
        defer { try? FileManager.default.removeItem(at: root) }
        for (n, s) in (fx["scenarios"] as! [[String: Any]]).enumerated() {
            let name = s["name"] as! String, recs = s["recordings"] as! [[String: Any]]
            dir = root.appendingPathComponent("s\(n)"); results = [:]
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            if let old = s["old_trip"] as? [String: Any] {
                var h = DayRec.History()
                h.trip = try JSONDecoder().decode(DayRec.TripTotals.self, from: JSONSerialization.data(withJSONObject: old))
                try JSONEncoder().encode(h).write(to: dir.appendingPathComponent(MomentsBook.historyFile))
                // the recordings behind those totals are on the phone, already counted: the summary counts what is there
                let before = s["old_recordings"] as! [[String: Any]]
                for r in before { try record((r["start"] as! NSNumber).int64Value, r["final"] as! String) }
                try JSONEncoder().encode(before.map { ($0["start"] as! NSNumber).int64Value }).write(to: dir.appendingPathComponent(MomentsBook.appliedFile))
            }
            let starts = recs.map { ($0["start"] as! NSNumber).int64Value }
            for (i, r) in recs.enumerated() {
                // (this app always writes the zone; a missing one is the mountain's, the same date)
                try record(starts[i], r["final"] as! String)
                try pass(ski(11, 14)); try pass(ski(11, 14))
                let at = "\(name) [\(i)]"
                XCTAssertNil(DayRecMomentsTests.diff(r["totals"]!, try json(MomentsBook.history(dir)?.trip), ""), at)
                let m = try JSONDecoder().decode(DayRec.Moments.self, from: Data(contentsOf: MomentsBook.momentsURL(dir, starts[i])))
                XCTAssertNil(DayRecMomentsTests.diff(r["summary"]!, try json(trip(m)), ""), at)
            }
            let before = try files()
            for (i, r) in recs.enumerated() {
                let got = try show(starts[i]), view = r["view"] as! [String: Any]
                XCTAssertEqual(got.items.map(\.key), view["keys"] as! [String], "\(name) [\(i)]")
                XCTAssertEqual(got.story, (view["story"] as! [Any]).map { ($0 as! NSNumber).intValue }, "\(name) [\(i)]")
                XCTAssertEqual(got.share, (view["share"] as? NSNumber)?.intValue, "\(name) [\(i)]")
            }
            XCTAssertEqual(try files(), before, name)   // opening the stories changes nothing any more
        }
        dir = root
    }

    /// Two recordings on one date, neither opened: one ski day, and the summary on the later one.
    func testTwoRecordingsOnADateCountedByThemselves() throws {
        try record(ms(13, 9), "shared_tatra"); try record(ms(14, 9), "run_single"); try record(ms(14, 13), "run_single")
        try pass(ski(11, 14))
        let t = MomentsBook.history(dir)?.trip
        XCTAssertEqual(t?.days, 2); XCTAssertEqual(t?.runs["Goodaura 1"], 1)
        let p = try XCTUnwrap(trip(try show(ms(14, 13))))
        XCTAssertEqual(p["days"], .num(2)); XCTAssertEqual(p["drop"], .num((537.2 + 2 * 544.9).rounded()))
        assertHidden(try show(ms(14, 9)))
    }

    /// Counted by its story, by a pass, or by both in any order: once, and what is saved stays as it is.
    func testADayAlreadyCountedIsNotCountedAgain() throws {
        try record(ms(13, 9), "shared_tatra")
        _ = try show(ms(13, 9))
        let one = try files()
        try pass(ski(11, 14)); _ = try show(ms(13, 9)); try pass(ski(11, 14))
        XCTAssertEqual(try files(), one)
        XCTAssertEqual(MomentsBook.history(dir)?.days, 1)
        // the app was stopped after the history was written and before the list was
        try FileManager.default.removeItem(at: dir.appendingPathComponent(MomentsBook.appliedFile))
        try pass(ski(11, 14))
        XCTAssertEqual(MomentsBook.history(dir)?.days, 1); XCTAssertEqual(MomentsBook.history(dir)?.trip?.dropM, 537.2)
        // an engine of a newer version does not count it again, and its saved moments still show
        var old = try JSONDecoder().decode(DayRec.Moments.self, from: XCTUnwrap(one["\(ms(13, 9)).moments.json"]))
        old.moments -= 1
        try JSONEncoder().encode(old).write(to: MomentsBook.momentsURL(dir, ms(13, 9)))
        XCTAssertEqual(try show(ms(13, 9)), old)
        XCTAssertEqual(MomentsBook.history(dir)?.days, 1)
    }

    /// A cut day waits: nothing of it is counted or saved until it is closed, not even when its story is opened.
    func testACutDayCountsOnlyWhenItIsClosed() throws {
        try record(ms(13, 9), "shared_tatra"); try record(ms(14, 9), "run_single", closed: false)
        try pass(ski(11, 14))
        XCTAssertEqual(MomentsBook.applied(dir), [ms(13, 9)])
        let before = try files()
        XCTAssertFalse(try show(ms(14, 9)).items.isEmpty)
        XCTAssertEqual(try files(), before)
        try close(ms(14, 9))
        try pass(ski(11, 14))
        XCTAssertEqual(MomentsBook.history(dir)?.trip?.days, 2)
        XCTAssertEqual(trip(try show(ms(14, 9)))?["days"], .num(2))
    }

    /// While a day is recorded a story still opens, and nothing is counted or written.
    func testNothingIsCountedWhileRecording() throws {
        try record(ms(13, 9), "shared_tatra"); try record(ms(14, 9), "run_single", closed: false)
        let before = try files()
        XCTAssertFalse(try show(ms(13, 9), recording: true).items.isEmpty)
        XCTAssertEqual(try files(), before)
    }

    /// A phone where only the last story was opened, before days counted by themselves: the days before it come in, the saved
    /// story and the numbers that are already there stay, and "the day before" is still the last one.
    func testAnUpdateBringsInTheDaysThatWereMissing() throws {
        for (d, n) in [(11, "run_single"), (12, "shared_tatra"), (13, "full_day")] { try record(ms(d, 9), n) }
        XCTAssertTrue(book().count(try entry(ms(13, 9)), skiDays: ski(11, 14)))
        // as the older version left it
        var h = try XCTUnwrap(MomentsBook.history(dir))
        h.counted = nil
        try JSONEncoder().encode(h).write(to: dir.appendingPathComponent(MomentsBook.historyFile))
        let saved = try Data(contentsOf: MomentsBook.momentsURL(dir, ms(13, 9)))
        XCTAssertEqual(h.trip?.days, 1)
        try pass(ski(11, 14))
        let now = try XCTUnwrap(MomentsBook.history(dir))
        XCTAssertEqual(try Data(contentsOf: MomentsBook.momentsURL(dir, ms(13, 9))), saved)
        XCTAssertEqual(now.days, 3); XCTAssertEqual(now.trip?.days, 3)
        XCTAssertEqual(now.trip?.byDay?.keys.sorted(), ["2027-01-11", "2027-01-12", "2027-01-13"])
        XCTAssertEqual(now.prev, h.prev); XCTAssertEqual(now.first, h.first)
        for (k, v) in h.best { XCTAssertGreaterThanOrEqual(now.best[k] ?? -1, v, k) }
        try record(ms(14, 9), "run_single")
        XCTAssertEqual(trip(try show(ms(14, 9)))?["days"], .num(4))
    }

    /// A recording whose analysis is not there stops the pass: nothing after it is counted before it.
    func testARecordingThatCannotBeAnalysedWaits() throws {
        try record(ms(13, 9), "run_single")
        results = [:]
        XCTAssertFalse(book().count(try entry(ms(13, 9)), skiDays: ski(11, 14)))
        XCTAssertNil(MomentsBook.history(dir))
    }

    // MARK: the summary's day count is the list's (DaysByDate, architect follow-up 12)

    /// The recordings on the phone as the list reads them.
    private func listed(running: Int64? = nil) throws -> [DaysByDate.Rec] {
        try DayStore(dir: dir).days().map { e in
            DaysByDate.rec(e, DayJournal.read(try Data(contentsOf: e.url)), e.start == running ? nil : results[e.start], running: e.start == running)
        }
    }

    /// The number in the saved summary and the list's count, recordings added and deleted one after the other (days-by-date.json).
    func testTheSummarySaysTheListsCount() throws {
        let fx = try fixture("days-by-date"), root = dir!
        defer { try? FileManager.default.removeItem(at: root) }
        let cases = fx["summary"] as! [[String: Any]]
        XCTAssertGreaterThanOrEqual(cases.count, 5)
        for (n, c) in cases.enumerated() {
            dir = root.appendingPathComponent("s\(n)"); results = [:]
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            var starts: [String: Int64] = [:], said: Int?
            for s in c["steps"] as! [[String: Any]] {
                let at = "\(c["name"]!) \(s.keys.sorted())"
                if let id = s["delete"] as? String { try DayStore(dir: dir).delete(entry(starts[id]!)) } else {
                    let r = s["add"] as! [String: Any], start = (r["start"] as! NSNumber).int64Value, mode = r["mode"] as! String
                    starts[r["id"] as! String] = start
                    try record(start, mode == "run" ? "run_from_middle" : "full_day", inside: r["inside"] as! Bool, mode: mode)
                    try pass(ski(11, 14))
                    let m = try JSONDecoder().decode(DayRec.Moments.self, from: Data(contentsOf: MomentsBook.momentsURL(dir, start)))
                    if case .num(let d)? = trip(m)?["days"] { said = Int(d) }
                }
                XCTAssertEqual(DaysByDate.trip(try listed()).days, (s["list_days"] as! NSNumber).intValue, at)
                XCTAssertEqual(said, (s["summary_days"] as? NSNumber)?.intValue, at)
            }
        }
        dir = root
    }

    /// Opening a date twice, its screen and its story, runs no counter: every file on the phone stays as it is.
    func testOpeningADateTwiceChangesNothing() throws {
        try record(ms(13, 9), "shared_tatra"); try record(ms(14, 9), "full_day"); try record(ms(14, 15), "run_single")
        try pass(ski(11, 14))
        let before = try files()
        XCTAssertNotNil(before[MomentsBook.historyFile]); XCTAssertNotNil(before[MomentsBook.appliedFile])
        for _ in 0..<2 {
            let c = try XCTUnwrap(DaysByDate.dates(try listed()).first)
            XCTAssertEqual(c.recs.map(\.start), [ms(14, 9), ms(14, 15)])
            var opened: Int64?
            DaysByDate.open(c) { opened = $0.start }
            XCTAssertEqual(opened, ms(14, 9))
            for r in c.recs { _ = try show(r.start) }
            _ = DaysByDate.count(dir, running: nil)
            XCTAssertEqual(try files(), before)
        }
    }

    /// A story opened while another day is recorded: the one being made is not a day of the trip yet, in the list or the summary.
    func testTheRecordingBeingMadeIsNotCounted() throws {
        try record(ms(12, 9), "run_single"); try record(ms(14, 9), "run_single"); try record(ms(14, 13), "run_single", closed: false)
        results[ms(14, 13)] = nil   // nobody may ask for half a day
        let before = try files()
        XCTAssertEqual(trip(try show(ms(14, 9), recording: true))?["days"], .num(2))
        XCTAssertEqual(DaysByDate.trip(try listed(running: ms(14, 13))).days, 2)
        XCTAssertEqual(try files(), before)
    }
}
