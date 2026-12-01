import XCTest
@testable import GudiData

final class OnMountainTests: XCTestCase {
    func testWithoutPointsThePictureIsCentredAtTheCoveringScale() {
        let p = OnMountain.place(vw: 390, vh: 844, projected: [], w: 300, h: 300, pad: 10, area: 300)
        XCTAssertEqual(p.k, 300.0 / 390.0, accuracy: 1e-5)
        XCTAssertEqual(p.ox, 0, accuracy: 1e-4)
        XCTAssertEqual(p.oy, (300 - 844 * p.k) / 2, accuracy: 1e-3)
    }
    func testTheDayIsCentredAndNeverZoomedPastTheLimit() {
        let p = OnMountain.place(vw: 390, vh: 844, projected: [[200, 400, 210, 410]], w: 300, h: 300, pad: 10, area: 300)
        XCTAssertEqual(p.k, 300.0 / 390.0 * 2.6, accuracy: 1e-4)
        XCTAssertLessThanOrEqual(p.ox, 0); XCTAssertLessThanOrEqual(p.oy, 0)
    }
    func testNaNPointsAreSkipped() {
        let p = OnMountain.place(vw: 390, vh: 844, projected: [[.nan, .nan]], w: 300, h: 300, pad: 10, area: 300)
        XCTAssertEqual(p.k, 300.0 / 390.0, accuracy: 1e-5)
    }
}
