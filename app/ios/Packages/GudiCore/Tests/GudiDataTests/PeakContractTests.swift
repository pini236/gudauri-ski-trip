import XCTest
@testable import GudiData

/// The painted mountain's contract (`site/data/peak.json`) against its test values (`tools/fixtures/peak-projection.json`,
/// written by `tools/build-peak.py`, read by the Android suite too): where each point is drawn (half a point), whether it
/// is seen, and which run a tap picks. Heights come from the shipped model, as the app reads it.
final class PeakContractTests: XCTestCase {
    static let repo = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    static func read(_ path: String) throws -> Data { try Data(contentsOf: repo.appendingPathComponent(path)) }
    static func fixture(_ name: String) throws -> [String: Any] {
        try JSONSerialization.jsonObject(with: read("tools/fixtures/\(name)")) as! [String: Any]
    }

    #if canImport(Compression)
    func contract() throws -> PeakContract { try PeakContract.parse(Self.read("site/data/peak.json")) }

    func testTwoViewsAndOnlyTheFrontIsPacked() throws {
        let p = try contract()
        XCTAssertEqual(p.views.map(\.id), ["front", "kobi"])
        XCTAssertTrue(p.view("front")!.packaged)
        XCTAssertNotNil(p.view("front")!.rev)
        let k = p.view("kobi")!
        XCTAssertFalse(k.packaged)
        XCTAssertEqual(k.path, "img/peak/kobi/\(k.rev!)/")
        XCTAssertEqual(k.images.count, 7)
    }

    /// The radius is the file's. The handoff says 22 dp, Android's code says 24: the file says 24.
    func testTheRadiusIsTheFiles() throws { XCTAssertEqual(try contract().radius, 24) }

    func testPointsAreWhereTheTestValuesSay() throws {
        let p = try contract()
        let terrain = try Terrain.parse(Self.read("site/data/terrain.json"))
        let fix = try Self.fixture("peak-projection.json")
        let tol = fix["tol"] as! Double, pts = fix["points"] as! [[String: Any]]
        XCTAssertGreaterThanOrEqual(pts.count, 20)
        for q in pts {
            let what = q["what"] as! String, v = p.view(q["view"] as! String)!
            let x = Geo.x(q["lon"] as! Double), y = Geo.y(q["lat"] as! Double), z = terrain.elev(x, y)
            XCTAssertEqual(z, q["z"] as! Double, accuracy: 0.05, "\(what): height")
            let s = v.project(x: x, y: y, z: z)
            XCTAssertEqual(s.x, q["x"] as! Double, accuracy: tol, "\(what): x")
            XCTAssertEqual(s.y, q["y"] as! Double, accuracy: tol, "\(what): y")
            XCTAssertEqual(v.visible(s), q["visible"] as! Bool, "\(what): seen")
        }
    }

    func testTapsPickTheSameRun() throws {
        let p = try contract()
        let taps = try Self.fixture("peak-projection.json")["taps"] as! [[String: Any]]
        XCTAssertGreaterThanOrEqual(taps.count, 20)
        for t in taps {
            let v = p.view(t["view"] as! String)!, x = t["x"] as! Double, y = t["y"] as! Double
            XCTAssertEqual(v.tap(x: x, y: y, radius: p.radius), t["run"] as? String, "tap \(v.id) \(x),\(y)")
        }
    }

    /// The same tap on a picture twice as big and moved, and with a run's points hidden (behind a ridge): the pick rule's
    /// own properties (Android's StageTest), on the fixture's taps.
    func testThePickScalesAndNeverChoosesAHiddenLine() throws {
        let p = try contract()
        let taps = try Self.fixture("peak-projection.json")["taps"] as! [[String: Any]]
        func lines(_ v: PeakContract.View, k: Double, dx: Double, dy: Double, hide: String? = nil) -> [StagePick.Line] {
            v.runs.filter(\.named).flatMap { r in r.lines.map { l in
                StagePick.Line(key: r.key, xy: l.enumerated().map { $0.offset % 2 == 0 ? $0.element * k + dx : $0.element * k + dy },
                               seen: [Bool](repeating: r.key != hide, count: l.count / 2))
            } }
        }
        for t in taps {
            let v = p.view(t["view"] as! String)!, x = t["x"] as! Double, y = t["y"] as! Double
            let want = t["run"] as? String
            XCTAssertEqual(StagePick.nearest(lines(v, k: 1, dx: 0, dy: 0), x: x, y: y, radius: p.radius), want)
            XCTAssertEqual(StagePick.nearest(lines(v, k: 2, dx: -37, dy: 11), x: x * 2 - 37, y: y * 2 + 11, radius: p.radius * 2), want, "at 2x")
            if let want {
                let got = StagePick.nearest(lines(v, k: 1, dx: 0, dy: 0, hide: want), x: x, y: y, radius: p.radius)
                XCTAssertNotEqual(got, want, "\(want) hidden but chosen")
            }
        }
    }
    #endif

    /// Ties keep the list order, and only a point strictly inside the radius picks.
    func testTiesKeepListOrderAndTheRadiusIsStrict() {
        let a = StagePick.Line(key: "A", xy: [0, 0, 10, 0], seen: nil), b = StagePick.Line(key: "B", xy: [0, 0, 10, 0], seen: nil)
        XCTAssertEqual(StagePick.nearest([a, b], x: 5, y: 3, radius: 24), "A")
        XCTAssertEqual(StagePick.nearest([b, a], x: 5, y: 3, radius: 24), "B")
        XCTAssertNil(StagePick.nearest([a], x: 5, y: 24, radius: 24))
        XCTAssertEqual(StagePick.nearest([a], x: 5, y: 23.9, radius: 24), "A")
    }
}
