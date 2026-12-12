import XCTest
@testable import GudiDomain

/// K07 (the shelf of runs): the orders match the designer's, on today's data (village.json, read by the Android suite too), and
/// the second version's rules match tools/fixtures/shelf.json.
final class ShelfRulesTests: XCTestCase {
    typealias X = RulesFixture

    private func village() throws -> [String: Any] {
        return try X.loadAt("design/handoff/2026-11-24-redesign-village-shelf-lenses/village.json")["shelf"] as! [String: Any]
    }

    private func villageRuns() throws -> [ShelfRun] {
        return X.objs(try village()["runs"]).map { o in
            ShelfRun(key: o["key"] as! String, title: o["name"] as! String, color: o["color"] as! String, kind: o["kind"] as! String,
                     len: X.int(o["len"]), drop: X.int(o["drop"]), steep: X.int(o["steep"]),
                     lift: X.optStr(o["group"]), back: X.optStr(o["back"]), backMin: X.optStr(o["back_min"]))
        }
    }

    private func strings(_ v: Any?) -> [String] { v as! [String] }

    func testByLiftFromTheVillageUpAndTheRunsWithNoLiftLast() throws {
        let want = X.objs(try village()["by_lift"])
        var bottoms: [String: Float] = [:]
        for o in want where !X.isNull(o["lift"]) { bottoms[o["lift"] as! String] = X.f(o["bottom_m"]) }
        let got = Shelf.byLift(try villageRuns(), bottom: { bottoms[$0] })
        XCTAssertEqual(got.map(\.lift), want.map { X.optStr($0["lift"]) })
        XCTAssertEqual(got.map(\.keys), want.map { strings($0["runs"]) })
    }

    func testEasyToHardByColourThenTheSteepestStretch() throws {
        let got = Shelf.easyToHard(try villageRuns())
        XCTAssertEqual(got.flatMap(\.keys), strings(try village()["easy_to_hard"]))
        XCTAssertEqual(got.map(\.color), ["green", "blue", "red", "black"])
    }

    func testTheLongestFirst() throws {
        XCTAssertEqual(Shelf.longest(try villageRuns())[0].keys, strings(try village()["longest"]))
    }

    func testInTheSunAtLeastHalfThenTheShade() throws {
        let share: [String: Float] = ["Tatra 1": 0.9, "Kobi": 0.5, "Pirveli": 0.2]
        let runs = try villageRuns()
        let g = Shelf.bySun(runs.filter { share[$0.key] != nil }, sunShare: { share[$0] ?? 0 })
        XCTAssertEqual(g.map(\.keys), [["Tatra 1", "Kobi"], ["Pirveli"]])
        XCTAssertEqual(g.map(\.sun), [true, false])
        // the sun down: "in the sun now" is off, and the shelf is by lift
        XCTAssertEqual(Shelf.groups(.sun, runs: runs, bottom: { _ in nil }, sunShare: nil), Shelf.byLift(runs, bottom: { _ in nil }))
    }

    func testTheCardItOpensOnAndKeepsAcrossOrders() throws {
        let runs = try villageRuns()
        let flat = Shelf.flat(Shelf.easyToHard(runs))
        XCTAssertEqual(Shelf.start(flat, last: "Kudebi 1", hereRun: "Tatra 1", hereLift: nil), flat.firstIndex { $0.key == "Kudebi 1" })
        XCTAssertEqual(Shelf.start(flat, last: nil, hereRun: "Tatra 1", hereLift: nil), flat.firstIndex { $0.key == "Tatra 1" })
        let byLift = Shelf.flat(Shelf.byLift(runs, bottom: { _ in nil }))
        XCTAssertEqual(Shelf.start(byLift, last: nil, hereRun: nil, hereLift: "Kudebi"), byLift.firstIndex { $0.group.lift == "Kudebi" })
        XCTAssertEqual(Shelf.start(flat, last: nil, hereRun: nil, hereLift: nil), 0)
        let long = Shelf.flat(Shelf.longest(runs))
        XCTAssertEqual(long[Shelf.keep(long, key: "Sadzele 1")].key, "Sadzele 1")
    }

