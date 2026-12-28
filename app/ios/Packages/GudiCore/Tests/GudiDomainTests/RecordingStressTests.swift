import XCTest
import GudiData
@testable import GudiDomain

/// Checks of the ski day's recording under a kill, a long day, a weak or stuck GPS and an update (27.12.2026,
/// docs/handoff/2026-12-27-ios-recording-check/REPORT.md). Tests only, no app code. A test whose name starts with
/// `testToday` pins what the app does today where that is a finding of the report: change it together with the fix.
final class RecordingStressTests: XCTestCase {
    private var dir: URL!
    private let start: Int64 = 1_798_600_000_000
    private let min: Int64 = 60_000

    override func setUpWithError() throws {
        dir = FileManager.default.temporaryDirectory.appendingPathComponent("rec-\(UUID().uuidString)")
    }
    override func tearDownWithError() throws { try? FileManager.default.removeItem(at: dir) }

    private func header(_ s: Int64) -> DayJournal.Header { .init(tz: "Asia/Tbilisi", resort: "gudauri", device: "test", start: s) }

    /// A reading with every digit a phone gives (the fixtures are rounded, a CLLocation is not).
    private func point(_ i: Int64, from s: Int64? = nil) -> DayJournal.Point {
        let k = Double(i)
        return .init(t: (s ?? start) + i * 1000, lat: 42.4770123456789 + sin(k / 700) * 0.01, lon: 44.4760123456789 + cos(k / 900) * 0.01,
                     alt: 2400.123456789 + sin(k / 300) * 200, spd: 8.123456789 + sin(k), sacc: 0.4123456789, hacc: 4.7123456789, vacc: 3.123456789,
                     crs: 181.123456789, mv: 0.0123456789 + k * 1e-9)
    }

    private func fullDay(hours: Double) throws -> DayJournal.Day {
        var day = try XCTUnwrap(DayJournal.read(Data(contentsOf: Repo.root.appendingPathComponent("tools/fixtures/dayrec-logs/full_day.jsonl"))))
        let one = day.points, span = one.last!.t - one.first!.t + 1000, n = Int(hours * 3600)
        var out: [DayJournal.Point] = []; var k: Int64 = 0
        while out.count < n { for p in one where out.count < n { var q = p; q.t += k * span; out.append(q) }; k += 1 }
        day.points = out; day.events = day.events.filter { $0.ev == .start }
        return day
    }

    private func bytes(_ d: DayJournal.Day) -> Data {
        var o = DayJournal.encode(.header(d.header)); for p in d.points { o.append(DayJournal.encode(.point(p))) }; return o
    }

    // MARK: 1, closing the app

    /// The app is killed at any byte of a write: every whole line before it is read, and going on writes on a fresh line.
    func testAKillAtAnyByteKeepsEveryWholeLine() throws {
        let store = try DayStore(dir: dir)
        let w = try store.begin(header(start))
        for i in 0..<60 { w.append(.point(point(Int64(i)))) }
        try w.sync()
        let url = store.days()[0].url, all = try Data(contentsOf: url)
        let first = all.firstIndex(of: 0x0A)! + 1
        for cut in stride(from: first, through: all.count, by: 7) {
            let part = all.prefix(cut)
            try part.write(to: url)
            // a last line that is whole but for its newline also counts
            let whole = part.split(separator: 0x0A).dropFirst().filter { (try? JSONSerialization.jsonObject(with: Data($0)) as? [String: Any])?["la"] != nil }.count
            let (e, day) = try XCTUnwrap(store.interrupted(), "cut at \(cut)")
            XCTAssertEqual(day.points.count, whole)
            let again = try store.resume(e, at: start + 100_000)
            again.append(.point(point(200)))
            try again.close(start + 300_000, reason: "user")
            let back = try XCTUnwrap(DayJournal.read(Data(contentsOf: url)))
            XCTAssertEqual(back.points.count, whole + 1, "cut at \(cut)")
            XCTAssertTrue(back.closed)
        }
    }

