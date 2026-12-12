import XCTest
@testable import GudiDomain

final class TypeScaleTests: XCTestCase {
    func testSharedFixture() throws {
        let fx = try JSONSerialization.jsonObject(with: Data(contentsOf: Repo.root.appendingPathComponent("tools/fixtures/text-scale.json"))) as! [String: Any]
        XCTAssertEqual(fx["hugeFrom"] as! Double, TypeScale.hugeFrom)
        XCTAssertEqual(fx["hugeMax"] as! Double, TypeScale.hugeMax)
        XCTAssertEqual(fx["bigFrom"] as! Double, TypeScale.bigFrom)
        for c in fx["cases"] as! [[String: Double]] {
            // the system scales a base size by the text scale
            XCTAssertEqual(TypeScale.shown(base: c["base"]!, scaled: c["base"]! * c["scale"]!), c["shown"]!, accuracy: 1e-9, "\(c)")
        }
    }

    func testBig() { XCTAssertFalse(TypeScale.isBig(scale: 1.29)); XCTAssertTrue(TypeScale.isBig(scale: 1.3)) }

    func testStyleTable() {
        XCTAssertEqual(TypeScale.style(forSize: 11), .caption2)
        XCTAssertEqual(TypeScale.style(forSize: 13), .footnote)
        XCTAssertEqual(TypeScale.style(forSize: 15.5), .subheadline)
        XCTAssertEqual(TypeScale.style(forSize: 17), .body)
        XCTAssertEqual(TypeScale.style(forSize: 20), .title3)
        XCTAssertEqual(TypeScale.style(forSize: 48), .largeTitle)
        var last = 0
        for s in stride(from: 8.0, to: 60, by: 0.5) {
            let i = TypeScale.Style.allCases.firstIndex(of: TypeScale.style(forSize: s))!
            XCTAssertGreaterThanOrEqual(i, last); last = i
        }
    }

    func testMixedStringShowsEachRunInItsOwnFace() {
        let r = FontScript.runs("Tatra 2 · מסלול")
        XCTAssertEqual(r.count, 1); XCTAssertEqual(r[0].script, .heebo)
        let m = FontScript.runs("Тетра 2 · ტატრა")
        XCTAssertEqual(m.map(\.script), [.system, .georgian])
        XCTAssertEqual(m.map(\.text).joined(), "Тетра 2 · ტატრა")
        XCTAssertEqual(FontScript.runs("12:30")[0].script, .heebo)
        XCTAssertTrue(FontScript.runs("").isEmpty)
        let h = FontScript.runs("Gudi Гуди")
        XCTAssertEqual(h.map(\.script), [.heebo, .system])
        XCTAssertEqual(h.map(\.text).joined(), "Gudi Гуди")
    }
}
