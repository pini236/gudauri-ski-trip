import XCTest
@testable import GudiDomain

/// The examples of docs/GROWTH.md ("כתובת הדף", and the rule that no coordinates leave the phone).
final class CrashScrubTests: XCTestCase {
    func testCoordinatePairs() {
        XCTAssertEqual(CrashScrub.text("fix at 42.4792, 44.4753 now"), "fix at [coords] now")
        XCTAssertEqual(CrashScrub.text("(-41.65110;44.48130)"), "([coords])")
        XCTAssertEqual(CrashScrub.text("lat=42.4792 lon=44.4753"), "lat=[coords] lon=[coords]")
        XCTAssertEqual(CrashScrub.text("{\"latitude\": 42.47, \"longitude\": 44.47}"), "{\"latitude\": [coords], \"longitude\": [coords]}")
    }

    func testNumbersThatAreNotCoordinatesStay() {
        XCTAssertEqual(CrashScrub.text("elevation 2200.5 m, build 1.2.0"), "elevation 2200.5 m, build 1.2.0")
        XCTAssertEqual(CrashScrub.text("took 3.5, 4.2 s"), "took 3.5, 4.2 s")
    }

    func testUrlKeepsHostAndPathOnly() {
        XCTAssertEqual(CrashScrub.url("https://gudauri-ski-trip.vercel.app/map?x=1&y=2#frag"), "https://gudauri-ski-trip.vercel.app/map")
        XCTAssertEqual(CrashScrub.url("https://gudauri-ski-trip.vercel.app/j/AbC123xy?utm_source=wa"), "https://gudauri-ski-trip.vercel.app/j/")
        XCTAssertEqual(CrashScrub.url("https://gudauri-ski-trip.vercel.app/join/ABCD2345"), "https://gudauri-ski-trip.vercel.app/join/")
        XCTAssertEqual(CrashScrub.url("https://user:pw@host.example/a/b?code=ZZ"), "https://host.example/a/b")
    }

    func testAddressesInsideText() {
        XCTAssertEqual(CrashScrub.text("open https://gudauri-ski-trip.vercel.app/j/AbC123xy?x=1 failed"),
                       "open https://gudauri-ski-trip.vercel.app/j/ failed")
        XCTAssertEqual(CrashScrub.text("route #join/ABCD2345 failed"), "route #join/ failed")
        XCTAssertEqual(CrashScrub.text("bad link /join/ABCD2345"), "bad link /join/")
        XCTAssertEqual(CrashScrub.text("opened app?code=SECRET1 ok"), "opened app ok")
    }

    func testPlainTextIsUntouched() {
        XCTAssertEqual(CrashScrub.text("EXC_BAD_ACCESS in RunCard.draw"), "EXC_BAD_ACCESS in RunCard.draw")
    }
}
