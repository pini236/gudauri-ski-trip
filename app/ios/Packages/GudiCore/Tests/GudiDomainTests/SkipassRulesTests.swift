import XCTest
@testable import GudiDomain

final class SkipassRulesTests: XCTestCase {
    private func prices() throws -> Prices {
        let file = try Data(contentsOf: Repo.root.appendingPathComponent("site/data/prices.json"))
        return try XCTUnwrap(Prices.parse(file))
    }

    func testAnswerStates() throws {
        let p = try prices()
        let today = Day(2026, 12, 1)!
        guard case .price(let total, _) = SkipassRules.answer(p, today: today, days: 4, child: false) else { return XCTFail() }
        XCTAssertEqual(total, p.price(days: 4, child: false)?.total)
        XCTAssertEqual(SkipassRules.answer(p, today: today, days: 15, child: false), .tooLong)
        XCTAssertEqual(SkipassRules.answer(p, today: p.until.plus(days: 1), days: 4, child: false), .noInfo)
        XCTAssertEqual(SkipassRules.answer(nil, today: today, days: 4, child: false), .noInfo)
    }

    func testStartDaysAndTiles() throws {
        XCTAssertEqual(SkipassRules.startDays(tripDays: 4).days, 4)
        XCTAssertTrue(SkipassRules.startDays(tripDays: 4).fromTrip)
        XCTAssertEqual(SkipassRules.startDays(tripDays: 20).days, 1)
        XCTAssertFalse(SkipassRules.startDays(tripDays: nil).fromTrip)
        let t = SkipassRules.tiles(try prices(), child: false)
        XCTAssertEqual(t.count, 14)
        XCTAssertEqual(t.filter(\.dot).map(\.days), [7, 10])
    }

    func testSavingAndFit() throws {
        let p = try prices()
        let q = try XCTUnwrap(p.price(days: 4, child: false))
        let s = SkipassRules.saving(p, days: 4, child: false, total: q.total)
        XCTAssertEqual(s, p.daily(child: false)! * 4 - q.total)
        XCTAssertNil(SkipassRules.saving(p, days: 1, child: false, total: p.daily(child: false)!))
        XCTAssertEqual(SkipassRules.fit(sheetHeight: 0, screenHeight: 844), 1)
        XCTAssertEqual(SkipassRules.fit(sheetHeight: 700, screenHeight: 844), 0.45)
        XCTAssertEqual(SkipassRules.fit(sheetHeight: 300, screenHeight: 844), 1)
    }

    func testOfficeLinks() {
        XCTAssertTrue(SkipassRules.officeNavURL.hasPrefix("https://maps.apple.com/?daddr=42.470828,44.487555"))
        XCTAssertNotNil(URL(string: SkipassRules.officeNavURL))
    }
}
