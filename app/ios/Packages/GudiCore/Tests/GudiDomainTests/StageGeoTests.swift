import XCTest
@testable import GudiData
@testable import GudiDomain

/// The picture stage's rules against `tools/fixtures/stage-geo.json`, and the painted data's palettes (A-010, A-015, A-019).
final class StageGeoTests: XCTestCase {
    static let repo = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    static func read(_ p: String) throws -> Data { try Data(contentsOf: repo.appendingPathComponent(p)) }
    func fixture() throws -> [String: Any] { try JSONSerialization.jsonObject(with: Self.read("tools/fixtures/stage-geo.json")) as! [String: Any] }

    func testFit() throws {
        let f = try fixture(), pic = f["picture"] as! [String: Double]
        for c in f["fit"] as! [[String: Any]] {
            let s = c["screen"] as! [Double]
            XCTAssertEqual(StageGeo.fit(w: s[0], h: s[1], pictureW: pic["w"]!, pictureH: pic["h"]!), c["k"] as! Double, accuracy: 1e-9)
        }
    }

    func testFreeViewKeepsThePictureCoveringTheScreen() throws {
        let f = try fixture(), pic = f["picture"] as! [String: Double]
        for c in f["free"] as! [[String: Any]] {
            let s = c["screen"] as! [Double], ce = c["c"] as! [Double], want = c["place"] as! [Double]
            let p = StageGeo.free(w: s[0], h: s[1], pictureW: pic["w"]!, pictureH: pic["h"]!, z: c["z"] as! Double, cx: ce[0], cy: ce[1])
            XCTAssertEqual(p.k, want[0], accuracy: 1e-9); XCTAssertEqual(p.x, want[1], accuracy: 1e-9); XCTAssertEqual(p.y, want[2], accuracy: 1e-9)
        }
    }

    func testLineScale() throws {
        for c in try fixture()["line_scale"] as! [[String: Double]] { XCTAssertEqual(StageGeo.lineScale(c["z"]!), c["s"]!, accuracy: 1e-4) }
        // positions grow with z, widths by z^0.62: width on the screen = z * z^-0.38
        XCTAssertEqual(2 * StageGeo.lineScale(2), pow(2, 0.62), accuracy: 1e-9)
    }

    func testNamesNeverOnOneAnother() {
        let a = StageGeo.Box(l: 0, t: 0, r: 10, b: 10)
        XCTAssertTrue(StageGeo.clashes(.init(l: 9, t: 9, r: 20, b: 20), [a]))
        XCTAssertFalse(StageGeo.clashes(.init(l: 10, t: 0, r: 20, b: 10), [a]))
    }

    #if canImport(Compression)
    /// The palette is read from `peak.json` `pal`, and equals Android's `peak-poc.json` "pal" (the one source of both).
    func testPaletteIsReadFromPeakJson() throws {
        let c = try PeakContract.parse(Self.read("site/data/peak.json"))
        let o = try JSONSerialization.jsonObject(with: Self.read("app/android/app/src/main/assets/redesign/peak-poc.json")) as! [String: Any]
        XCTAssertEqual(c.pal, o["pal"] as! [String: [String: String]])
        let (day, night) = try XCTUnwrap(StagePalette.read(c.pal))
        func rgb(_ h: String) -> StagePalette.RGB { StagePalette.RGB(hex: UInt32(h.dropFirst(), radix: 16)!) }
        let d = c.pal["day"]!, n = c.pal["night"]!
        XCTAssertEqual(day.green, rgb(d["green"]!)); XCTAssertEqual(day.casing, rgb(d["case"]!)); XCTAssertEqual(day.station, rgb(d["st"]!))
        XCTAssertEqual(night.black, rgb(n["black"]!)); XCTAssertEqual(night.casing, rgb(n["case"]!)); XCTAssertEqual(night.shadow, rgb(n["sh"]!))
        XCTAssertEqual(day.run("black"), day.black); XCTAssertEqual(day.run("nonsense"), day.black)
        XCTAssertNil(StagePalette.read([:])); XCTAssertNil(StagePalette.Colors(["green": "nothex"]))
        XCTAssertEqual(StagePalette.caseWidth(zr: 1), 4.6, accuracy: 1e-9); XCTAssertEqual(StagePalette.lineWidth(named: false, zr: 2), 3, accuracy: 1e-9)
    }

    func testTheFrontViewHasItsRunsAndLifts() throws {
        let c = try PeakContract.parse(Self.read("site/data/peak.json"))
        XCTAssertEqual(c.view("front")!.runs.count, 33)
        XCTAssertGreaterThan(c.view("front")!.lifts.count, 5)
    }

    func testTapUsesTheContractsRadiusInScreenPoints() throws {
        let c = try PeakContract.parse(Self.read("site/data/peak.json")), v = c.view("front")!
        let r = v.runs.first { $0.named && $0.lines.first.map { $0.count >= 4 } == true }!, l = r.lines[0]
        let place = PicturePlace(k: 1.1, x: 0, y: 0)
        let sx = l[0] * 1.1, sy = l[1] * 1.1
        XCTAssertNotNil(StageGeo.pick(v, radius: c.radius, place: place, sx: sx, sy: sy))
        XCTAssertNil(StageGeo.pick(v, radius: c.radius, place: place, sx: -500, sy: -500))
    }
    #endif

    /// A-176: raising the picture never lifts its bottom edge off the screen (the same case as Android's `ShelfV2Test`).
    func testRaisedKeepsItsBottom() {
        let b = PicturePlace(k: 2, x: -10, y: 0)
        let p = StageGeo.raised(b, pictureH: 400, w: 390, h: 800, raise: 120)
        XCTAssertEqual(p.y + 400 * p.k, 800, accuracy: 0.01)
        XCTAssertEqual(StageGeo.raised(b, pictureH: 400, w: 390, h: 800, raise: 0), b)
    }
}
