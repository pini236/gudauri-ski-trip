import XCTest
@testable import GudiData
@testable import GudiDomain

/// The selection moment's rules against `tools/fixtures/stage-moment.json` (Android's values in PeakScreen.kt and PictureStage.kt).
final class StageMomentTests: XCTestCase {
    func fixture() throws -> [String: Any] {
        try JSONSerialization.jsonObject(with: Data(contentsOf: Repo.root.appendingPathComponent("tools/fixtures/stage-moment.json"))) as! [String: Any]
    }
    func d(_ o: [String: Any], _ k: String) -> Double { (o[k] as! NSNumber).doubleValue }

    func testTimingsAreTheFixtures() throws {
        let f = try fixture()
        XCTAssertEqual(StageMoment.revealMs, d(f, "reveal_ms")); XCTAssertEqual(StageMoment.settleMs, d(f, "settle_ms"))
        XCTAssertEqual(StageMoment.momentMs, d(f, "moment_ms")); XCTAssertEqual(StageMoment.closeDelayMs, d(f, "close_delay_ms"))
        XCTAssertEqual(StageMoment.closeMs, d(f, "close_ms")); XCTAssertEqual(StageMoment.sheetDelayMs, d(f, "sheet_delay_ms"))
        XCTAssertEqual(StageMoment.againMs, d(f, "again_ms")); XCTAssertEqual(StageMoment.reducedMs, d(f, "reduced_ms"))
        let v = f["veil"] as! [String: Any], c = f["corridor"] as! [String: Any], g = f["ghost"] as! [String: Any]
        XCTAssertEqual(StageMoment.veilAlpha, d(v, "alpha"))
        XCTAssertEqual(StageMoment.corridorAlphaDay, d(c, "alpha_day")); XCTAssertEqual(StageMoment.corridorAlphaNight, d(c, "alpha_night"))
        XCTAssertEqual(StageMoment.corridorWidthM, d(c, "width_m")); XCTAssertEqual(StageMoment.corridorBlurM, d(c, "blur_m"))
        XCTAssertEqual(StageMoment.ghostNamed, d(g, "named")); XCTAssertEqual(StageMoment.ghostUnnamed, d(g, "unnamed"))
        XCTAssertEqual(StageMoment.liftDim, d(f, "lift_dim"))
        XCTAssertEqual(StageMoment.kmBeadM, d(f, "km_bead_m")); XCTAssertEqual(StageMoment.arrowM, d(f, "arrow_m"))
        let n = f["near_scale"] as! [String: Any]
        XCTAssertEqual(StageMoment.nearRuns, d(n, "runs")); XCTAssertEqual(StageMoment.nearLifts, d(n, "lifts")); XCTAssertEqual(StageMoment.nearS, d(n, "s"))
        XCTAssertEqual(StageMoment.farS, d(n, "far_s")); XCTAssertEqual(StageMoment.sheetPt, d(n, "sheet_pt")); XCTAssertEqual(StageMoment.bottomFadePt, d(n, "bottom_fade_pt"))
        XCTAssertEqual(StageMoment.beadPx, d(f["line"] as! [String: Any], "bead_px"))
    }

    func testTheMomentRunsInTheHandoffsOrder() {
        let a = StageMoment.frame(ms: 0)
        XCTAssertEqual(a, StageMoment.Frame(dim: 0, head: 0, settle: 0, close: 0, sign: 0, sheet: false))
        let b = StageMoment.frame(ms: 300)
        XCTAssertEqual(b.dim, 0.5, accuracy: 1e-9); XCTAssertEqual(b.head, 0.5, accuracy: 1e-9); XCTAssertEqual(b.close, 0); XCTAssertFalse(b.sheet)
        let c = StageMoment.frame(ms: 600)
        XCTAssertEqual(c.dim, 1); XCTAssertEqual(c.head, 1); XCTAssertEqual(c.settle, 0); XCTAssertGreaterThan(c.close, 0); XCTAssertFalse(c.sheet)
        let e = StageMoment.frame(ms: 900)
        XCTAssertEqual(e.settle, 1); XCTAssertEqual(e.close, 1, accuracy: 1e-9); XCTAssertTrue(e.sheet); XCTAssertEqual(e.sign, 1, accuracy: 1e-9)
    }

    func testAgainShadesIn200AndReducedDoesNotMoveOrRun() {
        XCTAssertEqual(StageMoment.frame(ms: 100, again: true).dim, 0.5, accuracy: 1e-9)
        let r = StageMoment.frame(ms: 100, reduced: true)
        XCTAssertEqual(r.dim, 0.5, accuracy: 1e-9); XCTAssertEqual(r.head, 1); XCTAssertEqual(r.close, 0); XCTAssertFalse(r.sheet)
        XCTAssertTrue(StageMoment.frame(ms: 200, reduced: true).sheet)
    }

    func testEaseIsMonotoneFromZeroToOne() {
        XCTAssertEqual(StageMoment.ease(0), 0, accuracy: 1e-6); XCTAssertEqual(StageMoment.ease(1), 1, accuracy: 1e-6)
        var last = 0.0
        for i in 1...20 { let v = StageMoment.ease(Double(i) / 20); XCTAssertGreaterThanOrEqual(v, last); last = v }
        XCTAssertGreaterThan(StageMoment.ease(0.5), 0.5)   // (.2, 0, 0, 1) leaves fast
    }

