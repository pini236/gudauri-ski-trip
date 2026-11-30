import XCTest
import GudiData
@testable import GudiDomain

/// Which picture shows, by the sun (`tools/fixtures/peak-light.json`, read by the Android suite too).
final class PeakLightTests: XCTestCase {
    func fixture() throws -> [String: Any] {
        return try JSONSerialization.jsonObject(with: Data(contentsOf: Repo.root.appendingPathComponent("tools/fixtures/peak-light.json"))) as! [String: Any]
    }

    func testThePictureFollowsTheSun() throws {
        let f = try fixture()
        let lights = (f["lights"] as! [[String: Any]]).map {
            PeakLight.Light(name: $0["name"] as! String, alt: $0["alt"] as! Double, az: $0["az"] as! Double, night: $0["night"] as! Bool)
        }
        let cases = f["cases"] as! [[String: Any]]
        XCTAssertGreaterThanOrEqual(cases.count, 20)
        for c in cases {
            let mode = DayNight.Mode(rawValue: c["mode"] as! String)!
            let got = PeakLight.pick(lights, epochMs: (c["epochMs"] as! NSNumber).int64Value, mode: mode)
            XCTAssertEqual(got.name, c["expect"] as? String, "hour \(c["hour"]!) mode \(mode)")
        }
    }

    func testTheThresholds() {
        let l = [PeakLight.Light(name: "morning", alt: 16, az: 143, night: false), PeakLight.Light(name: "blue", alt: -5, az: 245, night: true),
                 PeakLight.Light(name: "night", alt: -45, az: 282, night: true)]
        XCTAssertEqual(PeakLight.pick(l, altDeg: 1, azDeg: 100, mode: .auto).name, "morning")
        XCTAssertEqual(PeakLight.pick(l, altDeg: 0.99, azDeg: 100, mode: .auto).name, "blue")
        XCTAssertEqual(PeakLight.pick(l, altDeg: -9, azDeg: 100, mode: .auto).name, "blue")
        XCTAssertEqual(PeakLight.pick(l, altDeg: -9.01, azDeg: 100, mode: .auto).name, "night")
    }
}
