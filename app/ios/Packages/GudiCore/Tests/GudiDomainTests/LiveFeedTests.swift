import XCTest
@testable import GudiDomain

final class LiveFeedTests: XCTestCase {
    func ev(_ t: Int64, _ a: String, lift: String? = nil) -> DayRec.Live.Change { .init(t: t, act: a, lift: lift, runs: nil) }

    func testFixtureCases() throws {
        let f = try RulesFixture.load("live-feed.json")
        for c in RulesFixture.objs(f["cases"]) {
            let evs = RulesFixture.objs(c["events"]).map { e in
                DayRec.Live.Change(t: Int64(RulesFixture.int(e["t"])), act: e["act"] as! String, lift: RulesFixture.optStr(e["lift"]), runs: nil) }
            let feed = DayRec.Feed.from(.init(events: evs, maxKmh: nil, falls: [], autostop: nil))
            let now = Int64(RulesFixture.int(c["now"]))
            XCTAssertEqual(feed.stage(now: now, nearLift: c["near"] as! Bool).rawValue, c["stage"] as? String, "\(c)")
            XCTAssertEqual(feed.breakMinutes(now: now), RulesFixture.optInt(c["break_min"]), "\(c)")
        }
    }

    func testSameActKeepsSince() {
        let f = DayRec.Feed.from(.init(events: [ev(0, "ski"), ev(5000, "stand"), ev(9000, "stand", lift: "x")], maxKmh: nil, falls: [], autostop: nil))
        XCTAssertEqual(f.since, 5000); XCTAssertEqual(f.before, "ski"); XCTAssertEqual(f.lift, "x")
    }

    func testStopWarnRoundsUp() {
        XCTAssertEqual(DayRec.Feed.stopWarnMinutes(leftMs: 120_000), 2)
        XCTAssertEqual(DayRec.Feed.stopWarnMinutes(leftMs: 60_001), 2)
        XCTAssertEqual(DayRec.IdleWatch.insideMs - DayRec.IdleWatch.warnMs, 58 * 60_000)
    }
}
