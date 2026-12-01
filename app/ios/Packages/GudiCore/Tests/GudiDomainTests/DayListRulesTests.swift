import XCTest
@testable import GudiDomain

final class DayListRulesTests: XCTestCase {
    func testJunkDaysAreHiddenAndUnknownOnesShown() throws {
        let p = try RulesFixture.load("dayrec-params.json")
        let minDrop = RulesFixture.num((p["segments"] as! [String: Any])["min_descent_drop_m"])
        XCTAssertEqual(KeepRules.minDropM, minDrop)
        XCTAssertFalse(DayListRules.listed(descents: 0, dropM: 0))
        XCTAssertFalse(DayListRules.listed(descents: 1, dropM: minDrop - 1))
        XCTAssertTrue(DayListRules.listed(descents: 1, dropM: minDrop))
        XCTAssertTrue(DayListRules.listed(descents: nil, dropM: nil))
    }

    func testRecordTagWinsOverCut() {
        XCTAssertEqual(DayListRules.tag(isRecordDay: true, cut: true), .record)
        XCTAssertEqual(DayListRules.tag(isRecordDay: false, cut: true), .cut)
    }
}
