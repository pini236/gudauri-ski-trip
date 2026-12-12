import XCTest
@testable import GudiDomain

final class CardNavTests: XCTestCase {
    func testAxisIsDecidedByTheLargerMovement() {
        XCTAssertEqual(CardNav.axis(dx: 3, dy: 4, slop: 8), .none)
        XCTAssertEqual(CardNav.axis(dx: 20, dy: 9, slop: 8), .horizontal)
        XCTAssertEqual(CardNav.axis(dx: 9, dy: -20, slop: 8), .vertical)
        XCTAssertEqual(CardNav.axis(dx: 12, dy: 12, slop: 8), .horizontal)
    }

    func testNeighbourStopsAtTheEnds() {
        let o = ["a", "b", "c"]
        XCTAssertEqual(CardNav.neighbour(o, key: "b", step: 1), "c")
        XCTAssertEqual(CardNav.neighbour(o, key: "b", step: -1), "a")
        XCTAssertNil(CardNav.neighbour(o, key: "c", step: 1))
        XCTAssertNil(CardNav.neighbour(o, key: "a", step: -1))
        XCTAssertNil(CardNav.neighbour(o, key: "x", step: 1))
    }

    func testDotsWindow() {
        XCTAssertEqual(CardNav.window(count: 4, at: 2), 0..<4)
        XCTAssertEqual(CardNav.window(count: 30, at: 0), 0..<7)
        XCTAssertEqual(CardNav.window(count: 30, at: 15), 12..<19)
        XCTAssertEqual(CardNav.window(count: 30, at: 29), 23..<30)
    }
}
