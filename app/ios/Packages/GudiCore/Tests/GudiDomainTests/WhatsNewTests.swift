import XCTest
import GudiData
@testable import GudiDomain

/// "New this season" over the real site files and the shared fixture: the same cases as Android's WhatsNewTest and
/// WnRulesTest (app/android/.../whatsnew), on the same files.
final class WhatsNewTests: XCTestCase {
    private func site(_ name: String) throws -> Data { try Data(contentsOf: Repo.root.appendingPathComponent("site/data/\(name)")) }
    private func text(_ name: String) throws -> String { String(decoding: try site(name), as: UTF8.self) }
    private func data() throws -> WhatsNew.Data { try XCTUnwrap(WhatsNew.parse(try site("whats-new.json"), try site("new-routes.json"))) }
    private let pistes: Set<String> = ["Pirveli", "Soliko 1", "Soliko 2", "Kikilo 1", "Kikilo 2", "Tatra 1"]

    // ---- the reader (WhatsNewTest)

    func testAnnouncedCountIsSix() throws { XCTAssertEqual(try data().announcedCount, 6) }

    func testEveryRouteIsKnown() throws {
        let d = try data()
        for it in d.items { for r in it.routes { XCTAssertNotNil(d.route(r), "\(it.id) -> \(r)") } }
    }

    func testOnlyMtaLengths() throws {
        let d = try data()
        XCTAssertEqual(WhatsNew.mtaKm(d.route("tatra-3")?.mtaLenM), "3.0")
        XCTAssertEqual(WhatsNew.mtaKm(d.route("kobi-3")?.mtaLenM), "3.0")
    }

    func testSnowParkTbarIsATagNotALine() throws {
        let d = try data(), sp = try XCTUnwrap(d.route("tbar-snowpark"))
        XCTAssertFalse(sp.drawable); XCTAssertNotNil(sp.onLift)
        XCTAssertFalse(d.drawableRoutes().contains { $0.id == "tbar-snowpark" })
        let tb = try XCTUnwrap(d.item("tbars"))
        XCTAssertEqual(WnRules.drawnRoutes(d, tb).map(\.id), ["tbar-tatra"])
        XCTAssertEqual(WnRules.tags(d, tb).map(\.id), ["tbar-snowpark"])
    }

    func testNightAndSnowLists() throws {
        let d = try data()
        // the night item lights its lit line now (rev 4), so no piste is a night ref
        XCTAssertTrue(d.nightRefs().isEmpty)
        XCTAssertTrue(Set(d.snowRefs()).isSuperset(of: ["Soliko 1", "Kikilo 2"]))
    }

    func testReplacedRouteIsNotDrawn() throws {
        let routes = try text("new-routes.json").replacingOccurrences(of: "\"replacedBy\": null", with: "\"replacedBy\": \"Tatra 1\"")
        let d = try XCTUnwrap(WhatsNew.parse(try site("whats-new.json"), Data(routes.utf8)))
        XCTAssertTrue(d.drawableRoutes().isEmpty)
    }

    func testHigherSchemaIsSkipped() throws {
        func bump(_ s: String) -> Data { Data(s.replacingOccurrences(of: "\"schema\": 1", with: "\"schema\": 2", options: [], range: s.range(of: "\"schema\": 1")).utf8) }
        XCTAssertNil(WhatsNew.parse(bump(try text("whats-new.json")), nil))
        XCTAssertNil(WhatsNew.parseRoutes(bump(try text("new-routes.json"))))
    }

    // ---- night lit lines (architect 15.12.2026, conditions 1, 4 and 5); built on synthetic files so they hold before and after the data lands

    private let litRoutes = """
    {"schema": 1, "rev": 9, "routes": [{"id": "tatra-3", "name": "Tatra 3", "kind": "run", "color": "blue", "key": "Tatra 3", "approximate": true,
      "confidence": "medium", "g": [[42.49, 44.49], [42.48, 44.48]]}],
     "litLines": [{"id": "new-goodaura-3", "name": "New Goodaura 3", "g": [[42.485, 44.50], [42.481, 44.505]], "conf": "medium", "src": {"note": "x"}}],
     "somethingNew": {"a": 1}}
    """
    private let litItems = """
    {"schema": 1, "rev": 9, "items": [
      {"id": "tatra-3", "kind": "run", "announced": true, "routes": ["tatra-3"], "text": {"en": {"title": "Tatra 3"}}},
      {"id": "night", "kind": "night", "announced": true, "refs": ["New Goodaura"], "litLines": ["new-goodaura-3"], "place": "New Goodaura 3",
       "text": {"en": {"title": "Night"}}}]}
    """

