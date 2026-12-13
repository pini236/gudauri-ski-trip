import XCTest
@testable import GudiDomain

/// The food map's labels (L-1, decision 109): every case of the shared `tools/fixtures/food-clusters.json` (Android reads the same file),
/// the chips, the opening rule and the village layer's way back from the picture to metres.
final class FoodLabelsTests: XCTestCase {
    private func n(_ v: Any?) -> Double { (v as! NSNumber).doubleValue }

    func testEveryFixtureCase() throws {
        let f = try RulesFixture.load("food-clusters.json")
        let tol = n(f["tol"])
        let cases = RulesFixture.objs(f["cases"])
        XCTAssertGreaterThanOrEqual(cases.count, 21)
        XCTAssertEqual(FoodLabels.far, n(f["far"]), accuracy: 1e-9)
        for c in cases {
            let name = c["name"] as! String
            let pins = RulesFixture.objs(c["pins"]).map { FoodLabels.Pin(id: $0["id"] as! String, x: n($0["x"]), y: n($0["y"]), area: $0["area"] as! String) }
            let ce = c["centre"] as! [String: Any], v = c["view"] as! [String: Any]
            let r = FoodLabels.place(pins, chip: c["chip"] as! String, centre: (n(ce["x"]), n(ce["y"])),
                                     view: FoodLabels.Box(x0: n(v["x0"]), y0: n(v["y0"]), x1: n(v["x1"]), y1: n(v["y1"])), scale: n(c["scale"]))
            let e = c["expect"] as! [String: Any]
            XCTAssertEqual(r.plain, e["plain"] as! [String], name)
            XCTAssertEqual(r.named, e["named"] as! [String], name)
            XCTAssertEqual(r.quiet, e["quiet"] as! [String], name)
            XCTAssertEqual(r.off, e["off"] as! [String], name)
            let want = RulesFixture.objs(e["clusters"])
            XCTAssertEqual(r.clusters.count, want.count, name)
            for (got, w) in zip(r.clusters, want) {
                XCTAssertEqual(got.ids, w["ids"] as! [String], name)
                XCTAssertEqual(got.n, RulesFixture.int(w["n"]), name)
                XCTAssertEqual(got.x, n(w["x"]), accuracy: tol, name)
                XCTAssertEqual(got.y, n(w["y"]), accuracy: tol, name)
            }
        }
    }

    private func item(_ id: String, village: Bool) throws -> FoodItem {
        let json = #"{"schema":1,"stations":[],"places":[{"id":"\#(id)","kind":"food","name":"\#(id)","ll":[42.47,44.49]}]}"#
        let p = try XCTUnwrap(Places.parse(Data(json.utf8)))
        return try XCTUnwrap(FoodRules.items(p, liftName: { _ in nil }, inVillage: { _ in village }, height: { _ in 0 }).first)
    }

    func testChipsFilterAndCount() throws {
        let items = [try item("a", village: true), try item("b", village: false), try item("c", village: true)]
        XCTAssertEqual(FoodChip.all.list(items).map(\.place.id), ["a", "b", "c"])
        XCTAssertEqual(FoodChip.village.list(items).map(\.place.id), ["a", "c"])
        XCTAssertEqual(FoodChip.mountain.list(items).map(\.place.id), ["b"])
        XCTAssertEqual(FoodChip.counts(items), [.all: 3, .village: 2, .mountain: 1])
        XCTAssertEqual(FoodChip.area(true), "village"); XCTAssertEqual(FoodChip.area(false), "mountain")
        XCTAssertEqual(FoodChip.qa(nil), .all); XCTAssertEqual(FoodChip.qa("0"), .village); XCTAssertEqual(FoodChip.qa("1"), .mountain)
        XCTAssertEqual(FoodChip.qa("all"), .all); XCTAssertEqual(FoodChip.qa("mountain"), .mountain)
    }

    func testScaleIsTheLargerOf100mEastAndNorth() {
        // 0.25 points a metre east, 0.1 north (foreshortened)
        XCTAssertEqual(FoodLabels.scale(x: 10, y: 20) { x, y in (x * 0.25, y * 0.1) }, 0.25, accuracy: 1e-9)
        XCTAssertTrue(FoodLabels.scale(x: 0, y: 0) { _, _ in nil }.isNaN)
        // NaN is never far: no clusters
        let pins = [FoodLabels.Pin(id: "a", x: 1, y: 1, area: "village"), FoodLabels.Pin(id: "b", x: 2, y: 1, area: "village"), FoodLabels.Pin(id: "c", x: 1, y: 2, area: "village")]
        XCTAssertTrue(FoodLabels.place(pins, chip: "all", centre: (0, 0), view: FoodLabels.Box(x0: 0, y0: 0, x1: 10, y1: 10), scale: .nan).clusters.isEmpty)
    }

    func testOpeningRule() {
        XCTAssertEqual(FoodOpening.rule(focus: "p1", hasMe: true), .place("p1"))
        XCTAssertEqual(FoodOpening.rule(focus: nil, hasMe: true), .me)
        XCTAssertEqual(FoodOpening.rule(focus: nil, hasMe: false), .village)
    }

    func testLayerFadesInOnlyClose() {
        XCTAssertEqual(FoodLabels.layerAlpha(pointsPerMetre: 0.1), 0)
        XCTAssertEqual(FoodLabels.layerAlpha(pointsPerMetre: 0.62), 1)
        XCTAssertEqual(FoodLabels.layerAlpha(pointsPerMetre: .nan), 0)
        XCTAssertGreaterThan(FoodLabels.layerAlpha(pointsPerMetre: 0.33), 0)
    }

    /// The real village frame: a place projected to the picture comes back to its own metres.
    func testUnprojectIsTheInverseOfProject() throws {
        let vj = try RulesFixture.loadAt("app/android/app/src/main/assets/redesign/village/village.json")
        let v = vj["village"] as! [String: Any]
        var o = v["proj"] as! [String: Any]; o["W"] = v["W"]; o["H"] = v["H"]
        let frame = try XCTUnwrap(VillageFrame.parse(JSONSerialization.data(withJSONObject: o)))
        let kx = 111_320 * cos(42.51 * .pi / 180), ky = 111_320.0
        let places = try XCTUnwrap(Places.parse(Data(contentsOf: Repo.root.appendingPathComponent("site/data/places.json"))))
        var back = 0
        for pl in places.places where frame.contains(lat: pl.lat, lon: pl.lon) {
            let p = try XCTUnwrap(frame.project(lat: pl.lat, lon: pl.lon))
            let m = try XCTUnwrap(frame.unproject(x: p.x, y: p.y))
            XCTAssertEqual(m.x, (pl.lon - 44.495) * kx, accuracy: 0.5)
            XCTAssertEqual(m.y, -(pl.lat - 42.51) * ky, accuracy: 0.5)
            back += 1
        }
        XCTAssertGreaterThan(back, 10)
        XCTAssertNotNil(frame.unproject(x: 195, y: 280))
    }
}
