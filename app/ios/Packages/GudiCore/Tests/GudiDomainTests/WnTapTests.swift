import XCTest
import GudiData
@testable import GudiDomain

/// A tap between an approximate line and a real run (decision 110), the same cases as Android's `WnTapTest`: the real run wins
/// unless the approximate line is strictly nearer, and a station nearer than the line wins too.
final class WnTapTests: XCTestCase {
    private let r = 28.0
    // a real run and an approximate line side by side in one corridor, 30 points apart (Tatra 2 and Tatra 3)
    private let real = [StagePick.Line(key: "Tatra_2", xy: [100, 0, 100, 400], seen: nil)]
    private let approx: [[(Double, Double)?]] = [[(130, 0), (130, 400)]]

    private func wins(_ x: Double, _ y: Double, station: Double? = nil) -> Bool {
        WnRules.approxWins(approx: WnRules.approxHit(approx, x: x, y: y, radius: r)?.d,
                           run: StagePick.nearestHit(real, x: x, y: y, radius: r)?.d, station: station)
    }

    func testATapOnTheRealRunChoosesTheRealRun() { XCTAssertFalse(wins(102, 200)) }
    func testATapNearerTheRealRunChoosesTheRealRun() { XCTAssertFalse(wins(112, 200)) }
    func testATapOnTheApproximateLineAwayFromRealRunsOpensIt() { XCTAssertTrue(wins(129, 200)) }
    func testATapOnTheApproximateLineAloneOpensIt() {
        XCTAssertTrue(WnRules.approxWins(approx: WnRules.approxHit(approx, x: 140, y: 50)?.d, run: nil, station: nil))
    }
    func testAnEqualDistanceGoesToTheRealRun() { XCTAssertFalse(wins(115, 200)) }
    func testAStationNearerThanTheLineWins() { XCTAssertFalse(wins(129, 200, station: 0.5)) }
    func testAStationFartherThanTheLineLoses() { XCTAssertTrue(wins(129, 200, station: 20)) }
    func testAStationAtTheSameDistanceWins() { XCTAssertFalse(WnRules.approxWins(approx: 10, run: nil, station: 10)) }
    func testNothingNearIsNoApproximateTap() { XCTAssertFalse(WnRules.approxWins(approx: nil, run: 5, station: nil)) }
    func testAHiddenPointBreaksTheLine() {
        // the middle point is hidden: no segment crosses y 200, so a tap there finds nothing within 28
        let broken: [[(Double, Double)?]] = [[(130, 0), (130, 150), nil, (130, 260), (130, 400)]]
        XCTAssertNil(WnRules.approxHit(broken, x: 130, y: 205))
        XCTAssertEqual(WnRules.approxHit(broken, x: 131, y: 100)?.index, 0)
    }
    func testTheNearerOfTwoApproximateLines() {
        let two: [[(Double, Double)?]] = [[(0, 0), (0, 100)], [(20, 0), (20, 100)]]
        XCTAssertEqual(WnRules.approxHit(two, x: 14, y: 50)?.index, 1)
    }
}

/// The discovery card (WN2) and the before-you-go card (WN7) read only what the data file publishes.
final class WnChromeTests: XCTestCase {
    private func site(_ name: String) throws -> Data { try Data(contentsOf: Repo.root.appendingPathComponent("site/data/\(name)")) }
    private func data() throws -> WhatsNew.Data { try XCTUnwrap(WhatsNew.parse(try site("whats-new.json"), try site("new-routes.json"))) }

    func testDiscoveryTiles() throws {
        let d = try WnRules.discovery(data())
        XCTAssertEqual(d.runs, ["Tatra 3", "Kobi 3"])
        XCTAssertEqual(d.lifts, 3)
        XCTAssertEqual(d.liftItems, ["tbars", "carpet"])
        XCTAssertTrue(d.night)
        XCTAssertEqual(d.snowNewKm, 7.5)
    }
    func testBeforeYouGoValues() throws {
        let b = try XCTUnwrap(WnRules.before(data()))
        XCTAssertEqual(WnRules.dayMonth(b.opening), "20.12")
        XCTAssertEqual(b.extra["insuranceGel"], 30000)
        XCTAssertEqual(b.extra["fastTrack"], 1)
        XCTAssertEqual(b.extra["cams"], 4)
    }
    func testSeasonPill() throws { XCTAssertEqual(try data().seasonShort, "26/27") }
    func testDayMonthRejectsOtherShapes() {
        XCTAssertNil(WnRules.dayMonth("20.12.2026"))
        XCTAssertNil(WnRules.dayMonth(nil))
        XCTAssertEqual(WnRules.dayMonth("2027-01-05"), "5.1")
    }
    func testKm() { XCTAssertEqual(WnRules.km(7.5), "7.5"); XCTAssertEqual(WnRules.km(12), "12") }
}
