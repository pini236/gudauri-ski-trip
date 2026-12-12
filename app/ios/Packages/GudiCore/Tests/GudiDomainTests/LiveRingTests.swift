import XCTest
@testable import GudiDomain

final class LiveRingTests: XCTestCase {
    func grid(_ x0: Float, _ cell: Float, _ n: Int, _ h: Int16) -> LiveRing.Grid {
        LiveRing.Grid(x0: x0, y0: x0, cell: cell, nx: n, ny: n, h: [Int16](repeating: h, count: n * n))
    }

    func testHeightsAreDeltasPerRow() {
        // row 0: 100, +5, -3; row 1: 7, +0, +1
        let v: [Int16] = [100, 5, -3, 7, 0, 1]
        var raw = [UInt8]()
        for x in v { let u = UInt16(bitPattern: x); raw += [UInt8(u & 255), UInt8(u >> 8)] }
        XCTAssertEqual(LiveRing.heights(raw: raw, nx: 3, ny: 2), [100, 105, 102, 7, 7, 8])
        XCTAssertNil(LiveRing.heights(raw: raw, nx: 3, ny: 3))
    }

    func testGridBilinearAndClamp() {
        let g = LiveRing.Grid(x0: 0, y0: 0, cell: 10, nx: 2, ny: 2, h: [0, 10, 20, 30])
        XCTAssertEqual(g.at(5, 5), 15, accuracy: 0.01)
        XCTAssertEqual(g.at(-50, -50), 0, accuracy: 0.01)
    }

    func testRingBendsToItsOwnHeightAtTheEdgeAndLeavesTheMiddle() {
        let ring = LiveRing.build(inner: grid(-3000, 300, 21, 1000), outer: grid(-9000, 1400, 13, 1000),
                                  reliefBox: [-3000, -3000, 3000, 3000], model: [-2000, -2000, 2000, 2000], elev: { _, _ in 2000 })
        XCTAssertEqual(ring.bent(1999, 0, 2000), 1000, accuracy: 20)   // at the edge: the ring's height
        XCTAssertEqual(ring.bent(0, 0, 2000), 2000, accuracy: 0.01)    // deep inside: the model's own
        XCTAssertEqual(ring.indices.count % 3, 0)
        XCTAssertTrue(ring.indices.allSatisfy { Int($0) < ring.points })
        // a level ring has no shadow in the sun; the sun under the horizon is all shade
        XCTAssertTrue(ring.shadows(dir: SIMD3(0, 1, 0)).allSatisfy { $0 == 0 })
        XCTAssertTrue(ring.shadows(dir: SIMD3(1, -0.2, 0)).allSatisfy { $0 == 1 })
    }
}