    func testDecoderIgnoresUnknownTopLevelKeys() throws {
        // a reader of routes[] only must not break on litLines[] or any other new key
        let r = try XCTUnwrap(WhatsNew.parseRoutes(Data(litRoutes.utf8)))
        XCTAssertEqual(r.map(\.id), ["tatra-3"])
        XCTAssertEqual(WhatsNew.parseLitLines(Data(litRoutes.utf8)).map(\.id), ["new-goodaura-3"])
    }

    func testLitLineIsNeverARoute() throws {
        let d = try XCTUnwrap(WhatsNew.parse(Data(litItems.utf8), Data(litRoutes.utf8)))
        let night = try XCTUnwrap(d.item("night"))
        XCTAssertEqual(d.litLines(of: night)?.map(\.id), ["new-goodaura-3"])
        XCTAssertNil(d.route("new-goodaura-3"))
        XCTAssertFalse(d.drawableRoutes().contains { $0.id == "new-goodaura-3" })
        XCTAssertTrue(WnRules.drawnRoutes(d, night).isEmpty)
        XCTAssertFalse(WnRules.lensKeys(d, .new, pistes: []).contains { $0.contains("new-goodaura-3") })
        // the night lens shows the night item's card, never the old lit piste
        XCTAssertEqual(WnRules.lensKeys(d, .night, pistes: ["New Goodaura"]), [WnRules.key("night")])
        XCTAssertEqual(WnTour.nightSlope(night), "New Goodaura 3")
    }

    func testRealNightItemResolvesItsLitLine() throws {
        let d = try data(), night = try XCTUnwrap(d.items.first { $0.kind == .night })
        XCTAssertEqual(d.litLines(of: night)?.map(\.id), ["new-goodaura-3"])
        XCTAssertNil(d.route("new-goodaura-3"))
        XCTAssertEqual(WnTour.nightSlope(night), "New Goodaura 3")
    }

    func testLitLineFallsBackToRefs() throws {
        // an id that does not resolve: today's behaviour (the refs light, the card names the first ref)
        let d = try XCTUnwrap(WhatsNew.parse(Data(litItems.replacingOccurrences(of: "\"litLines\": [\"new-goodaura-3\"]", with: "\"litLines\": [\"nope\"]").utf8),
                                             Data(litRoutes.utf8)))
        let night = try XCTUnwrap(d.item("night"))
        XCTAssertNil(d.litLines(of: night))
        XCTAssertEqual(d.nightRefs(), ["New Goodaura"])
        XCTAssertEqual(WnRules.lensKeys(d, .night, pistes: ["New Goodaura"]), ["New Goodaura"])
    }

    func testUnmarkedLineIsRejected() throws {
        let s = try text("new-routes.json")
        let r = s.replacingOccurrences(of: "\"approximate\": true", with: "\"approximate\": false", options: [], range: s.range(of: "\"approximate\": true"))
        XCTAssertNil(WhatsNew.parseRoutes(Data(r.utf8)))
    }

    func testApproximateUsesFollowTheSharedFixture() throws {
        let cases = RulesFixture.objs(try RulesFixture.load("approx-routes-use.json")["cases"])
        XCTAssertGreaterThanOrEqual(cases.count, 10)
        for c in cases { XCTAssertEqual(WhatsNew.allows(c["use"] as! String), c["allowed"] as! Bool, c["use"] as! String) }
        // lit lines (15.12.2026): their own cases, only `light`
        let lit = RulesFixture.objs(try RulesFixture.load("approx-routes-use.json")["litCases"])
        XCTAssertFalse(lit.isEmpty)
        for c in lit { XCTAssertEqual(WhatsNew.allowsLit(c["use"] as! String), c["allowed"] as! Bool, "lit " + (c["use"] as! String)) }
    }

    func testRunRoutesAreKeyedByTheirMissingName() throws {
        let d = try data()
        XCTAssertEqual(d.route("tatra-3")?.key, "Tatra 3")
        XCTAssertNil(d.route("carpet-covered")?.key)
    }

