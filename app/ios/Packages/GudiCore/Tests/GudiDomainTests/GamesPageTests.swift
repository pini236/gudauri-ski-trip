import XCTest
@testable import GudiDomain

/// The games page tile rule against the shared fixture `tools/fixtures/games-page-tiles.json`.
final class GamesPageTests: XCTestCase {
    func testTileRule() throws {
        let f = try RulesFixture.load("games-page-tiles.json")
        XCTAssertEqual(GamesPage.defaultOrder, f["defaultOrder"] as! [String])
        for c in RulesFixture.objs(f["cases"]) {
            let e = c["expect"] as! [String: Any]
            let l = GamesPage.layout(lang: c["lang"] as! String, last: RulesFixture.optStr(c["last"]),
                                     played: c["played"] as! [String], fontScale: RulesFixture.num(c["fontScale"]))
            let name = "\(c["lang"]!) \(c["last"] ?? "nil") \(c["fontScale"]!)"
            XCTAssertEqual(l.count, RulesFixture.int(e["count"]), name)
            XCTAssertEqual(l.card, e["card"] as! String, name)
            XCTAssertEqual(l.grid, e["grid"] as! [String], name)
            XCTAssertEqual(l.columns, RulesFixture.int(e["columns"]), name)
            XCTAssertEqual(l.wideTail, RulesFixture.optStr(e["wideTail"]), name)
            XCTAssertEqual(l.newStamp, e["newStamp"] as! [String], name)
        }
    }
}