    func testSignTextAndGondolas() {
        XCTAssertEqual(StageMoment.signText(ref: "7A", name: "Tatra 2"), "7A · Tatra 2")
        XCTAssertEqual(StageMoment.signText(ref: nil, name: "Tatra 2"), "Tatra 2")
        XCTAssertEqual(StageMoment.signText(ref: "  ", name: "Baby"), "Baby")
        XCTAssertTrue(StageMoment.isGondola(kind: "gondola")); XCTAssertFalse(StageMoment.isGondola(kind: "chair_lift"))
    }

    private func seg(_ n: Int, hidden: Set<Int> = []) -> MarkSeg {
        MarkSeg(x: (0..<n).map { Double($0) }, y: (0..<n).map { _ in 0 }, vis: (0..<n).map { !hidden.contains($0) },
                m: (0..<n).map { Double($0) * 10 }, cls: (0..<n).map { $0 % 4 })
    }

    func testBeadsEvery500mAndOnlyWhereSeen() {
        let g = seg(120)   // 1190 m
        XCTAssertEqual(StageBeads.km(g).map { $0.m }, [500, 1000])
        let h = seg(120, hidden: Set(48...52))
        XCTAssertEqual(StageBeads.km(h).map { $0.m }, [1000])
    }

    func testArrowsEvery240m() {
        let g = seg(100)
        XCTAssertEqual(StageBeads.arrows(g), [25, 50, 75])
    }

    func testNightBeadsFollowTheScreenSpacing() {
        let g = seg(101)   // 1000 m
        XCTAssertEqual(StageBeads.night(g, s: 0.21, pw: 1).count, Int(1000 / (10.5 / 0.21)) + 1)
        XCTAssertLessThan(StageBeads.night(g, s: 0.128, pw: 1).count, StageBeads.night(g, s: 0.21, pw: 1).count)
    }

    func testSegPositionAndDirection() {
        let g = seg(5)
        XCTAssertEqual(g.at(15).x, 1.5, accuracy: 1e-9)
        XCTAssertEqual(g.dir(15).x, 1, accuracy: 1e-9)
        XCTAssertEqual(g.lines(to: 25).first?.count, 4)   // 0,1,2 and the cut point
    }

    func testSlopeClassesAreTheSitesBands() {
        XCTAssertEqual([10.0, 15, 24.9, 25, 29.9, 30, 50].map(RunMarks.slopeClass), [0, 1, 1, 2, 2, 3, 3])
    }

    #if canImport(Compression)
    func testTheCloseUpRuleGivesAndroidsTwelveRuns() throws {
        let c = try PeakContract.parse(Data(contentsOf: Repo.root.appendingPathComponent("site/data/peak.json")))
        let want = Set(((try fixture())["near"] as! [String: Any])["keys"] as! [String])
        XCTAssertEqual(StageMoment.nearKeys(c.view("front")!), want)
    }

    func testThePictureCarriesItsDrawingDetails() throws {
        let v = try PeakContract.parse(Data(contentsOf: Repo.root.appendingPathComponent("site/data/peak.json"))).view("front")!
        XCTAssertEqual(v.names.map(\.t), ["Sadzele", "Bidara", "Kudebi", "New Gudauri"])
        XCTAssertFalse(v.details["day"]!.isEmpty); XCTAssertFalse(v.details["night"]!.isEmpty)
        XCTAssertEqual(Set(v.shadows.shadow.keys), ["dawn", "morning", "noon", "after", "sunset"])
        XCTAssertTrue(v.lifts.contains { !$0.towers.isEmpty && !$0.cabins.isEmpty && !$0.stations.isEmpty })
        XCTAssertEqual(v.zoom?.k ?? 0, 1.95312, accuracy: 1e-5)
    }
    #endif
}

final class StageNamesTests: XCTestCase {
    func testANameThatWouldTouchAnEarlierOneIsLeftOut() {
        let a = PeakContract.Name(t: "A", sub: nil, x: 100, y: 100), b = PeakContract.Name(t: "B", sub: nil, x: 110, y: 104), c = PeakContract.Name(t: "C", sub: 5, x: 300, y: 100)
        let p = StageNames.layout([a, b, c], place: PicturePlace(k: 1, x: 0, y: 0), pad: 2, measure: { _ in (w: 40, h: 14) })
        XCTAssertEqual(p.map { $0.index }, [0, 2])
        XCTAssertEqual(p[1].x, 300)
    }
    func testReservedPlacesCountAsTaken() {
        let a = PeakContract.Name(t: "A", sub: nil, x: 100, y: 100)
        let p = StageNames.layout([a], place: PicturePlace(k: 1, x: 0, y: 0), pad: 0, measure: { _ in (w: 40, h: 14) },
                                  reserved: [StageGeo.Box(l: 90, t: 90, r: 110, b: 110)])
        XCTAssertTrue(p.isEmpty)
    }
}