    // MARK: version 2 (tools/fixtures/shelf.json)

    private func fixtureRuns(_ f: [String: Any]) -> [ShelfRun] {
        return X.objs(f["runs"]).map { o in
            ShelfRun(key: o["key"] as! String, title: o["key"] as! String, color: o["color"] as! String, kind: "run", len: X.int(o["len"]), drop: 200,
                     steep: X.int(o["steep"]), lift: X.optStr(o["lift"]), back: X.optStr(o["back"]), backMin: X.optStr(o["backMin"]), top: 2500)
        }
    }

    func testLengthsInKilometresOrUnderAThousandInMetres() throws {
        let f = try X.load("shelf.json")
        for c in X.objs(f["length"]) {
            let e = c["expect"] as! [Any]
            let got = Shelf.length(X.int(c["m"]))
            XCTAssertEqual(got.text, e[0] as! String, "\(c)"); XCTAssertEqual(got.km, e[1] as! Bool, "\(c)")
        }
        for c in X.objs(f["sortOf"]) { XCTAssertEqual(ShelfSort.of(X.optStr(c["id"])), ShelfSort(rawValue: c["expect"] as! String)) }
    }

    func testOpenFirstThenClosedThenUnknown() throws {
        let f = try X.load("shelf.json")
        let o = f["byOpen"] as! [String: Any]
        let st = o["open"] as! [String: Any]
        let g = Shelf.byOpen(fixtureRuns(f), bottom: { _ in 0 }, runOpen: { X.optBool(st[$0]) })
        XCTAssertEqual(g.flatMap(\.keys), strings(o["expectKeys"]))
        XCTAssertEqual(g.map(\.open), (o["expectOpen"] as! [Any]).map { X.optBool($0) })
    }

    func testChipsAndTheFirstOpenChoiceWithNoLiftChip() throws {
        let f = try X.load("shelf.json")
        XCTAssertEqual(ShelfSort.chips.map(\.rawValue), f["chips"] as! [String])
        for o in X.objs(f["initial"]) {
            XCTAssertEqual(ShelfSort.initial(X.optStr(o["id"])).rawValue, o["expect"] as! String, "\(String(describing: o["id"]))")
        }
    }

    func testSnowMostFirst() throws {
        let f = try X.load("shelf.json")
        let s = f["bySnow"] as! [String: Any]
        let cm = s["cm"] as! [String: Any]
        XCTAssertEqual(Shelf.bySnow(fixtureRuns(f), snowCm: { X.num(cm[$0]) })[0].keys, strings(s["expect"]))
    }

    func testLitAndRanks() throws {
        let f = try X.load("shelf.json")
        let l = f["lit"] as! [String: Any]
        let flat = Shelf.flat(Shelf.longest(fixtureRuns(f)))
        let lg = l["longest"] as! [String: Any]
        XCTAssertEqual(Shelf.lit(.long, group: nil, flat: flat), Set(strings(lg["expectLit"])))
        XCTAssertEqual(Shelf.ranks(.long, flat: flat), strings(lg["expectRanks"]))
        let bl = l["byLift"] as! [String: Any]
        XCTAssertTrue(Shelf.ranks(.lift, flat: flat).isEmpty)
        let g = ShelfGroup(keys: strings(bl["group"]), lift: "A")
        XCTAssertEqual(Shelf.lit(.lift, group: g, flat: flat), Set(strings(bl["expectLit"])))
        XCTAssertTrue(Shelf.lit(.sun, group: g, flat: flat).isEmpty)
    }

    func testTickHeightAndHit() throws {
        let f = try X.load("shelf.json")
        for c in X.objs(f["tickHeight"]) { XCTAssertEqual(Shelf.tickHeight(X.f(c["v"]), X.f(c["lo"]), X.f(c["hi"])), X.f(c["expect"]), accuracy: 0.0001) }
        for c in X.objs(f["tickAt"]) { XCTAssertEqual(Shelf.tickAt(x: X.f(c["x"]), width: X.f(c["width"]), n: X.int(c["n"]), rtl: c["rtl"] as! Bool), X.int(c["expect"]), "\(c)") }
    }

