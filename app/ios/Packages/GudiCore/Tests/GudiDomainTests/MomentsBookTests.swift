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
        let l = try DayRecMomentsTests.load()
        runs = l.runs; config = l.M
        for n in ["shared_tatra", "run_single", "lift_basic", "run_from_middle"] { finals[n] = try DayRecMomentsTests.analysis(l.finals[n]!) }
        dir = FileManager.default.temporaryDirectory.appendingPathComponent("moments-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        results = [:]
    }

    override func tearDown() { try? FileManager.default.removeItem(at: dir) }

    private func ms(_ day: Int, _ h: Int, _ m: Int = 0) -> Int64 {
        Int64(Day(2027, 1, day)!.epochDay) * 86_400_000 + Int64(h * 60 + m) * 60_000 - tbilisi
    }

    /// A recording on disk; `closed` false is one the app was cut in the middle of, or that still runs.
    private func record(_ start: Int64, _ name: String, closed: Bool = true) throws {
        let store = try DayStore(dir: dir)
        let w = try store.begin(.init(tz: "Asia/Tbilisi", resort: "gudauri", device: "test", start: start))
        if closed { try w.close(start + 600_000, reason: "user") } else { try w.sync() }
        results[start] = finals[name]
    }

    private func show(_ start: Int64, last: Bool, tripStart: String = "2027-01-11") throws -> DayRec.Moments {
        let results = self.results
        let book = MomentsBook(dir: dir, runs: runs, config: config, result: { results[$0.start] })
        let e = try XCTUnwrap(DayStore(dir: dir).days().first { $0.start == start })
        return try XCTUnwrap(book.story(e, sample: false, trip: .init(start: tripStart, last: last)))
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
            let got = try show(s, last: last)
            var want = DayRec.moments(finals[n]!, history: h, runs: runs, config, trip: .init(start: "2027-01-11", last: last))
            h = want.history
            XCTAssertEqual(got.items, want.items); XCTAssertEqual(got.story, want.story)
            XCTAssertEqual(got.share, want.share); XCTAssertEqual(got.theme, want.theme)
            // the history differs only by the added dates
            want.history.trip?.byDay = got.history.trip?.byDay
            XCTAssertEqual(got.history, want.history)
        }
        XCTAssertEqual(trip(try show(ms(14, 9), last: true))?["days"], .num(2))
    }

    func testTwoRecordingsOnTheLastDay() throws {
        try record(ms(13, 9), "shared_tatra")
        _ = try show(ms(13, 9), last: false)
        try record(ms(14, 9), "run_single")
        XCTAssertEqual(trip(try show(ms(14, 9), last: true))?["days"], .num(2))   // the last so far
        let saved = try Data(contentsOf: MomentsBook.momentsURL(dir, ms(14, 9)))
        try record(ms(14, 13), "run_single")
        let p = try XCTUnwrap(trip(try show(ms(14, 13), last: true)))
        XCTAssertEqual(p["days"], .num(2))
        XCTAssertEqual(p["drop"], .num((537.2 + 2 * 544.9).rounded()))
        assertHidden(try show(ms(14, 9), last: true))
        XCTAssertEqual(try Data(contentsOf: MomentsBook.momentsURL(dir, ms(14, 9))), saved)   // the saved moments are not rewritten
        // the run of both recordings of the date is one day on it
        XCTAssertEqual(MomentsBook.history(dir)?.trip?.runs["Goodaura 1"], 1)
    }

    /// Opening only the afternoon still gives the totals of the whole date; the morning, opened after, is not counted twice.
    func testOnlyTheLastIsOpened() throws {
        try record(ms(13, 9), "shared_tatra")
        _ = try show(ms(13, 9), last: false)
        try record(ms(14, 9), "run_single"); try record(ms(14, 13), "run_single")
        XCTAssertEqual(trip(try show(ms(14, 13), last: true))?["drop"], .num((537.2 + 2 * 544.9).rounded()))
        let h = MomentsBook.history(dir)
        assertHidden(try show(ms(14, 9), last: true))
        XCTAssertEqual(MomentsBook.history(dir), h)
    }

    func testThreeRecordingsOnTheLastDay() throws {
        try record(ms(13, 9), "shared_tatra")
        _ = try show(ms(13, 9), last: false)
        for hour in [9, 12, 15] { try record(ms(14, hour), "run_single") }
        let p = try XCTUnwrap(trip(try show(ms(14, 15), last: true)))
        XCTAssertEqual(p["days"], .num(2))
        assertHidden(try show(ms(14, 9), last: true)); assertHidden(try show(ms(14, 12), last: true))
    }

    /// A trip of one date is one ski day however many recordings: under trip_min_days, so no summary.
    func testASplitDayAloneIsNotATrip() throws {
        try record(ms(14, 9), "run_single"); try record(ms(14, 13), "shared_tatra")
        XCTAssertNil(trip(try show(ms(14, 9), last: true, tripStart: "2027-01-14")))
        XCTAssertNil(trip(try show(ms(14, 13), last: true, tripStart: "2027-01-14")))
        XCTAssertEqual(MomentsBook.history(dir)?.trip?.days, 1)
        XCTAssertEqual(MomentsBook.history(dir)?.days, 2)   // the all-time counter stays per recording
    }

    /// A kept recording with no descent, or a one-descent measurement, never takes the summary away.
    func testALaterRecordingWithoutTheSummaryDoesNotHideIt() throws {
        try record(ms(13, 9), "shared_tatra")
        _ = try show(ms(13, 9), last: false)
        try record(ms(14, 9), "run_single"); try record(ms(14, 13), "lift_basic"); try record(ms(14, 15), "run_from_middle")
        XCTAssertNotNil(trip(try show(ms(14, 9), last: true)))
        XCTAssertNil(trip(try show(ms(14, 13), last: true)))
        XCTAssertNil(trip(try show(ms(14, 15), last: true)))
    }

    /// Cut and resumed: one file with its first start, so still one recording and one day.
    func testACutRecordingResumed() throws {
        try record(ms(13, 9), "shared_tatra")
        _ = try show(ms(13, 9), last: false)
        try record(ms(14, 9), "run_single", closed: false)
        let store = try DayStore(dir: dir)
        let w = try store.resume(XCTUnwrap(store.interrupted()).0, at: ms(14, 11))
        try w.close(ms(14, 12), reason: "user")
        XCTAssertEqual(store.days().count, 2)
        XCTAssertEqual(trip(try show(ms(14, 9), last: true))?["days"], .num(2))
        // a later one takes the summary when it ends, not while it is recorded
        try record(ms(14, 14), "run_single", closed: false)
        XCTAssertNotNil(trip(try show(ms(14, 9), last: true)))
        let w2 = try store.resume(XCTUnwrap(store.interrupted()).0, at: ms(14, 15))
        try w2.close(ms(14, 16), reason: "user")
        assertHidden(try show(ms(14, 9), last: true))
    }

    /// Past midnight a recording still belongs to the date it started, and the next one to its own.
    func testAcrossMidnight() throws {
        try record(ms(13, 23, 30), "shared_tatra"); try record(ms(14, 0, 30), "run_single")
        XCTAssertEqual(try DayStore(dir: dir).days().map(MomentsBook.date), ["2027-01-13", "2027-01-14"])
        XCTAssertNil(trip(try show(ms(13, 23, 30), last: false)))
        XCTAssertEqual(trip(try show(ms(14, 0, 30), last: true))?["days"], .num(2))
    }

    /// Stories opened out of order: the date is counted once whenever its recordings are opened.
    func testOpenedOutOfOrder() throws {
        for s in [ms(12, 9), ms(13, 9), ms(12, 13)] { try record(s, "run_single") }
        for s in [ms(12, 9), ms(13, 9), ms(12, 13)] { _ = try show(s, last: false) }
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
        _ = try show(ms(13, 9), last: false)
        let t = MomentsBook.history(dir)?.trip
        XCTAssertEqual(t?.days, 3); XCTAssertEqual(t?.runs["Goodaura 1"], 3); XCTAssertEqual(t?.dropM, 1544.9)
    }
}
