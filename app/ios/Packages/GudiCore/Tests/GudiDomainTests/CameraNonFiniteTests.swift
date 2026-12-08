import XCTest
@testable import GudiDomain

/// GUDI-IOS-4 (ledger I-57): a NaN or infinite camera, touch or size must never reach an `Int()` or an endless loop.
final class CameraNonFiniteTests: XCTestCase {
    let flat: (Double, Double) -> Double = { _, _ in 1500 }
    let ok = Orbit.start

    func testGestureMovesLeaveANonFiniteCameraWhereItIs() {
        var bad = ok; bad.tx = .nan
        XCTAssertTrue(Moves.pan(bad, w: 390, h: 844, from: 10, 10, to: 20, 20, ground: flat).tx.isNaN)
        XCTAssertTrue(Moves.zoom(bad, w: 390, h: 844, at: 10, 10, factor: 1.1, ground: flat).tx.isNaN)
        XCTAssertTrue(Moves.rotate(bad, w: 390, h: 844, at: 10, 10, angle: 0.1, ground: flat).tx.isNaN)
        var inf = ok; inf.dist = .infinity
        XCTAssertEqual(Moves.pan(inf, w: 390, h: 844, from: 10, 10, to: 20, 20, ground: flat).dist, .infinity)
    }

    func testGestureMovesIgnoreNonFiniteTouchesAndASizeOfZero() {
        XCTAssertEqual(Moves.pan(ok, w: 390, h: 844, from: .nan, 10, to: 20, 20, ground: flat), ok)
        XCTAssertEqual(Moves.pan(ok, w: 0, h: 0, from: 10, 10, to: 20, 20, ground: flat), ok)
        XCTAssertEqual(Moves.zoom(ok, w: 390, h: 844, at: 10, 10, factor: .nan, ground: flat), ok)
        XCTAssertEqual(Moves.zoom(ok, w: 390, h: 844, at: 10, 10, factor: 0, ground: flat), ok)
        XCTAssertEqual(Moves.rotate(ok, w: 390, h: 844, at: .infinity, 10, angle: 0.1, ground: flat), ok)
    }

    func testFiniteMovesStillMove() {
        XCTAssertNotEqual(Moves.pan(ok, w: 390, h: 844, from: 100, 400, to: 160, 440, ground: flat), ok)
        XCTAssertLessThan(Moves.zoom(ok, w: 390, h: 844, at: 195, 422, factor: 2, ground: flat).dist, ok.dist)
    }

    func testHitWithANonFiniteCameraFindsNothing() {
        var bad = ok; bad.pitch = .nan
        XCTAssertNil(Lens(bad, w: 390, h: 844).hit(100, 100, flat))
        XCTAssertNil(Lens(ok, w: 390, h: 0).hit(100, 100, flat))
    }

    func testWrapNeverLoopsOnInfinityOrHugeAngles() {
        XCTAssertEqual(Moves.wrap(.infinity), 0)
        XCTAssertEqual(Moves.wrap(.nan), 0)
        let w = Moves.wrap(1e18)
        XCTAssertTrue(w >= -.pi && w <= .pi)
        XCTAssertEqual(Moves.wrap(0.5), 0.5, accuracy: 1e-12)
        XCTAssertEqual(Moves.wrap(2 * .pi + 0.25), 0.25, accuracy: 1e-9)
        XCTAssertEqual(Moves.wrap(-2 * .pi - 0.25), -0.25, accuracy: 1e-9)
    }

    func testRingGridAtANonFinitePointClampsToTheCorner() {
        let g = LiveRing.Grid(x0: 0, y0: 0, cell: 10, nx: 2, ny: 2, h: [0, 10, 20, 30])
        XCTAssertEqual(g.at(.nan, .nan), 0, accuracy: 0.01)
        XCTAssertEqual(g.at(.infinity, 5), g.at(0, 5), accuracy: 0.01)
    }

    func testSeenWithAHugeDistanceDoesNotOverflow() {
        let r = LiveCamera.seen(points: [(0, 0)], eye: (1e30, 1e30, 1e30), elev: { _, _ in 0 }, box: (-1, 1, -1, 1))
        XCTAssertTrue(r >= 0 && r <= 1)
    }
}