    /// A kill loses at most the readings since the last sync: 30 seconds; none after the flush of going to the background.
    func testAKillLosesAtMostThirtySeconds() throws {
        let store = try DayStore(dir: dir)
        var worst = 0
        for n in stride(from: 1, through: 200, by: 3) {
            var w: DayWriter? = try store.begin(header(start + Int64(n)))
            for i in 0..<n { let p = point(Int64(i)); w?.append(.point(p), now: p.t) }
            let url = dir.appendingPathComponent("\(start + Int64(n)).jsonl")
            worst = max(worst, n - (DayJournal.read(try Data(contentsOf: url))?.points.count ?? 0))
            try w?.sync()
            XCTAssertEqual(DayJournal.read(try Data(contentsOf: url))?.points.count, n)
            w = nil
        }
        XCTAssertLessThanOrEqual(worst, 30)
        print("CHECK kill loses at most \(worst) readings")
    }

    /// Sixty kills and reopens in one day: nothing written is lost and the day stays one file.
    func testManyKillsInOneDay() throws {
        let store = try DayStore(dir: dir)
        var w: DayWriter? = try store.begin(header(start))
        var i: Int64 = 0
        for _ in 0..<60 {
            for _ in 0..<100 { w?.append(.point(point(i))); i += 1 }
            try w?.sync(); w = nil
            w = try store.resume(try XCTUnwrap(store.interrupted()).0, at: start + i * 1000)
        }
        try w?.close(start + i * 1000, reason: "user")
        let day = try XCTUnwrap(DayJournal.read(Data(contentsOf: store.days()[0].url)))
        XCTAssertEqual(store.days().count, 1); XCTAssertEqual(day.points.count, 6000); XCTAssertEqual(day.dropped, 0); XCTAssertTrue(day.closed)
    }

    /// FINDING: a cut day is offered however old it is, so "Go on" tomorrow writes tomorrow into today's file.
    func testTodayAnOldCutDayIsStillOffered() throws {
        let store = try DayStore(dir: dir)
        var w: DayWriter? = try store.begin(header(start)); w?.append(.point(point(0))); try w?.sync(); w = nil
        let again = try store.resume(try XCTUnwrap(store.interrupted()).0, at: start + 3 * 86_400_000)
        again.append(.point(point(3 * 86_400)))
        try again.close(start + 3 * 86_400_000 + 5000, reason: "user")
        let day = try XCTUnwrap(DayJournal.read(Data(contentsOf: store.days()[0].url)))
        XCTAssertEqual(day.points.last!.t - day.points.first!.t, 3 * 86_400_000)
    }

    /// Only the newest cut day is ever offered: an older one with no stop stays open for good.
    func testTodayAnOlderCutDayIsNeverClosed() throws {
        let store = try DayStore(dir: dir)
        var w: DayWriter? = try store.begin(header(start)); w?.append(.point(point(0))); try w?.sync(); w = nil
        try store.begin(header(start + 86_400_000)).close(start + 86_400_000 + 5, reason: "user")
        XCTAssertNil(store.interrupted())
        XCTAssertFalse(try XCTUnwrap(DayJournal.read(Data(contentsOf: store.days()[0].url))).closed)
    }

    // MARK: 2, background and long days

    /// Going to the background and back 2,000 times in a day: a flush each time, nothing lost, doubled or broken.
    func testTwoThousandTripsToTheBackground() throws {
        let store = try DayStore(dir: dir)
        let w = try store.begin(header(start))
        for i in 0..<10_000 { let p = point(Int64(i)); w.append(.point(p), now: p.t); if i % 5 == 0 { try w.sync(now: p.t) } }
        try w.close(start + 10_000_000, reason: "user")
        let day = try XCTUnwrap(DayJournal.read(Data(contentsOf: store.days()[0].url)))
        XCTAssertEqual(day.points.count, 10_000); XCTAssertEqual(day.dropped, 0)
    }

    /// Eight hours at one reading a second, with a phone's full digits, fit under the 10 MB cap.
    func testEightHoursFitUnderTheCap() throws {
        let store = try DayStore(dir: dir)
        let w = try store.begin(header(start))
        for i in 0..<28_800 { XCTAssertTrue(w.append(.point(point(Int64(i)))), "full at \(i)") }
        try w.sync()
        let b = try Data(contentsOf: store.days()[0].url).count
        print("CHECK 8 h = \(b) bytes, \(b / 28_800) a reading, the cap comes after \(Double(DayStore.cap) / (Double(b) / 8)) h")
        XCTAssertLessThan(b, DayStore.cap)
    }

