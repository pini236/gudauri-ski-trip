import XCTest
import GudiData
@testable import GudiDomain

/// I3 session 2: "where am I" with fixes as the phone reports them (degrees, not the site's metres): the way a reading travels from
/// the phone to the shell's far card and its dot. A fix at the resort is inside the model, one at home is outside, and the card's
/// own place (the projection's inverse) lands on the same side.
final class WhereRealFixTests: XCTestCase {
    private func locator() throws -> (Locator, Terrain) {
        let runs = try RunsAndLifts.decode(Data(contentsOf: Repo.root.appendingPathComponent("site/data/runs-and-lifts.json")))
        let terrain = try Terrain.parse(Data(contentsOf: Repo.root.appendingPathComponent("site/data/terrain.json")))
        return (Locator(runs: runs, terrain: terrain), terrain)
    }

    func testResortCentreIsInsideTheModel() throws {
        var (loc, _) = try locator()
        let got = loc.feed(x: Geo.x(FarRules.lon), y: Geo.y(FarRules.lat), accuracy: 10, approximate: false)
        XCTAssertNotEqual(got, .outside)
    }

    func testTelAvivIsOutside() throws {
        var (loc, _) = try locator()
        let got = loc.feed(x: Geo.x(34.7818), y: Geo.y(32.0853), accuracy: 10, approximate: false)
        XCTAssertEqual(got, .outside)
    }

    func testTbilisiIsOutsideAndTheCardSaysAboutNinetyKm() throws {
        var (loc, _) = try locator()
        XCTAssertEqual(loc.feed(x: Geo.x(44.8271), y: Geo.y(41.7151), accuracy: 15, approximate: false), .outside)
        XCTAssertEqual(FarRules.km(lat: 41.7151, lon: 44.8271), 90, accuracy: 15)
    }

    func testTheCardsPlaceRoundTripsThroughTheProjection() {
        let x = Geo.x(34.7818), y = Geo.y(32.0853)
        let p = FarRules.latLon(x: x, y: y)
        XCTAssertEqual(p.lat, 32.0853, accuracy: 1e-6)
        XCTAssertEqual(p.lon, 34.7818, accuracy: 1e-6)
    }

    func testReducedAccuracyAtTheResortIsApproximateNotOutside() throws {
        var (loc, _) = try locator()
        XCTAssertEqual(loc.feed(x: Geo.x(FarRules.lon), y: Geo.y(FarRules.lat), accuracy: 1500, approximate: true), .approx)
    }
}