    func testKobiItemsSitOnTheKobiFace() throws {
        let d = try data()
        XCTAssertEqual(d.item("kobi-3")?.side, "kobi")
        XCTAssertEqual(d.itemForRoute("tatra-3")?.id, "tatra-3")
        XCTAssertTrue(WnRules.onKobi(d, "kobi-3")); XCTAssertFalse(WnRules.onKobi(d, "tatra-3"))
    }

    func testRoutesAreLatLonInGudauri() throws {
        for r in try data().drawableRoutes() {
            for p in r.g { XCTAssert((42.3...42.6).contains(p[0]) && (44.3...44.6).contains(p[1]), r.id) }
        }
    }

    // ---- the rules (WnRulesTest)

    func testNewLensIsTheCoverThenTheSixStopsInMountainOrder() throws {
        XCTAssertEqual(WnRules.lensKeys(try data(), .new, pistes: pistes),
                       ["wn:_cover"] + ["carpet", "tbars", "tatra-3", "night", "snow", "kobi-3"].map { "wn:" + $0 })
    }

    func testNewLensHasNothingUnannounced() throws {
        let k = WnRules.lensKeys(try data(), .new, pistes: pistes)
        for gone in ["kobi-2", "new-goodaura-3", "before-you-go"] { XCTAssertFalse(k.contains("wn:" + gone), gone) }
    }

    func testSnowLensHoldsTheSnowmakingRuns() throws {
        XCTAssertTrue(Set(WnRules.lensKeys(try data(), .snow, pistes: pistes)).isSuperset(of: ["Soliko 1", "Kikilo 2"]))
    }

    func testRunCardNumberIsMtaOnly() throws {
        let d = try data()
        XCTAssertEqual(WnRules.runNum(d, d.item("tatra-3")!).text, "3.0")
        XCTAssertEqual(WnRules.runNum(d, d.item("kobi-3")!).text, "3.0")
    }

    func testLiftCardNumbersAreMtaMetres() throws {
        let d = try data()
        XCTAssertEqual(WnRules.liftNum(d, d.item("tbars")!).text, "600 · 800")
        XCTAssertEqual(WnRules.liftNum(d, d.item("carpet")!).text, "200")
    }

    func testNewChipFirstAtTheSeasonStart() {
        XCTAssertTrue(WnRules.newFirst("2026-12-14")); XCTAssertFalse(WnRules.newFirst("2027-03-01"))
    }

    func testDiscoveryOncePerRev() {
        XCTAssertTrue(WnRules.showDiscovery(seenRev: 0, rev: 1, count: 6, mountainBare: true, firstRunDone: true))
        XCTAssertFalse(WnRules.showDiscovery(seenRev: 1, rev: 1, count: 6, mountainBare: true, firstRunDone: true))
        XCTAssertFalse(WnRules.showDiscovery(seenRev: 0, rev: 1, count: 0, mountainBare: true, firstRunDone: true))
        XCTAssertFalse(WnRules.showDiscovery(seenRev: 0, rev: 1, count: 6, mountainBare: false, firstRunDone: true))
        XCTAssertFalse(WnRules.showDiscovery(seenRev: 0, rev: 1, count: 6, mountainBare: true, firstRunDone: false))
    }



    func testAlongHalf() throws {
        let p = try XCTUnwrap(WnRules.along([0, 0, 10, 0, 10, 10], 0.5))
        XCTAssertEqual(p.0, 10, accuracy: 1e-4); XCTAssertEqual(p.1, 0, accuracy: 1e-4)
    }

    // ---- the mark

    private func c(_ p: Float?...) -> [(Float, Float)?] {
        stride(from: 0, to: p.count, by: 2).map { i in (p[i] == nil || p[i + 1] == nil) ? nil : (p[i]!, p[i + 1]!) }
    }
    private func place(_ c: [[(Float, Float)?]], _ st: [Float] = [], sel: Int = -1) -> [WnRules.Mark] {
        WnRules.place(c, stations: st, station: WnStyle.markStation, merge: WnStyle.markMerge, selected: sel)
    }
    private func placeB(_ c: [[(Float, Float)?]], _ boxes: [Float], sel: Int = -1, near: Bool = false) -> [WnRules.Mark] {
        WnRules.place(c, stations: [], station: WnStyle.markStation, merge: WnStyle.markMerge, selected: sel, boxes: boxes,
                      margin: WnStyle.markMargin, half: WnStyle.markDisc / 2, capHalfW: 26, capHalfH: WnStyle.markCapsuleH / 2, near: near)
    }

