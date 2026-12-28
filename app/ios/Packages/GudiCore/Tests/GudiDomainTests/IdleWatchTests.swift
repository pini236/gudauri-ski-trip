import XCTest
@testable import GudiDomain

/// The day that stops on its own (m-8, condition 2), the same cases as Android's `IdleWatchTest`.
final class IdleWatchTests: XCTestCase {
    private let min: Int64 = 60_000

    /// A reading a minute (a phone gives one a second) at one place, from `a` to `b` in minutes; the last verdict.
    private func rest(_ w: inout DayRec.IdleWatch, _ a: Int64, _ b: Int64, _ x: Double, _ y: Double) -> DayRec.IdleWatch.Verdict {
        var v = DayRec.IdleWatch.Verdict.fine
        for m in a...b { v = w.feed(m * min, x, y) }
        return v
    }

    func testMovingKeepsTheDayGoing() {
        var w = DayRec.IdleWatch()
        var t: Int64 = 0
        for i in 0..<120 {
            t += min
            XCTAssertEqual(w.feed(t, Double(i) * 100, 0), .fine)
        }
    }

    func testStillInsideTheResortStopsAfterAnHour() {
        var w = DayRec.IdleWatch()
        XCTAssertEqual(w.feed(0, 0, 0), .fine)
        XCTAssertEqual(rest(&w, 1, 57, 5, 5), .fine)
        if case .warn = w.feed(58 * min, 5, 5) {} else { XCTFail("the notice begins two minutes before") }
        if case .warn = w.feed(59 * min, 5, 5) {} else { XCTFail("a notice two minutes before") }
        XCTAssertEqual(w.feed(60 * min, 5, 5), .stop(outside: false))
    }

    func testStillOutsideStopsAfterTwentyMinutes() {
        var w = DayRec.IdleWatch()
        let x = DayRec.IdleWatch.area.x1 + 5000, y = 0.0
        XCTAssertEqual(w.feed(0, x, y), .fine)
        XCTAssertEqual(rest(&w, 1, 17, x, y), .fine)
        XCTAssertEqual(rest(&w, 18, 19, x, y), .warn(leftMs: min))
        XCTAssertEqual(w.feed(20 * min, x, y), .stop(outside: true))
    }

    func testAWalkToTheLiftIsNotStillness() {
        var w = DayRec.IdleWatch()
        XCTAssertEqual(rest(&w, 0, 54, 0, 0), .fine)
        // more than 30 m from where the stillness began: the clock starts again
        XCTAssertEqual(w.feed(55 * min, 100, 0), .fine)
        XCTAssertEqual(rest(&w, 56, 112, 100, 0), .fine)
        XCTAssertEqual(rest(&w, 113, 114, 100, 0), .warn(leftMs: min))
        XCTAssertEqual(w.feed(115 * min, 100, 0), .stop(outside: false))
    }

    /// "Keep recording" on the notice: a whole hour again, and a notice again before its end.
    func testKeepRecordingStartsTheHourAgain() {
        var w = DayRec.IdleWatch()
        XCTAssertEqual(rest(&w, 0, 58, 0, 0), .warn(leftMs: 2 * min))
        w.reset()
        XCTAssertEqual(rest(&w, 59, 116, 0, 0), .fine)
        XCTAssertEqual(rest(&w, 117, 118, 0, 0), .warn(leftMs: min))
        XCTAssertEqual(w.feed(119 * min, 0, 0), .stop(outside: false))
    }

    /// Whatever holes the readings have, inside or outside: a stop never comes without the notice at a reading before it.
    func testNoStopWithoutTheNotice() {
        var seed: UInt64 = 7, stops = 0
        for x in [0.0, DayRec.IdleWatch.area.x1 + 500] {
            for _ in 0..<300 {
                var w = DayRec.IdleWatch(), t: Int64 = 0, warned = false
                for _ in 0..<2000 {
                    seed = seed &* 6364136223846793005 &+ 1442695040888963407
                    let r = Int64(seed >> 40)
                    t += r % 10 == 0 ? r % (90 * min) : 1000 + r % 60_000
                    let v = w.feed(t, x, 0)
                    if case .stop = v { XCTAssertTrue(warned, "stopped with no notice"); stops += 1; break }
                    if case .warn = v { warned = true }
                }
            }
        }
        XCTAssertGreaterThan(stops, 500) // not all: holes of an hour start the time again
    }

    /// The first minute only, and only what is older than the start.
    func testAReadingOlderThanTheStart() {
        let s: Int64 = 1_798_600_000_000
        XCTAssertTrue(DayRec.RecordRules.old(s - 1, started: s, now: s + 500))
        XCTAssertTrue(DayRec.RecordRules.old(s - 61 * min, started: s, now: s + 59_000))
        XCTAssertFalse(DayRec.RecordRules.old(s, started: s, now: s + 500))
        XCTAssertFalse(DayRec.RecordRules.old(s - 10 * min, started: s, now: s + 60_000), "a phone with a wrong clock records")
        XCTAssertFalse(DayRec.RecordRules.old(s - 60 * min, started: s, now: s - 59 * min), "a clock set back in the middle of the day")
    }

    func testTheMinutesOfACutDay() {
        XCTAssertEqual(DayRec.RecordRules.cutMinutes(start: 0, last: 90 * min + 59_000), 90)
        XCTAssertEqual(DayRec.RecordRules.cutMinutes(start: 5000, last: nil), 0)
        XCTAssertEqual(DayRec.RecordRules.cutMinutes(start: 5000, last: 0), 0)
    }

    func testTheResortIsInside() {
        XCTAssertTrue(DayRec.IdleWatch.inside(0, 0))
        XCTAssertFalse(DayRec.IdleWatch.inside(DayRec.IdleWatch.area.x1 + 1, 0))
        XCTAssertFalse(DayRec.IdleWatch.inside(0, DayRec.IdleWatch.area.y0 - 1))
    }

    /// Still for 59 minutes (the notice is on), then a hole: the whole notice is left at the first reading after it.
    func testAHoleDuringTheNotice() {
        let m: Int64 = 60_000
        for hole in [3 * m, 30 * m] {
            var w = DayRec.IdleWatch()
            for i in 0...59 { _ = w.feed(Int64(i) * m, 0, 0) }
            let t = 59 * m + hole
            XCTAssertEqual(w.feed(t, 0, 0), .warn(leftMs: 2 * m))
            XCTAssertEqual(w.feed(t + m, 0, 0), .warn(leftMs: m))
            XCTAssertEqual(w.feed(t + 2 * m, 0, 0), .stop(outside: false))
        }
    }

    /// An hour or more with no reading starts the time again.
    func testAHoleOfAnHour() {
        let m: Int64 = 60_000
        var w = DayRec.IdleWatch()
        for i in 0...59 { _ = w.feed(Int64(i) * m, 0, 0) }
        let t = 119 * m
        XCTAssertEqual(w.feed(t, 0, 0), .fine)
        for i in 1..<58 { XCTAssertEqual(w.feed(t + Int64(i) * m, 0, 0), .fine) }
        XCTAssertEqual(w.feed(t + 58 * m, 0, 0), .warn(leftMs: 2 * m))
    }
}
