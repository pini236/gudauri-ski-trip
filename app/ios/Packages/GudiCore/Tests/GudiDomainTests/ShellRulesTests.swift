import XCTest
@testable import GudiDomain

final class ShellRulesTests: XCTestCase {
    func testKmAtResortIsZero() { XCTAssertEqual(FarRules.km(lat: FarRules.lat, lon: FarRules.lon), 0, accuracy: 0.001) }

    func testKmTelAviv() {
        // Tel Aviv to Gudauri is about 1,430 km (the card's example)
        let km = FarRules.km(lat: 32.0853, lon: 34.7818)
        XCTAssertEqual(km, 1430, accuracy: 60)
    }

    func testOneDegreeOfLatitude() { XCTAssertEqual(FarRules.km(lat: FarRules.lat + 1, lon: FarRules.lon), 111.2, accuracy: 0.5) }

    func testBearingNorthAndSouth() {
        XCTAssertEqual(FarRules.bearing(lat: FarRules.lat - 1, lon: FarRules.lon), 0, accuracy: 0.01)
        XCTAssertEqual(FarRules.bearing(lat: FarRules.lat + 1, lon: FarRules.lon), 180, accuracy: 0.01)
    }

    func testArrowRelativeToHeading() {
        XCTAssertEqual(FarRules.arrow(bearing: 90, heading: nil), 90, accuracy: 0.001)
        XCTAssertEqual(FarRules.arrow(bearing: 90, heading: 100), 350, accuracy: 0.001)
        XCTAssertEqual(FarRules.arrow(bearing: 10, heading: 350), 20, accuracy: 0.001)
    }

    func testFormatKm() {
        let en = Locale(identifier: "en_US")
        XCTAssertEqual(FarRules.formatKm(3.24, locale: en), "3.2")
        XCTAssertEqual(FarRules.formatKm(1430.4, locale: en), "1,430")
        XCTAssertEqual(FarRules.formatKm(9.96, locale: en), "10.0")
    }

    func testHintGlideClamps() {
        XCTAssertEqual(HintRules.glideMs(dist: 0), 360)
        XCTAssertEqual(HintRules.glideMs(dist: 400), 460)
        XCTAssertEqual(HintRules.glideMs(dist: 2000), 560)
    }

    func testHintSequenceEnds() {
        XCTAssertEqual(HintRules.after(0, count: 6), 1)
        XCTAssertNil(HintRules.after(5, count: 6))
        // GUDI-IOS-6: the finished marker (-1) and a step past the end have no next step, so a late tap cannot index the list
        XCTAssertNil(HintRules.after(HintRules.finished, count: 6))
        XCTAssertNil(HintRules.after(6, count: 6))
        XCTAssertNil(HintRules.after(0, count: 0))
        XCTAssertEqual(HintRules.holdMs(recommendedMs: 12000), 12000)
        XCTAssertEqual(HintRules.holdMs(recommendedMs: nil), 9000)
    }

    func testHintsNeedAQuietMountain() {
        XCTAssertTrue(HintRules.ready(drawn: true, quietView: true, sheetOpen: false, recording: false, fromLink: false))
        XCTAssertFalse(HintRules.ready(drawn: true, quietView: true, sheetOpen: true, recording: false, fromLink: false))
        XCTAssertFalse(HintRules.ready(drawn: true, quietView: true, sheetOpen: false, recording: false, fromLink: true))
    }

    func testProjectionInverse() {
        let p = FarRules.latLon(x: 0, y: 0)
        XCTAssertEqual(p.lat, 42.51, accuracy: 1e-9)
        XCTAssertEqual(p.lon, 44.495, accuracy: 1e-9)
        // 1,113.2 m south is 0.01 degrees of latitude
        XCTAssertEqual(FarRules.latLon(x: 0, y: 1113.2).lat, 42.50, accuracy: 1e-6)
    }
}
