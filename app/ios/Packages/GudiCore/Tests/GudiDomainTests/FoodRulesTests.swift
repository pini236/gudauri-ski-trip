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

    /// The painted village: pins that fall on one another move aside, and every one of the 16 draws inside the picture.
    func testSpreadMovesCollidingPinsAside() {
        let r = FoodMap.spread([(x: 100, y: 200), (x: 110, y: 200), (x: 100, y: 100), (x: 300, y: 50)])
        XCTAssertEqual(r[2].x, 100); XCTAssertEqual(r[3].x, 300)
        XCTAssertEqual(r[0].x, 100)   // the first of the two at the same height keeps its place
        XCTAssertEqual(r[1].x, 144)   // the second moves 34 aside
        for i in r.indices { for j in r.indices where i < j { XCTAssertGreaterThanOrEqual(hypot(r[i].x - r[j].x, r[i].y - r[j].y), 30) } }
    }

    func testPictureFillsTheWidthAndReachesTheSheet() {
        let a = FoodMap.pictureFit(screenW: 390, screenH: 844, peek: 214, picW: 390, picH: 560)
        XCTAssertEqual(a.k, (844 - 214) / 560, accuracy: 1e-9)   // tall screen: scaled up and cropped at the sides
        XCTAssertLessThan(a.xOff, 0)
        let b = FoodMap.pictureFit(screenW: 390, screenH: 500, peek: 214, picW: 390, picH: 560)
        XCTAssertEqual(b.k, 1); XCTAssertEqual(b.xOff, 0)
    }

    func testByDistanceNearestFirst() {
        let mk = { (id: String) in FoodItem(place: Place(id: id, kind: "food", name: id, lat: 0, lon: 0, seasonal: false, slope: false, liftId: nil), inVillage: false, where: .none, height: 0) }
        let xs = ["a": 0.0, "b": 100.0, "c": 20.0]
        let r = FoodMap.byDistance([mk("a"), mk("b"), mk("c")], x: 30, y: 0) { (xs[$0.id]!, 0) }
        XCTAssertEqual(r.map(\.place.id), ["c", "a", "b"])
    }

    func testRelaxKeepsSixteenCrowdedPinsInsideTheBox() {
        // the village's real cluster: twelve pins within 60 x 80 picture points near the right edge, plus a few apart
        var pins: [(x: Double, y: Double)] = [(75, 274), (105, 259), (173, 99), (258, 293)]
        for i in 0..<12 { pins.append((x: 320 + Double(i % 4) * 20, y: 264 + Double(i / 4) * 22)) }
        let r = FoodMap.relax(pins, minDist: 30, xMin: 20, xMax: 370, yMin: 120, yMax: 500)
        XCTAssertEqual(r.count, 16)
        for p in r { XCTAssertTrue(p.x >= 20 && p.x <= 370 && p.y >= 120 && p.y <= 500) }
        for i in r.indices { for j in r.indices where j > i { XCTAssertGreaterThan(hypot(r[i].x - r[j].x, r[i].y - r[j].y), 27) } }
        // a coincident pair separates, and the result is deterministic
        let two = FoodMap.relax([(x: 50, y: 50), (x: 50, y: 50)], xMin: 0, xMax: 100, yMin: 0, yMax: 100)
        XCTAssertGreaterThan(hypot(two[0].x - two[1].x, two[0].y - two[1].y), 28)
        XCTAssertEqual(FoodMap.relax(pins, xMin: 20, xMax: 370, yMin: 120, yMax: 500).map(\.x), r.map(\.x))
    }

    func testVillageFitCentresThePinsWithoutBaringASide() {
        let f = FoodMap.villageFit(screenW: 390, screenH: 844, peek: 214, picW: 390, picH: 560, xs: (min: 75, max: 381))
        XCTAssertEqual(f.k, 630.0 / 560.0, accuracy: 1e-9)
        XCTAssertLessThanOrEqual(f.xOff, 0)
        XCTAssertGreaterThanOrEqual(f.xOff, 390 - 390 * f.k - 1e-9)
        XCTAssertEqual(FoodMap.villageFit(screenW: 390, screenH: 844, peek: 214, picW: 390, picH: 560, xs: nil).xOff, FoodMap.pictureFit(screenW: 390, screenH: 844, peek: 214, picW: 390, picH: 560).xOff)
    }
}
