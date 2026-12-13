import XCTest
@testable import GudiDomain
import GudiData

/// L-3 (decision 109): the chosen lift's numbers, its stations by height, and which runs and lifts hand over to the live model.
final class LiftFocusTests: XCTestCase {
    func testQuietComesWithTheLift() {
        XCTAssertEqual(LiftFocus.rest(on: 0), 1, accuracy: 1e-9)
        XCTAssertEqual(LiftFocus.rest(on: 1), LiftFocus.quiet, accuracy: 1e-9)
        XCTAssertEqual(LiftFocus.rest(on: 0.5), 0.7, accuracy: 1e-9)
        XCTAssertEqual(LiftFocus.rest(on: 3), LiftFocus.quiet, accuracy: 1e-9)
    }

    func testTheLookIsTheBoards() {
        XCTAssertEqual(LiftFocus.haloWidth, 20); XCTAssertEqual(LiftFocus.caseWidth, 9); XCTAssertEqual(LiftFocus.lineWidth, 4.5)
        XCTAssertEqual(LiftFocus.bottomRing, 7); XCTAssertEqual(LiftFocus.topDot, 8)
        XCTAssertEqual(LiftFocus.free, 0.54)
    }

    func testEndsAreOrderedByHeight() {
        let up: [(x: Double, y: Double)] = [(0, 0), (0, 500), (0, 1000)]
        let e = LiftFocus.ends(up) { 3000 - $0.y }
        XCTAssertEqual(e?.bottom.y, 1000); XCTAssertEqual(e?.top.y, 0)
        let f = LiftFocus.ends(up) { 2000 + $0.y }
        XCTAssertEqual(f?.bottom.y, 0); XCTAssertEqual(f?.top.y, 1000)
        XCTAssertNil(LiftFocus.ends([(x: 0.0, y: 0.0)]) { _ in 0 })
    }

    /// On the site's data: only Kobi (run and lift) and Truso are beyond the ridge.
    func testBeyondTheRidgeOnTheRealData() throws {
        let runs = Map3DSceneTests.runs
        let lifts = Set(runs.lifts.filter { LiftFocus.beyondRidge(lat: $0.lat) }.map(\.name))
        XCTAssertEqual(lifts, ["Kobi", "Truso"])
        let pistes = Set(runs.pistes.filter { LiftFocus.beyondRidge(lat: $0.lat) }.map(\.key))
        XCTAssertEqual(pistes, ["Kobi"])
    }
}