    func testAnswersFollowTheTable() throws {
        let f = try X.load("shelf.json")
        for c in X.objs(f["answers"]) {
            let o = c["run"] as! [String: Any]
            let r = ShelfRun(key: o["key"] as! String, title: o["key"] as! String, color: o["color"] as! String, kind: "run", len: X.int(o["len"]), drop: 200,
                             steep: X.int(o["steep"]), lift: X.optStr(o["lift"]), back: X.optStr(o["back"]), backMin: X.optStr(o["backMin"]), top: 2500)
            let got = ShelfAnswers.answer(ShelfSort(rawValue: c["sort"] as! String)!, r, rank: X.int(c["rank"]), n: X.int(c["n"]),
                                          sunShare: X.optF(c["sunShare"]), open: X.optBool(c["open"]), snowCm: X.isNull(c["snowCm"]) ? nil : X.num(c["snowCm"]))
            let e = c["expect"] as! [String: Any]
            XCTAssertEqual(got.num, e["num"] as! String, "\(c)")
            XCTAssertEqual(got.unit.rawValue, e["unit"] as! String, "\(c)")
            XCTAssertEqual(got.cap.rawValue, e["cap"] as! String, "\(c)")
            XCTAssertEqual(got.a, e["a"] as! String, "\(c)"); XCTAssertEqual(got.b, e["b"] as! String, "\(c)")
        }
    }

    func testTicksMarkGroupStartsAndTones() throws {
        let f = try X.load("shelf.json")
        let runs = fixtureRuns(f)
        let by = Dictionary(uniqueKeysWithValues: runs.map { ($0.key, $0) })
        let flat = Shelf.flat(Shelf.byLift(runs, bottom: { _ in 0 }))
        let t = ShelfAnswers.ticks(.lift, flat: flat, by: by, sunShare: { _ in nil }, open: { _ in nil }, snowCm: { _ in nil })
        let e = (f["ticks"] as! [String: Any])["lift"] as! [String: Any]
        XCTAssertEqual(t.count, X.int(e["expectCount"]))
        XCTAssertEqual(t.filter(\.groupStart).count, X.int(e["expectGroupStarts"]))
        XCTAssertTrue(t.allSatisfy { $0.h == X.f(e["expectAllHeight"]) })
        let oe = (f["ticks"] as! [String: Any])["open"] as! [String: Any]
        let st = oe["open"] as! [String: Any]
        let o = ShelfAnswers.ticks(.open, flat: flat, by: by, sunShare: { _ in nil }, open: { X.optBool(st[$0]) }, snowCm: { _ in nil })
        for (k, tone) in oe["expectTones"] as! [String: String] { XCTAssertEqual(o.first { $0.key == k }?.tone.rawValue, tone) }
    }

    func testTheStationOpensOnceForEachRide() {
        var s = StationAuto()
        XCTAssertNil(s.feed(onLift: "Kudebi", toTop: { _ in 500 }))
        XCTAssertNil(s.feed(onLift: nil, toTop: { _ in 200 }))
        XCTAssertEqual(s.feed(onLift: nil, toTop: { _ in 60 }), "Kudebi")
        XCTAssertNil(s.feed(onLift: nil, toTop: { _ in 60 }))
    }

    func testStripHeadSaysTheSunNameOnce() {
        XCTAssertTrue(Shelf.groupTitleLeads(ShelfGroup(keys: ["a"], sun: true)))
        XCTAssertTrue(Shelf.groupTitleLeads(ShelfGroup(keys: ["a"], open: true)))
        XCTAssertFalse(Shelf.groupTitleLeads(ShelfGroup(keys: ["a"], sun: false)))
        XCTAssertFalse(Shelf.groupTitleLeads(ShelfGroup(keys: ["a"], open: false)))
        XCTAssertFalse(Shelf.groupTitleLeads(ShelfGroup(keys: ["a"], lift: "L")))
        XCTAssertFalse(Shelf.groupTitleLeads(nil))
    }
}
