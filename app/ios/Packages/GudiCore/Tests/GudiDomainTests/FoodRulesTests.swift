import XCTest
@testable import GudiDomain

final class FoodRulesTests: XCTestCase {
    private var root: URL {
        var u = URL(fileURLWithPath: #filePath)
        while !FileManager.default.fileExists(atPath: u.appendingPathComponent("tools/fixtures/food.json").path) { u.deleteLastPathComponent() }
        return u
    }
    private func fixture() throws -> [String: Any] {
        try JSONSerialization.jsonObject(with: Data(contentsOf: root.appendingPathComponent("tools/fixtures/food.json"))) as! [String: Any]
    }
    private let json = """
    {"schema":1,"stations":[
      {"id":"gb","ll":[42.47,44.49],"ends":[{"liftId":2,"end":"bottom"},{"liftId":1,"end":"bottom"}],"info":"some","places":[{"p":"a","d":58},{"p":"b","d":77}]},
      {"id":"gt","ll":[42.48,44.5],"ends":[{"liftId":1,"end":"top"}],"info":"some","places":[{"p":"c","d":40}]},
      {"id":"cb","ll":[42.49,44.5],"ends":[{"liftId":2,"end":"bottom"}],"info":"some","places":[{"p":"e","d":40}]}],
     "places":[
      {"id":"a","kind":"food","name":"Dunkin","ll":[42.47,44.49]},
      {"id":"a2","kind":"food","name":"Dunkin","ll":[42.47,44.49]},
      {"id":"b","kind":"cafe","name":"Cafe","ll":[42.47,44.49]},
      {"id":"c","kind":"food","name":"Top","ll":[42.48,44.5],"seasonal":true},
      {"id":"d","kind":"cafe","name":"Run","ll":[42.48,44.5],"slope":true,"liftId":1},
      {"id":"e","kind":"cafe","name":"Carpet","ll":[42.49,44.5]},
      {"id":"w","kind":"wc","name":"WC","ll":[42.48,44.5]}]}
    """
    private func names(_ id: String) -> String? { id == "1" ? "Goodaura" : nil }   // lift 2 is an unnamed carpet

    func testListOrderAndNames() throws {
        let p = try XCTUnwrap(Places.parse(Data(json.utf8)))
        let r = FoodRules.items(p, liftName: names, inVillage: { $0.id == "a" || $0.id == "b" }, height: { $0.id == "c" ? 2500 : 2000 })
        XCTAssertEqual(r.count, 5)                      // Dunkin once, the WC out
        XCTAssertEqual(r[0].place.id, "a"); XCTAssertEqual(r[1].place.id, "b")
        XCTAssertEqual(r[0].where, .fromLift(metres: 60, lift: "Goodaura"))
        XCTAssertEqual(r[2].place.id, "c")             // the mountain, highest first
        XCTAssertEqual(r[2].where, .nearTop(lift: "Goodaura"))
        let byId = Dictionary(uniqueKeysWithValues: r.map { ($0.place.id, $0) })
        XCTAssertEqual(byId["d"]?.where, .onRun(lift: "Goodaura"))
        // an unnamed lift is never the name: the station with only the carpet says "near the bottom station" alone
        XCTAssertEqual(byId["e"]?.where, .nearBottom(lift: ""))
        // a village place at a station with no named lift says nothing
        let v = FoodRules.items(p, liftName: { _ in nil }, inVillage: { $0.id == "b" }, height: { _ in 0 })
        XCTAssertEqual(v.first { $0.place.id == "b" }?.where, FoodWhere.none)
    }

    func testSheetAndPinsAndPillFromTheFixture() throws {
        let f = try fixture()
        for c in f["settle"] as! [[String: Double]] { XCTAssertEqual(FoodMap.settle(c["h"]!, vUp: c["vUp"]!), c["to"]!) }
        for c in f["pinShown"] as! [[String: Any]] {
            XCTAssertEqual(FoodMap.pinShown(x: (c["x"] as! NSNumber).doubleValue, y: (c["y"] as! NSNumber).doubleValue, width: (c["w"] as! NSNumber).doubleValue,
                topLimit: (c["top"] as! NSNumber).doubleValue, sheetTop: (c["sheet"] as! NSNumber).doubleValue, gap: (c["gap"] as! NSNumber).doubleValue,
                radius: (c["r"] as! NSNumber).doubleValue), c["shown"] as! Bool)
        }
        for c in f["meetPill"] as! [[String: Any]] { XCTAssertEqual(FoodMap.meetPillShown(groups: c["groups"] as! Int, canMeet: c["canMeet"] as! Bool), c["shown"] as! Bool) }
        XCTAssertTrue(FoodMap.pinShown(x: .nan, y: 0, width: 1, topLimit: 0, sheetTop: 1, gap: 0) == false)
    }

    /// The real files: 25 places, 16 in the painted village, 9 on the mountain (the same split Android's test pins).
    func testTheRealFilesSplitTheVillageAndTheMountain() throws {
        let places = try XCTUnwrap(Places.parse(Data(contentsOf: root.appendingPathComponent("site/data/places.json"))))
        let vj = try JSONSerialization.jsonObject(with: Data(contentsOf: root.appendingPathComponent("app/android/app/src/main/assets/redesign/village/village.json"))) as! [String: Any]
        let v = vj["village"] as! [String: Any], proj = v["proj"] as! [String: Any]
        var o = proj; o["W"] = v["W"]; o["H"] = v["H"]
        let frame = try XCTUnwrap(VillageFrame.parse(JSONSerialization.data(withJSONObject: o)))
        let r = FoodRules.items(places, liftName: { _ in nil }, inVillage: { frame.contains(lat: $0.lat, lon: $0.lon) }, height: { _ in 0 })
        let want = (try fixture())["village"] as! [String: Int]
        XCTAssertEqual(r.count, want["places"]); XCTAssertEqual(r.filter(\.inVillage).count, want["inVillage"]); XCTAssertEqual(r.filter { !$0.inVillage }.count, want["onMountain"])
    }
}
