import XCTest
@testable import GudiDomain

final class LocationAccessTests: XCTestCase {
    private typealias A = DayRec.LocationAccess

    /// The contract's words (docs/GROWTH.md), and nothing else.
    func testTheWords() {
        XCTAssertEqual(A.Auth.allCases.map(\.rawValue), ["always", "when_in_use", "denied", "restricted", "not_determined"])
        let p = A(.whenInUse, precise: true).props
        XCTAssertEqual(Set(p.keys), ["location_auth", "location_precise"])
        XCTAssertEqual(p["location_auth"] as? String, "when_in_use"); XCTAssertEqual(p["location_precise"] as? Bool, true)
    }

    /// Each change once: the permission, the precision, and back again.
    func testAChangeIsToldOnce() {
        var known: A? = A(.whenInUse, precise: true)
        XCTAssertFalse(A.change(&known, to: A(.whenInUse, precise: true)), "the system reports with no change too")
        XCTAssertTrue(A.change(&known, to: A(.denied, precise: true)))
        XCTAssertFalse(A.change(&known, to: A(.denied, precise: true)))
        XCTAssertTrue(A.change(&known, to: A(.whenInUse, precise: true)))
        XCTAssertTrue(A.change(&known, to: A(.whenInUse, precise: false)))
        XCTAssertEqual(known, A(.whenInUse, precise: false))
    }

    func testNothingOutsideARecording() {
        var known: A?
        XCTAssertFalse(A.change(&known, to: A(.denied, precise: true))); XCTAssertNil(known)
    }
}
