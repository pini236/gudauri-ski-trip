import XCTest
@testable import GudiDomain

/// K08 (the lenses) and the chosen run's limits: the shared values are tools/fixtures/lens.json and chosen-onscreen.json.
final class LensRulesTests: XCTestCase {
    typealias X = RulesFixture

    func testOnlyNamedRunsCount() throws {
        for c in X.objs(try X.load("lens.json")["counted"]) {
            XCTAssertEqual(LensRules.counted(named: c["named"] as! Bool, kind: c["kind"] as! String), c["expect"] as! Bool, "\(c)")
        }
    }

    func testInTheSunAtLeastHalfTheRestInTheShade() throws {
        let s = try X.load("lens.json")["sun"] as! [String: Any]
        let shares = (s["shares"] as! [String: Any]).mapValues { X.f($0) }
        let r = LensRules.sun(shares: shares, counted: s["counted"] as! [String])
        XCTAssertEqual([r.sun, r.shade], (s["expect"] as! [Any]).map { X.int($0) })
    }

    func testOpenCountsOpenAndClosedButNotTheRunsWithNoLift() throws {
        let o = try X.load("lens.json")["open"] as! [String: Any]
        let st = o["states"] as! [String: Any]
        let r = LensRules.openCount(state: { X.optBool(st[$0]) }, counted: Array(st.keys))
        XCTAssertEqual([r.open, r.closed], (o["expect"] as! [Any]).map { X.int($0) })
        XCTAssertEqual(LensRules.open(nil), .unknown)
        XCTAssertEqual(LensRules.open(true), .open)
        XCTAssertEqual(LensRules.open(false), .closed)
    }

    func testOneLensAtATime() throws {
        let f = try X.load("lens.json")
        for c in X.objs(f["tap"]) {
            let got = LensRules.tap(on: LensKind.of(X.optStr(c["on"])), tapped: LensKind.of(c["tapped"] as? String)!)
            XCTAssertEqual(got, LensKind.of(X.optStr(c["expect"])), "\(c)")
        }
        for c in X.objs(f["ids"]) { XCTAssertEqual(LensKind.of(X.optStr(c["id"])), LensKind.of(X.optStr(c["expect"]))) }
    }

    func testNewSnowBetweenThePointsByAltitudeAndItsClasses() throws {
        let f = try X.load("lens.json")
        let pts = (f["snowPoints"] as! [[Any]]).map { (X.f($0[0]), X.num($0[1])) }
        for c in X.objs(f["snowAt"]) { XCTAssertEqual(LensRules.snowAt(alt: X.f(c["alt"]), points: pts), X.num(c["expect"]), accuracy: 1e-9, "\(c)") }
        for c in X.objs(f["snowClass"]) { XCTAssertEqual(LensRules.snowClass(X.num(c["cm"])), X.int(c["expect"]), "\(c)") }
    }

    func testAPieceOnTheScreenIsDrawnOffTheScreenOrBrokenIsNot() throws {
        let f = try X.load("chosen-onscreen.json")
        func v(_ a: Any) -> Float { if let s = a as? String { return s == "nan" ? Float.nan : Float.infinity }; return X.f(a) }
        for c in X.objs(f["cases"]) {
            let p = (c["p"] as! [Any]).map(v)
            XCTAssertEqual(ChosenRules.onScreen(p[0], p[1], p[2], p[3], X.f(f["w"]), X.f(f["h"]), pad: X.f(f["pad"])), c["expect"] as! Bool, "\(c)")
        }
    }
}
