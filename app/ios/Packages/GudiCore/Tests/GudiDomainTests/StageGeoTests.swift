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

    /// I-W4: a box framed under the shelf's 120 point raise lands in the middle of the band on the raised picture (the tour's
    /// T-bars and night lines were left high: dy -0.24 to -0.42 of the band).
    func testFrameRaisedPutsTheBoxInTheBandMiddleAfterTheRaise() throws {
        let (w, h, pw, ph) = (390.0, 844.0, 390.0, 844.0)
        for box in [(150.0, 400.0, 250.0, 480.0), (190.0, 548.0, 257.0, 582.0), (80.0, 411.0, 315.0, 644.0)] {
            let f = try XCTUnwrap(StageGeo.frameRaised(x0: box.0, y0: box.1, x1: box.2, y1: box.3, w: w, h: h, pictureW: pw, pictureH: ph,
                                                       top: 100, bottom: 270, raise: 120))
            let r = StageGeo.raised(StageGeo.free(w: w, h: h, pictureW: pw, pictureH: ph, z: f.z, cx: f.cx, cy: f.cy), pictureH: ph, w: w, h: h, raise: 120)
            let a = r.on(box.0, box.1), b = r.on(box.2, box.3)
            XCTAssertEqual((a.x + b.x) / 2, w / 2, accuracy: 0.15 * w, "\(box)")
            XCTAssertEqual((a.y + b.y) / 2, 337, accuracy: 0.15 * 474, "\(box)")
            XCTAssertGreaterThanOrEqual(min(a.y, b.y), 100 - 6, "\(box)")
            XCTAssertLessThanOrEqual(max(a.y, b.y), 574 + 6, "\(box)")
            XCTAssertLessThanOrEqual(f.z, StageGeo.zoomMax)
        }
    }
    func testFrameRaisedWithoutARaiseIsTheOldFraming() throws {
        let f = try XCTUnwrap(StageGeo.frameRaised(x0: 150, y0: 400, x1: 250, y1: 480, w: 390, h: 844, pictureW: 390, pictureH: 844,
                                                   top: 100, bottom: 270, raise: 0))
        let p = StageGeo.free(w: 390, h: 844, pictureW: 390, pictureH: 844, z: f.z, cx: f.cx, cy: f.cy)
        XCTAssertEqual(p.on(200, 440).y, 337, accuracy: 0.5)
        XCTAssertEqual(f.z, min(min(390 / 125.0, 474 / 100.0), StageGeo.zoomMax), accuracy: 1e-9)
    }
}