    /// What reading and analysing the whole day costs, which the app does every 30 s in a recording and twice (a read) every
    /// 5 s while the recording page is up.
    func testCostOfALongDay() throws {
        let params = try DayRec.Params(Data(contentsOf: Repo.root.appendingPathComponent("tools/fixtures/dayrec-params.json")))
        let net = try DayRec.Net(runsAndLifts: Data(contentsOf: Repo.root.appendingPathComponent("site/data/runs-and-lifts.json")),
                                 terrain: Terrain.parse(Data(contentsOf: Repo.root.appendingPathComponent("site/data/terrain.json"))), params: params)
        let a = DayRec.Analyzer(net: net, params: params)
        for h in [1.0, 3, 5, 8] {
            let data = bytes(try fullDay(hours: h))
            var c = Date(); let day = try XCTUnwrap(DayJournal.read(data)); let read = Date().timeIntervalSince(c)
            c = Date(); let r = a.final(day); let final = Date().timeIntervalSince(c)
            let pts = day.points.map { DayPaint.Pt(t: $0.t, x: Float(Geo.x($0.lon)), y: Float(Geo.y($0.lat)), kmh: $0.spd.map { $0 * 3.6 }) }
            c = Date(); let d = DayPaint.build(pts, r.segments.map { .init(type: $0.type, t0: $0.t0, t1: $0.t1) }); let paint = Date().timeIntervalSince(c)
            print("CHECK \(h) h: \(data.count) B, read \(read) s, analysis \(final) s, paint build \(paint) s; drawn points \(d.points), so \(d.points * 2 * 20) strokes a second on the main thread; descents \(r.stats?.descents ?? -1)")
            #if os(Linux)
            let m = (try? String(contentsOfFile: "/proc/self/status", encoding: .utf8))?.split(separator: "\n").filter { $0.hasPrefix("VmHWM") || $0.hasPrefix("VmRSS") }.joined(separator: " ") ?? ""
            print("CHECK memory after \(h) h: \(m)")
            #endif
        }
    }

    // MARK: 3, the stop by itself

    private struct Rng { var s: UInt64; mutating func u() -> Double { s = s &* 6364136223846793005 &+ 1442695040888963407; return Double(s >> 33) / Double(1 << 31) }
        mutating func g() -> Double { (-2 * log(Swift.max(u(), 1e-12))).squareRoot() * cos(2 * .pi * u()) } }

    /// Minutes until the watch stops a phone that rests, with a GPS error that wanders with `sigma` metres; nil: never in 5 h.
    private func rest(sigma: Double, seed: UInt64) -> Int64? {
        var w = DayRec.IdleWatch(), r = Rng(s: seed), x = 0.0, y = 0.0
        let k = 0.98, q = sigma * (1 - k * k).squareRoot()
        for s in 0..<(5 * 3600) {
            x = k * x + q * r.g(); y = k * y + q * r.g()
            if case .stop = w.feed(Int64(s) * 1000, x, y) { return Int64(s) / 60 }
        }
        return nil
    }

    func testAPhoneAtRestStopsWithAGoodGpsAndNotWithAWeakOne() {
        for sigma in [3.0, 5, 8, 12, 20, 40] {
            let t = (1...20).map { rest(sigma: sigma, seed: UInt64($0) * 7919) }
            let got = t.compactMap { $0 }
            print("CHECK rest, error \(sigma) m: stopped \(got.count) of 20 within 5 h, at \(got.sorted()) min")
            if sigma <= 3 { XCTAssertEqual(got.count, 20) }
            if sigma >= 20 { XCTAssertEqual(got.count, 0, "a weak GPS wanders more than 30 m: the day never stops by itself") }
        }
    }

    /// FINDING: a GPS that repeats one place while the skier skis is stillness to the watch.
    func testTodayAStuckGpsStopsASkiersDay() {
        var w = DayRec.IdleWatch(), stop: Int64?
        for s in 0..<4000 where stop == nil { if case .stop = w.feed(Int64(s) * 1000, 100, 100) { stop = Int64(s) } }
        XCTAssertEqual(stop, 3600)
    }