    func testMarkAtHalfWhenFree() {
        let m = place([c(100, 100, 110, 100)])
        XCTAssertEqual(m.count, 1); XCTAssertEqual(m[0].x, 100); XCTAssertFalse(m[0].capsule)
    }
    func testMarkSlidesAwayFromAStation() { XCTAssertEqual(place([c(100, 100, 150, 100)], [105, 100]).first?.x, 150) }
    func testStationBlocksOnlyWithin14() { XCTAssertEqual(place([c(100, 100)], [116, 100]).first?.x, 100) }
    func testMarkHiddenEverywhereIsNotDrawn() { XCTAssertTrue(place([c(nil, nil, 100, 100)], [100, 110]).isEmpty) }
    func testCloseMarksMergeFirstStays() { XCTAssertEqual(place([c(100, 100), c(140, 100)]).map(\.route), [0]) }
    func testSecondMarkSlidesBeforeMerging() {
        let m = place([c(100, 100), c(110, 100, 200, 100)])
        XCTAssertEqual(m.map(\.route), [0, 1]); XCTAssertEqual(m[1].x, 200)
    }
    func testAtRestFourMarks() {
        let m = place([c(120, 300), c(220, 360), c(300, 520), c(330, 500), c(80, 600)])
        XCTAssertEqual(m.map(\.route), [0, 1, 2, 4])
    }
    func testSelectedIsTheOnlyMarkAndACapsule() {
        let m = place([c(100, 100), c(300, 100)], sel: 1)
        XCTAssertEqual(m.map(\.route), [1]); XCTAssertTrue(m[0].capsule)
    }
    func testMarkSlidesOffAPeakNameBox() { XCTAssertEqual(placeB([c(100, 100, 110, 100)], [80, 90, 95, 110]).first?.x, 110) }
    func testBoxMarginIsSixPoints() {
        XCTAssertTrue(placeB([c(100, 100)], [113.9, 0, 200, 200]).isEmpty)
        XCTAssertEqual(placeB([c(100, 100)], [114.5, 0, 200, 200]).count, 1)
    }
    func testBoxedEverywhereIsNotDrawn() { XCTAssertTrue(placeB([c(100, 100, 120, 100)], [0, 0, 300, 300]).isEmpty) }
    func testCapsuleIsWiderThanTheDisc() {
        let box: [Float] = [120, 95, 140, 105]
        XCTAssertEqual(placeB([c(100, 100)], box).count, 1)
        XCTAssertTrue(placeB([c(100, 100)], box, sel: 0).isEmpty)
    }
    func testSelectedCapsuleSlidesOutOfItsTag() {
        let m = placeB([c(100, 100, 100, 160)], [60, 80, 160, 120], sel: 0)
        XCTAssertEqual(m.first?.y, 160); XCTAssertEqual(m.first?.capsule, true)
    }
    func testClearOfMarginEdges() {
        XCTAssertFalse(WnRules.clearOf(0, 0, 8, 8, [13, -1, 20, 1], 6))
        XCTAssertTrue(WnRules.clearOf(0, 0, 8, 8, [14.1, -1, 20, 1], 6))
    }
    func testNearViewMarksAreCapsules() {
        let m = placeB([c(100, 100), c(300, 100)], [], near: true)
        XCTAssertEqual(m.map(\.route), [0, 1]); XCTAssertTrue(m.allSatisfy(\.capsule))
    }
    func testNearViewMergesWithinACapsuleWidth() {
        XCTAssertEqual(place([c(100, 100), c(150, 100)]).count, 2)
        XCTAssertEqual(placeB([c(100, 100), c(150, 100)], [], near: true).count, 1)
    }
    func testNearViewKeepsTheCapsuleClearOfBoxes() {
        let box: [Float] = [120, 95, 140, 105]
        XCTAssertEqual(placeB([c(100, 100)], box).count, 1)
        XCTAssertTrue(placeB([c(100, 100)], box, near: true).isEmpty)
    }
    func testStarHasEightPoints() { XCTAssertEqual(WnStyle.star(cx: 0, cy: 0, r: 5).count, 8) }
}
