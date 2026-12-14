import XCTest
import GudiData
@testable import GudiDomain

/// The "new this season" tour (round 5): the order, one stop's timeline, the count-up, the story bar and the card parts, on the
/// real site files where the data matters.
final class WnTourTests: XCTestCase {
    private func site(_ name: String) throws -> Data { try Data(contentsOf: Repo.root.appendingPathComponent("site/data/\(name)")) }
    private func data() throws -> WhatsNew.Data { try XCTUnwrap(WhatsNew.parse(try site("whats-new.json"), try site("new-routes.json"))) }

    func testOrderIsMountainOrderWithKobiLast() {
        XCTAssertEqual(WnTour.order, ["carpet", "tbars", "tatra-3", "night", "snow", "kobi-3"])
        XCTAssertEqual(WnTour.order.last, "kobi-3")
    }

    func testStopsAreTheSixAnnouncedItems() throws { XCTAssertEqual(WnTour.stops(try data()), WnTour.order) }

    func testBezierEnds() {
        XCTAssertEqual(WnTour.drawEase(0), 0); XCTAssertEqual(WnTour.drawEase(1), 1)
        XCTAssertEqual(WnTour.drawEase(0.5), 0.873, accuracy: 0.01)
        XCTAssertGreaterThan(WnTour.popEase(0.7), 1)
    }

    func testOneStopTimeline() {
        let a = WnTour.frame(0.45)
        XCTAssertGreaterThan(a.line, 0.5); XCTAssertLessThan(a.line, 1); XCTAssertEqual(a.stars, [0]); XCTAssertEqual(a.hold, 0)
        XCTAssertEqual(WnTour.drawS, 1.2); XCTAssertEqual(WnTour.holdS, 5.0); XCTAssertEqual(WnTour.starAt, WnTour.drawS)
        XCTAssertEqual(WnTour.holdAt, WnTour.starAt + WnTour.starS, accuracy: 1e-9)
        let b = WnTour.frame(1.3, stars: 2)
        XCTAssertEqual(b.line, 1); XCTAssertEqual(b.count, 1); XCTAssertGreaterThan(b.stars[0], 0); XCTAssertEqual(b.stars[1], 0)
        let c = WnTour.frame(WnTour.holdAt + WnTour.holdS / 2)
        XCTAssertEqual(c.hold, 0.5, accuracy: 1e-9); XCTAssertFalse(c.done)
        XCTAssertTrue(WnTour.frame(WnTour.stopS).done)
        XCTAssertEqual(WnTour.frame(-1).line, 0)
    }

    func testManualDrawsInHalfASecondWithNoCountOrHold() {
        let f = WnTour.frame(0.5, manual: true)
        XCTAssertEqual(f.line, 1); XCTAssertEqual(f.count, 1); XCTAssertEqual(f.hold, 0); XCTAssertFalse(WnTour.frame(99, manual: true).done)
    }

    func testCountUp() {
        XCTAssertEqual(WnTour.count("3.0", 0), "0.0")
        XCTAssertEqual(WnTour.count("3.0", 0.5), "1.5")
        XCTAssertEqual(WnTour.count("7.5", 1), "7.5")
        XCTAssertEqual(WnTour.count("200", 0.55), "110")
        XCTAssertEqual(WnTour.count("800", 0.3), "200")
        XCTAssertEqual(WnTour.count("26/27", 0.2), "26/27")
    }

    func testStoryBar() {
        XCTAssertEqual(WnTour.segments(stop: 0, fill: 0), Array(repeating: .coming, count: 6))
        let s = WnTour.segments(stop: 3, fill: 0.4)
        XCTAssertEqual(s[0], .seen); XCTAssertEqual(s[1], .seen); XCTAssertEqual(s[2], .current(0.4)); XCTAssertEqual(s[5], .coming)
        XCTAssertEqual(WnTour.segments(stop: 7, fill: 0), Array(repeating: .seen, count: 6))
    }

    func testCardParts() throws {
        let d = try data()
        XCTAssertEqual(WnTour.liftRows(d, try XCTUnwrap(d.item("tbars"))), [.init(value: "600", unit: .m, name: "Tatra"), .init(value: "800", unit: .m, name: "Snow Park")])
        let snow = try XCTUnwrap(d.item("snow"))
        XCTAssertEqual(WnTour.snowRows(snow), [.init(value: "7.5", unit: .km, name: nil), .init(value: "75", unit: .guns, name: nil)])
        XCTAssertEqual(WnTour.snowFamilies(snow), ["Soliko", "Kikilo"])
        let s = WnTour.sum(d)
        XCTAssertEqual(s.runs, 2); XCTAssertEqual(s.lifts, 3)
    }

    func testTitleSize() {
        XCTAssertEqual(WnTour.titleSize(width17: 116), 17)
        XCTAssertEqual(WnTour.titleSize(width17: 117), 14)
    }
}