    /// No reading at all: the watch is fed only by readings, so nothing stops and nothing warns. The first reading after a long
    /// hole does not stop the day, near the same place too (it did, until 28.12.2026): two minutes of the hole count, and nothing of one of an hour or more.
    func testAHoleDoesNotStopTheDay() {
        var w = DayRec.IdleWatch()
        XCTAssertEqual(w.feed(0, 0, 0), .fine)
        XCTAssertEqual(w.feed(59 * min, 5, 5), .fine)
        for m in Int64(60)...116 { XCTAssertEqual(w.feed(m * min, 5, 5), m < 115 ? .fine : .warn(leftMs: (117 - m) * min)) }
        XCTAssertEqual(w.feed(117 * min, 5, 5), .stop(outside: false), "58 minutes after the hole")
        w.reset()
        XCTAssertEqual(w.feed(0, 0, 0), .fine)
        XCTAssertEqual(w.feed(61 * min, 5, 5), .fine)
        for m in Int64(62)...120 { XCTAssertEqual(w.feed(m * min, 5, 5), m < 119 ? .fine : .warn(leftMs: (121 - m) * min)) }
        XCTAssertEqual(w.feed(121 * min, 5, 5), .stop(outside: false), "an hour after the hole")
    }

    /// An old first reading (the recorder does not write one in its first minute) does not stop the day either.
    func testAnOldFirstReadingDoesNotStopTheDay() {
        var w = DayRec.IdleWatch()
        XCTAssertEqual(w.feed(start - 61 * min, 0, 0), .fine)
        XCTAssertEqual(w.feed(start, 3, 3), .fine)
    }

    /// One wild reading far away starts the hour again.
    func testASpikeStartsTheHourAgain() {
        var w = DayRec.IdleWatch()
        for m in 0..<59 { _ = w.feed(Int64(m) * min, 0, 0) }
        XCTAssertEqual(w.feed(59 * min, 500, 0), .fine)
        for m in Int64(60)..<118 { XCTAssertEqual(w.feed(m * min, 0, 0), .fine) }
        for m in Int64(118)..<120 { _ = w.feed(m * min, 0, 0) }
        XCTAssertEqual(w.feed(120 * min, 0, 0), .stop(outside: false))
    }

    // MARK: 4, weak and missing GPS

    /// A recording with no reading, closed or cut, is read back and is not lost.
    func testADayWithNoReading() throws {
        let store = try DayStore(dir: dir)
        var w: DayWriter? = try store.begin(header(start)); w = nil; _ = w
        let (e, day) = try XCTUnwrap(store.interrupted())
        XCTAssertEqual(day.points.count, 0)
        try store.resume(e, at: start + 10).close(day.header.start, reason: "crash_recovery")
        XCTAssertNil(store.interrupted()); XCTAssertEqual(store.days().count, 1)
    }

    /// Readings out of order, doubled, or older than the day's start do not break the reading back.
    func testReadingsOutOfOrder() throws {
        let store = try DayStore(dir: dir)
        let w = try store.begin(header(start))
        for i in [5, 3, 3, 9, -4000, 7] as [Int64] { w.append(.point(point(i))) }
        try w.close(start + 20_000, reason: "user")
        let day = try XCTUnwrap(DayJournal.read(Data(contentsOf: store.days()[0].url)))
        XCTAssertEqual(day.points.map { ($0.t - start) / 1000 }, [-4000, 3, 5, 7, 9]); XCTAssertTrue(day.closed)
    }

    // MARK: 5, the update from 1.3.2

    /// A week as 1.3.2 left it (six journals, the last one cut): every day is found, the journals are not
    /// touched by reading, and the cut one is offered.
    func testAWeekFromTheStoreVersion() throws {
        let store = try DayStore(dir: dir)
        let logs = Repo.root.appendingPathComponent("tools/fixtures/dayrec-logs")
        let names = ["full_day", "run_single_nobaro", "queue_and_hut", "signal_loss", "offpiste", "crash_resume"]
        var before: [URL: Data] = [:]
        for (i, n) in names.enumerated() {
            var day = try XCTUnwrap(DayJournal.read(Data(contentsOf: logs.appendingPathComponent(n + ".jsonl"))))
            let shift = Int64(i) * 86_400_000 + 1_798_000_000_000 - day.header.start
            day.header.start += shift
            for k in day.points.indices { day.points[k].t += shift }
            var d = bytes(day)
            if i < names.count - 1 { d.append(DayJournal.encode(.event(.init(.stop, t: day.points.last!.t + 1000, reason: "user")))) }
            let u = dir.appendingPathComponent("\(day.header.start).jsonl")
            try d.write(to: u); before[u] = d
        }
        XCTAssertEqual(store.days().count, 6)
        XCTAssertEqual(try XCTUnwrap(store.interrupted()).0.start, store.days().last!.start)
        for (u, d) in before { XCTAssertEqual(try Data(contentsOf: u), d) }
    }
}
