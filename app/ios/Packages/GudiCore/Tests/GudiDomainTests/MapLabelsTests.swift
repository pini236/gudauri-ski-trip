import XCTest
@testable import GudiDomain

/// The map label placement (L-2, L-3) against the shared fixture `tools/fixtures/map-flags.json` (the same cases Android runs).
final class MapLabelsTests: XCTestCase {
    private typealias F = RulesFixture

    private func pt(_ v: Any?) -> MapLabels.Point { let o = v as! [String: Any]; return .init(x: F.num(o["x"]), y: F.num(o["y"])) }

    func testFlagsMatchFixture() throws {
        let d = try F.load("map-flags.json"), tol = F.num(d["tol"])
        let cases = F.objs(d["flags"])
        XCTAssertGreaterThan(cases.count, 10)
        for c in cases {
            let name = c["name"] as! String
            let screen = c["screen"] as! [String: Any], fl = c["flag"] as! [String: Any], e = c["expect"] as! [String: Any]
            let line = (c["line"] as? [[Any]] ?? []).map { MapLabels.Point(x: F.num($0[0]), y: F.num($0[1])) }
            let got = MapLabels.flag(screenW: F.num(screen["w"]), topLimit: F.num(c["topLimit"]), sheetTop: F.num(c["sheetTop"]),
                                     w: F.num(fl["w"]), h: F.num(fl["h"]), anchor: pt(c["anchor"]), line: line,
                                     aboveInModel: F.optBool(c["aboveInModel"]) ?? true)
            guard e["show"] as! Bool else { XCTAssertNil(got, name); continue }
            guard let g = got else { XCTFail("no flag: \(name)"); continue }
            XCTAssertEqual(g.side, e["side"] as? String, name)
            XCTAssertEqual(g.anchored, e["anchored"] as? String, name)
            XCTAssertEqual(g.slid, e["slid"] as? Bool, name)
            XCTAssertEqual(g.lifted, e["lifted"] as? Bool, name)
            let a = pt(e["anchor"])
            XCTAssertEqual(g.anchor.x, a.x, accuracy: tol, name); XCTAssertEqual(g.anchor.y, a.y, accuracy: tol, name)
            let b = e["flag"] as! [String: Any]
            XCTAssertEqual(g.flag.x, F.num(b["x"]), accuracy: tol, name); XCTAssertEqual(g.flag.y, F.num(b["y"]), accuracy: tol, name)
            XCTAssertEqual(g.flag.w, F.num(b["w"]), accuracy: tol, name); XCTAssertEqual(g.flag.h, F.num(b["h"]), accuracy: tol, name)
            if F.isNull(e["stem"]) { XCTAssertNil(g.stem, name) } else {
                let s = e["stem"] as! [String: Any]
                guard let gs = g.stem else { XCTFail("no stem: \(name)"); continue }
                XCTAssertEqual(gs.x, F.num(s["x"]), accuracy: tol, name)
                XCTAssertEqual(gs.y1, F.num(s["y1"]), accuracy: tol, name)
                XCTAssertEqual(gs.y2, F.num(s["y2"]), accuracy: tol, name)
            }
        }
    }

    func testChipsMatchFixture() throws {
        let d = try F.load("map-flags.json"), tol = F.num(d["tol"])
        let cases = F.objs(d["chips"])
        XCTAssertGreaterThan(cases.count, 5)
        for c in cases {
            let name = c["name"] as! String
            let screen = c["screen"] as! [String: Any], ch = c["chip"] as! [String: Any], e = c["expect"] as! [String: Any]
            let got = MapLabels.chip(screenW: F.num(screen["w"]), chipTop: F.num(c["chipTop"]), sheetTop: F.num(c["sheetTop"]),
                                     w: F.num(ch["w"]), h: F.num(ch["h"]), onScreen: F.num(c["onScreen"]), target: pt(c["target"]))
            guard e["show"] as! Bool else { XCTAssertNil(got, name); continue }
            guard let g = got else { XCTFail("no chip: \(name)"); continue }
            XCTAssertEqual(g.edge, e["edge"] as? String, name)
            XCTAssertEqual(g.arrowDeg, F.int(e["arrowDeg"]), name)
            XCTAssertEqual(g.clamped, e["clamped"] as? Bool, name)
            let b = e["chip"] as! [String: Any]
            XCTAssertEqual(g.chip.x, F.num(b["x"]), accuracy: tol, name); XCTAssertEqual(g.chip.y, F.num(b["y"]), accuracy: tol, name)
        }
    }

    func testOnScreenShare() {
        let p: [MapLabels.Point?] = [.init(x: 10, y: 200), .init(x: -5, y: 200), nil, .init(x: 100, y: 50), .init(x: 380, y: 500)]
        XCTAssertEqual(MapLabels.onScreen(p, screenW: 390, top: 108, bottom: 574), 0.4, accuracy: 1e-9)
        XCTAssertEqual(MapLabels.onScreen([], screenW: 390, top: 0, bottom: 844), 0)
    }

    func testKobiLabelTiming() {
        XCTAssertTrue(MapLabels.kobiLabelShown(ms: 0))
        XCTAssertTrue(MapLabels.kobiLabelShown(ms: 3499))
        XCTAssertFalse(MapLabels.kobiLabelShown(ms: 3500))
        XCTAssertFalse(MapLabels.kobiLabelShown(ms: -1))
    }

    func testSampleKeepsEnds() {
        let l = Array(0..<100)
        let s = MapLabels.sample(l, n: 24)
        XCTAssertEqual(s.count, 24); XCTAssertEqual(s.first, 0); XCTAssertEqual(s.last, 99)
        XCTAssertEqual(MapLabels.sample([1, 2, 3], n: 24), [1, 2, 3])
    }
}
