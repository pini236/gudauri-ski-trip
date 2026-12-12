import XCTest
import GudiData
@testable import GudiDomain

final class LiftRulesTests: XCTestCase {
    private func lift(_ json: String) throws -> Lift { try JSONDecoder().decode(Lift.self, from: Data(json.utf8)) }

    func testTheBoardKeepsNamedLiftsThatRun() throws {
        let a = try lift(#"{"id":1,"name":"Goodaura","kind":"gondola","g":[[42.0,44.0],[42.01,44.0]],"len":1000}"#)
        let b = try lift(#"{"id":2,"name":"","kind":"gondola","g":[[42.0,44.0],[42.01,44.0]],"len":1000}"#)
        let c = try lift(#"{"id":3,"name":"Old","kind":"platter","g":[],"len":10,"status":"inactive"}"#)
        XCTAssertEqual(LiftRules.board([a, b, c]).map(\.name), ["Goodaura"])
    }

    func testTheLowerEndComesFirstAndTheRiseIsTheDifference() throws {
        let l = try lift(#"{"id":1,"name":"X","kind":"chair_lift","g":[[42.0,44.0],[42.01,44.0]],"len":1000}"#)
        // the height model: 100 m at the first point, rising 1 m per metre of y after it
        let first = l.line[0], last = l.line[1]
        let s: Double = last.y > first.y ? 1 : -1
        let elev: (Double, Double) -> Double = { _, y in 100 + (y - first.y) * s }
        let e = LiftRules.ends(l, elev: elev)!
        XCTAssertEqual(e.y0, first.y); XCTAssertEqual(e.y1, last.y)
        XCTAssertEqual(LiftRules.rise(l, elev: elev), Int((abs(last.y - first.y) + 0.5).rounded(.down)))
        // the line drawn from the top down gives the same ends, the lower first
        let down: (Double, Double) -> Double = { _, y in 100 - (y - first.y) * s }
        XCTAssertEqual(LiftRules.ends(l, elev: down)!.y0, last.y)
    }

    func testALineWithoutTwoPointsHasNoEnds() throws {
        let l = try lift(#"{"id":4,"name":"N","kind":"gondola","g":[[42.0,44.0]],"len":1}"#)
        XCTAssertNil(LiftRules.ends(l, elev: { _, _ in 0 })); XCTAssertNil(LiftRules.rise(l, elev: { _, _ in 0 }))
    }

    func testRunsFromALiftAreNamedOnly() throws {
        let runs = try RunsAndLifts.decode(Data(contentsOf: Repo.root.appendingPathComponent("site/data/runs-and-lifts.json")))
        let lifts = runs.lifts.map(\.name).filter { n in runs.pistes.contains { $0.fromLifts.contains(n) } }
        XCTAssertFalse(lifts.isEmpty)
        for n in lifts {
            let got = LiftRules.runsFrom(n, pistes: runs.pistes)
            XCTAssertTrue(got.allSatisfy { $0.named && $0.fromLifts.contains(n) })
        }
    }
}
