import XCTest
@testable import GudiDomain

/// Boards DT1 to DT5: the rows of the day timeline, the cafe rule and the "where the day went" parts. The same cases as
/// Android's DayTimelineTest.
final class DayTimelineTests: XCTestCase {
    typealias R = DayRec.DayTimelineRules
    private let min: Int64 = 60_000
    private func rows(_ items: [DayRec.DayModel.Item], _ lifts: [R.LiftIn]) -> [R.Row] {
        R.rows(items: items, lifts: lifts, stopsOf: { _ in 0 }, topAt: nil, gapOf: { _ in nil }, kindOf: { _, l in .bench(atopLift: l) })
    }

    func testAQueueBeforeALiftJoinsItAndMovesItsTime() {
        let r = rows([.queue(t0: 1_000 * min, minutes: 3, lift: "Kobi")], [R.LiftIn(t0: 1_004 * min, name: "Kobi", kind: "gondola", minutes: 6, riseM: 544)])
        XCTAssertEqual(r.count, 1)
        guard case .lift(let t0, let name, _, _, _, let q) = r[0] else { return XCTFail("not a lift") }
        XCTAssertEqual(t0, 1_000 * min); XCTAssertEqual(q, 3); XCTAssertEqual(name, "Kobi")
    }

    func testAFarQueueStaysItsOwnRow() {
        let r = rows([.queue(t0: 1_000 * min, minutes: 4, lift: nil)], [R.LiftIn(t0: 1_030 * min, name: "Kobi", kind: nil, minutes: 6, riseM: nil)])
        XCTAssertEqual(r.count, 2)
        guard case .queue = r[0], case .lift = r[1] else { return XCTFail("wrong rows") }
    }

    func testOnlyALongBreakIsARowAndItNamesTheLiftBeforeIt() {
        let r = rows([.rest(t0: 2_000 * min, minutes: 12, long: false), .rest(t0: 2_100 * min, minutes: 35, long: true)],
                     [R.LiftIn(t0: 2_050 * min, name: "Kobi", kind: nil, minutes: 5, riseM: nil)])
        XCTAssertEqual(r.count, 2)
        guard case .rest(_, _, let kind) = r[1] else { return XCTFail("not a break") }
        XCTAssertEqual(kind, .bench(atopLift: "Kobi"))
    }

    func testTheBreakIsACafeOnlyWithANamedPlaceInside250m() {
        let near = (kind: "cafe", name: Optional("Ice Bar"), lat: 42.4924, lon: 44.4943)
        let far = (kind: "cafe", name: Optional("Far"), lat: 42.50, lon: 44.50)
        let unnamed = (kind: "food", name: String?.none, lat: 42.4924, lon: 44.4943)
        XCTAssertEqual(R.breakKind(lat: 42.492372, lon: 44.494273, places: [far, unnamed, near], afterLift: "Kobi"), .cafe("Ice Bar"))
        XCTAssertEqual(R.breakKind(lat: 42.492372, lon: 44.494273, places: [far, unnamed], afterLift: "Kobi"), .bench(atopLift: "Kobi"))
        XCTAssertEqual(R.breakKind(lat: nil, lon: nil, places: [near], afterLift: nil), .bench(atopLift: nil))
    }

    func testARestaurantGetsTheFork() {
        let k = R.breakKind(lat: 42.0, lon: 44.0, places: [(kind: "food", name: "Gradus", lat: 42.0005, lon: 44.0)], afterLift: nil)
        XCTAssertEqual(k, .food("Gradus"))
    }

    func testTheDayPartsAddUpAndNeverGoNegative() {
        let w = R.where(totalS: 3600, skiS: 1200, liftS: 900, queueS: 300)
        XCTAssertEqual(w.rest, 1200, accuracy: 1e-9); XCTAssertEqual(w.total, 3600, accuracy: 1e-9)
        let over = R.where(totalS: 1000, skiS: 800, liftS: 800, queueS: 400)
        XCTAssertEqual(over.rest, 0, accuracy: 1e-9); XCTAssertEqual(over.total, 1000, accuracy: 1e-6)
    }

    func testHoursHaveOneDecimal() {
        XCTAssertEqual(R.hours(startMs: 0, endMs: 3 * 3_600_000 + 30 * min), "3.5")
        XCTAssertEqual(R.hours(startMs: 10, endMs: 0), "0.0")
    }

    func testTheStripTakesTheMeanBandPerBinAndFillsGaps() {
        let t: [Int64] = [0, 10, 20, 90], band = [0, 2, 4, 4]
        XCTAssertEqual(R.strip(t: t, band: band, t0: 0, t1: 100, bins: 4), [2, 2, 2, 4])
        XCTAssertEqual(R.strip(t: t, band: band, t0: 200, t1: 300, bins: 4), [])
    }

    func testGridLinesAreOnlyTheOnesInsideTheDaysHeights() {
        XCTAssertEqual(R.gridLines(lo: 2100, hi: 3100), [2200, 2600, 3000])
        XCTAssertEqual(R.gridLines(lo: 2300, hi: 2900), [2600])
        XCTAssertEqual(R.gridLines(lo: 2300, hi: 2500), [])
    }

    func testATapOnTheStripIsATimeInsideTheDay() {
        XCTAssertEqual(R.tapTime(x: 50, w: 100, t0: 0, t1: 1000), 500)
        XCTAssertEqual(R.tapTime(x: 400, w: 100, t0: 0, t1: 1000), 1000)
        XCTAssertEqual(R.tapTime(x: -5, w: 100, t0: 0, t1: 1000), 0)
    }

    func testTheWindowRunsFromTheFirstVisibleRowToTheNextOneAndIsNeverInvisible() {
        var w = R.window(visible: [100, 200, 300], next: 400, t0: 0, t1: 1000)
        XCTAssertEqual(w?.0, 100); XCTAssertEqual(w?.1, 400)
        w = R.window(visible: [100, 200], next: nil, t0: 0, t1: 1000)
        XCTAssertEqual(w?.0, 100); XCTAssertEqual(w?.1, 1000)
        w = R.window(visible: [100], next: 101, t0: 0, t1: 1000)
        XCTAssertEqual(w?.0, 100); XCTAssertEqual(w?.1, 130)
        XCTAssertNil(R.window(visible: [], next: nil, t0: 0, t1: 1000))
    }

    func testATapScrollsToTheFirstRowAtOrAfterThatTime() {
        let times: [Int64?] = [nil, nil, nil, nil, 100, 200, nil, 300]
        XCTAssertEqual(R.scrollTarget(times: times, t: 150), 5)
        XCTAssertEqual(R.scrollTarget(times: times, t: 250), 7)
        XCTAssertEqual(R.scrollTarget(times: times, t: 999), 7)
        XCTAssertNil(R.scrollTarget(times: [nil, nil], t: 5))
    }

    func testAMinuteGapIsNamedOnlyBetween30And90Seconds() {
        XCTAssertEqual(R.minuteGap(lines: [[0, 10_000], [50_000, 60_000]], t0: 0, t1: 100_000), 10_000)
        XCTAssertNil(R.minuteGap(lines: [[0, 10_000], [20_000, 30_000]], t0: 0, t1: 100_000))
        XCTAssertNil(R.minuteGap(lines: [[0, 10_000], [200_000, 210_000]], t0: 0, t1: 300_000))
    }
}
