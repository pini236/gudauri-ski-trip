import XCTest
@testable import GudiDomain

/// The bot card flights (I-60, I-64; MOTION.md): the lengths, the out curve, and the shown take that holds the card face up.
final class YanivFlightPathTests: XCTestCase {
    func testDurations() {
        XCTAssertEqual(YanivFlightPath.duration(.botThrow, calm: false), 300)
        XCTAssertEqual(YanivFlightPath.duration(.takeDeck, calm: false), 240)
        XCTAssertEqual(YanivFlightPath.duration(.takePile, calm: false), 740)
        XCTAssertEqual(YanivFlightPath.duration(.takePile, calm: true), 200)
    }

    func testOutCurve() {
        XCTAssertEqual(YanivFlightPath.out(0), 0)
        XCTAssertEqual(YanivFlightPath.out(1), 1)
        var last = 0.0
        for i in 1...20 {
            let v = YanivFlightPath.out(Double(i) / 20)
            XCTAssertGreaterThanOrEqual(v, last); last = v
        }
        // an out curve: most of the way in the first half
        XCTAssertGreaterThan(YanivFlightPath.out(0.5), 0.8)
    }

    func testThrowGrowsAndTurnsUp() {
        let a = YanivFlightPath.pose(.botThrow, ms: 0, calm: false)
        XCTAssertEqual(a.move, 0); XCTAssertEqual(a.face, 0)
        let b = YanivFlightPath.pose(.botThrow, ms: 300, calm: false)
        XCTAssertEqual(b.move, 1); XCTAssertEqual(b.scale, 1); XCTAssertEqual(b.face, 1)
    }

    func testPileTakeHoldsFaceUp() {
        let held = YanivFlightPath.pose(.takePile, ms: 420, calm: false)
        XCTAssertEqual(held.move, 1); XCTAssertEqual(held.face, 1); XCTAssertEqual(held.scale, 0)
        let done = YanivFlightPath.pose(.takePile, ms: 740, calm: false)
        XCTAssertEqual(done.face, 0); XCTAssertEqual(done.scale, 1)
    }

    func testCalmFadesInPlace() {
        let p = YanivFlightPath.pose(.botThrow, ms: 100, calm: true)
        XCTAssertEqual(p.move, 1); XCTAssertEqual(p.alpha, 0.5, accuracy: 1e-9)
    }

    func testTurn() {
        XCTAssertEqual(YanivFlightPath.turnDegrees(1), 0)
        XCTAssertEqual(YanivFlightPath.turnDegrees(0), 0)
        XCTAssertEqual(YanivFlightPath.turnDegrees(0.25), -45)
    }

    func testDealCues() {
        // three seats from seat 1: 1, 2, 0, five cards each; 15 cards 48 ms apart, mine turn up after the last lands
        let c = YanivFlightPath.dealCues(order: [1, 2, 0], counts: [0: 5, 1: 5, 2: 5], mine: 5)
        XCTAssertEqual(c.delays[1]?.first, 0)
        XCTAssertEqual(c.delays[2]?.first, 48)
        XCTAssertEqual(c.delays[0]?.first, 96)
        XCTAssertEqual(c.delays[0]?.last, 14 * 48)
        XCTAssertEqual(c.flips, [970, 1025, 1080, 1135, 1190])
        XCTAssertEqual(c.end, 1440)
        let before = YanivFlightPath.pose(.deal, ms: 50, calm: false, delay: 96, flipAt: 970)
        XCTAssertEqual(before.alpha, 0)
        let landed = YanivFlightPath.pose(.deal, ms: 900, calm: false, delay: 96, flipAt: 970)
        XCTAssertEqual(landed.move, 1); XCTAssertEqual(landed.face, 0)
        XCTAssertEqual(YanivFlightPath.duration(.deal, calm: false, delay: 96, flipAt: 970), 1220)
    }
}
