import XCTest
@testable import GudiDomain

final class NotifOfferTests: XCTestCase {
    func testAtMostTwiceOncePerMeetup() {
        XCTAssertEqual(NotifOffer.next(meetups: ["a", "b"], offered: [], count: 0), "a")
        XCTAssertEqual(NotifOffer.next(meetups: ["a", "b"], offered: ["a"], count: 1), "b")
        XCTAssertNil(NotifOffer.next(meetups: ["a", "b", "c"], offered: ["a", "b"], count: 2))
        XCTAssertNil(NotifOffer.next(meetups: ["a"], offered: ["a"], count: 1))
        XCTAssertNil(NotifOffer.next(meetups: [], offered: [], count: 0))
    }
}
