import XCTest
@testable import GudiDomain

/// Port of Android `DayPaintTest` (round 4, board L06).
final class DayPaintTests: XCTestCase {
    private func pts(_ n: Int, gapAt: Int = -1, kmh: (Int) -> Double = { _ in 30 }) -> [DayPaint.Pt] {
        (0..<n).map { i in DayPaint.Pt(t: Int64(i) * 1000 + (gapAt >= 0 && gapAt <= i ? 30_000 : 0), x: Float(i) * 10, y: Float(i) * 5, kmh: kmh(i)) }
    }

    func testBandsAreCutAt20_35_50And62() {
        XCTAssertEqual(DayPaint.band(19.9), 0); XCTAssertEqual(DayPaint.band(20), 1); XCTAssertEqual(DayPaint.band(35), 2)
        XCTAssertEqual(DayPaint.band(50), 3); XCTAssertEqual(DayPaint.band(62), 4); XCTAssertEqual(DayPaint.band(120), 4)
        XCTAssertEqual(DayPaint.day[4], 0xE0246E); XCTAssertEqual(DayPaint.night[4], 0xFFF2FA)
    }

    func testOnlyDescentsAreLightAndAGapBreaksTheLine() {
        let p = pts(100, gapAt: 50), t = p.map(\.t)
        let d = DayPaint.build(p, [.init(type: "descent", t0: t[0], t1: t[99]), .init(type: "lift", t0: t[0], t1: t[10]), .init(type: "stop", t0: t[0], t1: t[99])])
        XCTAssertEqual(d.lines.count, 2)
        XCTAssertEqual(d.points, 100)
        XCTAssertEqual(d.lifts.count, 1)
    }

    func testSpeedIsAFiveSecondMean() {
        let p = pts(21) { $0 == 10 ? 100 : 10 }
        let d = DayPaint.build(p, [.init(type: "descent", t0: p.first!.t, t1: p.last!.t)])
        XCTAssertEqual(d.lines[0].band[10], 1)
        XCTAssertEqual(d.lines[0].band[0], 0)
    }

    func testALongDayStaysWithinTheBuffer() {
        let p = pts(30_000)
        let d = DayPaint.build(p, [.init(type: "descent", t0: p.first!.t, t1: p.last!.t)])
        XCTAssertLessThanOrEqual(d.points, DayPaint.maxPoints + 1)
    }

    func testALiftIsDotted() {
        let dots = DayPaint.dots([0, 0, 400, 0])
        XCTAssertEqual(dots.count, 10)
        XCTAssertEqual(dots[0][2] - dots[0][0], 8, accuracy: 1e-3)
    }

    func testFilmRunsTheDayInAMinute() {
        let p = (0..<500).map { DayPaint.Pt(t: Int64($0) * 1000, x: Float($0), y: 0, kmh: 30) }
        let d = DayPaint.build(p, [.init(type: "descent", t0: 0, t1: 99_000), .init(type: "lift", t0: 100_000, t1: 399_000), .init(type: "descent", t0: 400_000, t1: 499_000)])
        let f = DayPaint.film(d, maxAt: nil)
        XCTAssertEqual(f.length, 60_000, accuracy: 1)
        XCTAssertGreaterThan(f.of(99_000), 20_000)
        XCTAssertLessThan(f.of(399_000) - f.of(100_000), 20_000)
        XCTAssertEqual(Double(f.at(f.of(250_000))), 250_000, accuracy: 1500)
        let g = DayPaint.film(d, maxAt: 50_000)
        XCTAssertGreaterThan(g.of(53_000) - g.of(47_000), f.of(53_000) - f.of(47_000))
    }

    func testTheDotIsOnTheTrack() {
        let p = pts(100)
        let d = DayPaint.build(p, [.init(type: "descent", t0: p.first!.t, t1: p.last!.t)])
        let q = d.track.at(p[40].t + 500)!
        XCTAssertTrue(q.x > 380 && q.x < 420)
        XCTAssertEqual(d.t0, p.first!.t); XCTAssertEqual(d.t1, p.last!.t)
    }
}
