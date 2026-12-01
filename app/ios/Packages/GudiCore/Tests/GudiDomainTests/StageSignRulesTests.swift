import XCTest
@testable import GudiDomain

final class StageSignRulesTests: XCTestCase {
    func testInsideStaysPut() { XCTAssertEqual(StageSignRules.left(x: 200, w: 100, width: 390), 114, accuracy: 1e-9) }
    func testRightEdgeClamped() { XCTAssertEqual(StageSignRules.left(x: 400, w: 100, width: 390), 278, accuracy: 1e-9) }
    func testLeftEdgeClamped() { XCTAssertEqual(StageSignRules.left(x: 10, w: 100, width: 390), 12, accuracy: 1e-9) }
    func testWiderThanScreenKeepsLeftMargin() { XCTAssertEqual(StageSignRules.left(x: 200, w: 500, width: 390), 12, accuracy: 1e-9) }
}
