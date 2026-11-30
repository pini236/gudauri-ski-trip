import XCTest
@testable import GudiDomain

/// The meeting flag against the cases Android reads too (tools/fixtures/meet-flag.json).
final class MeetFlagsTests: XCTestCase {
    func testTheSharedCases() throws {
        let f = try FX.load("meet-flag")
        let known = Set((f["known"] as! [String]))
        let iso = ISO8601DateFormatter()
        func date(_ s: Any?) -> Date { iso.date(from: s as! String)! }
        let cases = FX.arr(f["cases"])
        XCTAssertGreaterThanOrEqual(cases.count, 8)
        for c in cases {
            let ms = FX.arr(c["meetups"]).map { MeetFlags.In(id: $0["id"] as! String, group: $0["group"] as! String, station: $0["station"] as! String, at: date($0["at"])) }
            let want = FX.arr(c["flags"]).map { ($0["station"] as! String) + "/" + ($0["id"] as! String) }
            let got = MeetFlags.pick(ms, now: date(c["now"]), known: known).map { $0.station + "/" + $0.id }
            XCTAssertEqual(got, want, c["name"] as! String)
        }
    }
    func testThePillNeedsAGroup() {
        XCTAssertFalse(MeetFlags.showsNewMeetupPill(groups: 0))
        XCTAssertTrue(MeetFlags.showsNewMeetupPill(groups: 2))
    }
}
