import XCTest
@testable import GudiDomain

/// The card fronts and the table centre (Android `CardGeometryTest`, `TableGeoTest`): every corner index keeps at least 5 units of
/// 100 from the edges, the panel and the nearest pip on all 54 cards; a spread never steps under the widest corner index; the throw
/// frame goes round the pile and the landing spot.
final class YanivCardGeometryTests: XCTestCase {
    func testEveryCornerKeepsItsMargin() {
        XCTAssertEqual(YanivCardGeometry.codes.count, 54)
        for c in YanivCardGeometry.codes {
            let m = YanivCardGeometry.margins(c)
            XCTAssertGreaterThanOrEqual(m.min, YanivCardGeometry.minGap, "\(c): \(m)")
            XCTAssertEqual(m.left, YanivCardGeometry.margin, accuracy: 0.01, "\(c) left")
            XCTAssertEqual(m.top, YanivCardGeometry.margin, accuracy: 0.35, "\(c) top")
        }
    }

    func testTheArtIsComplete() {
        for r in "JQK" { for s in "SHDC" { XCTAssertNotNil(YanivCardArt.layers["\(r)\(s)"]) } }
        XCTAssertNotNil(YanivCardArt.layers["X1"]); XCTAssertNotNil(YanivCardArt.layers["X2"])
        for k in "0123456789AKQJ" { XCTAssertNotNil(YanivCardArt.glyphs[String(k)]) }
        for k in "JOKER" { XCTAssertNotNil(YanivCardArt.glyphs["j\(k)"]) }
        XCTAssertEqual(YanivCardArt.roles.count, 11)
    }

    func testASpreadNeverHidesAnIndex() {
        for c in YanivCardGeometry.codes {
            let right = YanivCardGeometry.corner(c).map(\.box.x1).max()!
            XCTAssertLessThanOrEqual(right + YanivCardGeometry.margin, YanivTableGeo.spread + 0.001, c)
        }
        for m in 1...8 { for s in [0.78, 0.82, 0.86, 1.0] {
            XCTAssertGreaterThanOrEqual(YanivTableGeo.step(m, s), YanivTableGeo.cardW * s * YanivTableGeo.spread / 100)
        } }
        XCTAssertEqual(YanivTableGeo.deckW * YanivTableGeo.ratio, YanivTableGeo.deckH, accuracy: 1e-9)
    }

    func testTheThrowFrameGoesRoundThePileAndTheLanding() {
        let px = 200.0, py = 150.0
        XCTAssertNil(YanivTableGeo.throwFrame(lifted: 0, prev: 2, cur: 0, pileX: px, pileY: py, vk: 1))
        for (prev, cur) in [(0, 0), (2, 0), (3, 1), (1, 2)] { for m in 1...5 {
            let f = YanivTableGeo.throwFrame(lifted: m, prev: prev, cur: cur, pileX: px, pileY: py, vk: 1)!
            let landed = YanivTableGeo.bounds(YanivTableGeo.fan(m, px, YanivTableGeo.landingY(py, onPrev: prev > 0, 1), YanivTableGeo.curS))
            XCTAssertEqual((f.x0 + f.x1) / 2, (landed.x0 + landed.x1) / 2, accuracy: 0.5, "m=\(m) centre")
            XCTAssertGreaterThanOrEqual(landed.x0 - f.x0, YanivTableGeo.framePad - 0.5)
            XCTAssertGreaterThanOrEqual(landed.y0 - f.y0, YanivTableGeo.framePad - 0.5)
            let lying = YanivTableGeo.pileSpots(prev: prev, cur: cur, pileX: px, pileY: py, vk: 1)
            for s in [lying.prev, lying.cur] where !s.isEmpty {
                let b = YanivTableGeo.bounds(s)
                XCTAssertTrue(b.x0 >= f.x0 && b.x1 <= f.x1 && b.y1 <= f.y1 && b.y0 >= f.y0, "m=\(m) pile inside the frame")
            }
        } }
    }

    func testAFanIsInPlayOrderLeftToRight() {
        let f = YanivTableGeo.fan(4, 100, 50, 0.86)
        XCTAssertEqual((f.first!.x + f.last!.x) / 2, 100, accuracy: 1e-9)
        XCTAssertTrue(zip(f, f.dropFirst()).allSatisfy { $0.x < $1.x })
    }
}
