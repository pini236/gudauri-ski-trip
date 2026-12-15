import XCTest
@testable import GudiDomain

/// C-1 by numbers: a stop's item measured on the screen against the band it is framed into (390 wide, band 100 to 574).
final class WnFrameCheckTests: XCTestCase {
    private func m(_ p: [(Double, Double)], max: Bool = false) -> WnFrameCheck.Result? {
        WnFrameCheck.measure(p.map { (x: $0.0, y: $0.1) }, width: 390, top: 100, bottom: 574, atMaxZoom: max)
    }

    func testCentredAndCloseIsOk() {
        let r = m([(120, 300), (270, 380)])
        XCTAssertEqual(r?.ok, true)
        XCTAssertEqual(r!.dx, 0, accuracy: 0.01)
        XCTAssertEqual(r!.dy, 0, accuracy: 0.01)
    }
    /// Android's stop 1: the carpet left at the cover's distance is a dot, not framed.
    func testATinyItemFailsUnlessTheStageIsAtItsClosest() {
        XCTAssertEqual(m([(190, 330), (200, 340)])?.ok, false)
        XCTAssertEqual(m([(190, 330), (200, 340)], max: true)?.ok, true)
    }
    func testOffCentreFails() { XCTAssertEqual(m([(260, 300), (370, 380)])?.ok, false) }
    func testCutByTheShelfFails() {
        let r = m([(120, 300), (270, 640)])
        XCTAssertEqual(r?.inside, false)
        XCTAssertEqual(r?.ok, false)
    }
    func testUnprojectedPointsAreLeftOut() {
        XCTAssertNil(m([(.nan, 1), (2, .infinity)]))
        XCTAssertEqual(m([(120, 300), (.nan, 0), (270, 380)])?.n, 2)
    }
    func testLine() {
        XCTAssertEqual(WnFrameCheck.line(stop: 1, id: "carpet", stage: "live", m([(120, 297), (270, 377)])),
                       "stop 1 carpet live dx +0.00 dy +0.00 span 0.38 in 1 n 2 OK")
    }

    // I-W7: the shape check is free of rotation, scale and squash, and catches a moved feature
    func testShapeAffineIsFree() {
        let d: [(x: Double, y: Double)] = [(0, 0), (100, 0), (100, 200), (0, 200), (50, 80)]
        let s: [(x: Double, y: Double)?] = d.map { (x: 10 + 0.8 * $0.x - 0.3 * $0.y, y: 400 + 0.3 * $0.x + 0.5 * $0.y) }
        XCTAssertLessThan(WnFrameCheck.shape(data: d, screen: s)!, 1e-9)
    }
    func testShapeCatchesAMovedPoint() {
        let d: [(x: Double, y: Double)] = [(0, 0), (100, 0), (100, 200), (0, 200), (50, 80)]
        var s: [(x: Double, y: Double)?] = d.map { (x: $0.x, y: $0.y) }
        s[4] = (x: 50 + 60, y: 80)
        XCTAssertGreaterThan(WnFrameCheck.shape(data: d, screen: s)!, WnFrameCheck.shapeSlack)
    }
    func testShapeNeedsFourPoints() {
        XCTAssertNil(WnFrameCheck.shape(data: [(0, 0), (1, 1), (2, 0)], screen: [(x: 0, y: 0), (x: 1, y: 1), (x: 2, y: 0)]))
    }
}
