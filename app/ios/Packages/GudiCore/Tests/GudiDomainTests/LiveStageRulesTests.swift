import XCTest
@testable import GudiDomain

final class LiveStageRulesTests: XCTestCase {
    func testFixtureCases() throws {
        let f = try RulesFixture.load("live-stage.json")
        for c in RulesFixture.objs(f["cases"]) {
            let got = LiveStageRules.stage(act: RulesFixture.optStr(c["act"]), since: Int64(RulesFixture.int(c["since"])), now: Int64(RulesFixture.int(c["now"])),
                                           before: RulesFixture.optStr(c["before"]), nearLift: c["near"] as! Bool)
            XCTAssertEqual(got.rawValue, c["stage"] as? String, "\(c)")
        }
    }

    func testBoardingStationIsTheLowerEndAndNearestWins() {
        let elev: (Float, Float) -> Float = { _, y in 3000 - y }
        let lifts: [(id: String, pts: [Float])] = [("a", [0, 0, 0, 1000]), ("b", [50, 1030, 50, 0])]
        XCTAssertEqual(LiveStageRules.nearBoarding(lifts: lifts, elev: elev, x: 0, y: 990), "a")
        XCTAssertEqual(LiveStageRules.nearBoarding(lifts: lifts, elev: elev, x: 45, y: 1020), "b")
        XCTAssertNil(LiveStageRules.nearBoarding(lifts: lifts, elev: elev, x: 0, y: 5))
        XCTAssertNil(LiveStageRules.nearBoarding(lifts: lifts, elev: elev, x: 300, y: 1000))
    }

    func testDistanceIsTheParametersQueueDistance() throws {
        let p = try RulesFixture.load("dayrec-params.json")
        let q = RulesFixture.f((p["segments"] as! [String: Any])["queue_dist_m"])
        XCTAssertEqual(LiveStageRules.queueDistM, q)
    }

    func testQuietAndSheets() {
        XCTAssertTrue(LiveStageRules.quiet(searching: false, act: "ski"))
        XCTAssertFalse(LiveStageRules.quiet(searching: true, act: "lift"))
        XCTAssertTrue(LiveStageRules.hasSheet(.pause))
        XCTAssertFalse(LiveStageRules.hasSheet(.lift))
    }
}
