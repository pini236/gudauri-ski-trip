import XCTest
@testable import GudiDomain

final class NowRulesTests: XCTestCase {
    func testTagsHighFirstAndReportAfter() {
        let t = NowRules.tags(risk: [("Sadzele", "medium"), ("Kudebi", "high")], report: [:])
        XCTAssertEqual(t.map(\.lift), ["Kudebi", "Sadzele"])
        let r = NowRules.tags(risk: [("Sadzele", "medium"), ("Kudebi", "high")], report: ["Kudebi": false])
        XCTAssertEqual(r.map(\.lift), ["Sadzele", "Kudebi"])
        XCTAssertEqual(NowRules.why(r), .mixed)
        XCTAssertNil(NowRules.why([]))
    }
    func testDaysNeedFirstDayInForecast() {
        let f = (12...14).map { Day(2027, 1, $0)! }
        XCTAssertNil(NowRules.days(skiDays: [Day(2027, 1, 20)!], forecast: f, today: Day(2027, 1, 10)!))
        let c = NowRules.days(skiDays: [Day(2027, 1, 12)!, Day(2027, 1, 16)!], forecast: f, today: Day(2027, 1, 10)!)
        XCTAssertEqual(c?.count, 2)
        XCTAssertEqual(c?[1].opensOn, Day(2027, 1, 14))
    }
}
