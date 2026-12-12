import XCTest
@testable import GudiDomain

/// Shared-fixture helpers for the day rules (R2): each test reads `tools/fixtures/<rule>.json`, which the Android suite reads too.
enum DayRuleFixture {
    static func load(_ name: String) throws -> [String: Any] {
        try JSONSerialization.jsonObject(with: Data(contentsOf: Repo.root.appendingPathComponent("tools/fixtures/\(name).json"))) as! [String: Any]
    }
    static func d(_ v: Any?) -> Double { (v as! NSNumber).doubleValue }
    static func f(_ v: Any?) -> Float { Float((v as! NSNumber).doubleValue) }
    static func i64(_ v: Any?) -> Int64 { (v as! NSNumber).int64Value }
    static func s(_ v: Any?) -> String? { v is NSNull ? nil : v as? String }
    static func i(_ v: Any?) -> Int? { v is NSNull ? nil : (v as? NSNumber)?.intValue }
    static func b(_ v: Any?) -> Bool { (v as! NSNumber).boolValue }
    static func arr(_ v: Any?) -> [[String: Any]] { v as! [[String: Any]] }
    /// A number that may be null (NaN for a point, nil for an optional).
    static func fn(_ v: Any?) -> Float { v is NSNull ? Float.nan : f(v) }
    /// Equal within `tol`, relative above 1.
    static func near(_ a: Double, _ b: Double, _ tol: Double) -> Bool { abs(a - b) <= tol * max(1, abs(b)) }
}
typealias FX = DayRuleFixture

final class KeepRulesTests: XCTestCase {
    func testTheSharedCases() throws {
        let f = try FX.load("keep-rules")
        XCTAssertEqual(KeepRules.minDropM, FX.d(f["min_drop_m"]))
        XCTAssertEqual(KeepRules.freshMs, FX.i64(f["fresh_ms"]))
        // the threshold is the analyzer's own (dayrec-params.json), one number for both
        let p = try FX.load("dayrec-params")
        XCTAssertEqual(KeepRules.minDropM, FX.d((p["segments"] as! [String: Any])["min_descent_drop_m"]))
        let box = (f["box"] as! [Any]).map { FX.f($0) }
        let t = (f["t"] as! [Any]).map { FX.i64($0) }
        let cases = FX.arr(f["cases"])
        XCTAssertGreaterThanOrEqual(cases.count, 7)
        for c in cases {
            let segs = FX.arr(c["segs"]).map { KeepRules.Seg(type: $0["type"] as! String, t0: FX.i64($0["t0"]), t1: FX.i64($0["t1"]), dropM: FX.d($0["drop_m"])) }
            let x = (c["x"] as! [Any]).map { FX.f($0) }, y = (c["y"] as! [Any]).map { FX.f($0) }
            let got = KeepRules.hasRealDescent(segs: segs, t: t, x: x, y: y, box: FX.b(c["box"]) ? box : nil)
            XCTAssertEqual(got, FX.b(c["expect"]), c["name"] as! String)
        }
        for c in FX.arr(f["fresh"]) {
            XCTAssertEqual(KeepRules.fresh(endMs: FX.i64(c["end"]), nowMs: FX.i64(c["now"])), FX.b(c["expect"]), "\(c)")
        }
    }
}

final class DayTitleRulesTests: XCTestCase {
    func testTheSharedCases() throws {
        let f = try FX.load("day-title")
        XCTAssertEqual(DayTitleRules.lastTier, FX.i(f["last_tier"]))
        for c in FX.arr(f["text"]) {
            let got = DayTitleRules.text(title: c["title"] as! String, date: FX.s(c["date"]), range: FX.s(c["range"]), tier: FX.i(c["tier"])!)
            XCTAssertEqual(got, c["expect"] as? String, "\(c)")
        }
        for c in FX.arr(f["next"]) {
            XCTAssertEqual(DayTitleRules.next(tier: FX.i(c["tier"])!, overflow: FX.b(c["overflow"])), FX.i(c["expect"]), "\(c)")
        }
    }

    func testTheDateIsNeverCut() {
        for tier in 0...5 { XCTAssertTrue(DayTitleRules.text(title: "Your day", date: "30.11.2026", range: "09:10", tier: tier).contains("30.11.2026")) }
    }
}

final class HintTimingTests: XCTestCase {
    func testTheRingFollowsTheClock() throws {
        let f = try FX.load("hint-timing")
        let tol = FX.d(f["tol"])
        for c in FX.arr(f["cases"]) {
            XCTAssertEqual(Double(HintTiming.left(elapsedMs: FX.i64(c["elapsed_ms"]), totalMs: FX.i(c["total_ms"])!)), FX.d(c["expect"]), accuracy: tol, "\(c)")
        }
    }
}

final class TripColoursTests: XCTestCase {
    func testTheColoursAreTheBoardsAnchorsSpread() throws {
        let f = try FX.load("trip-colours")
        XCTAssertEqual(TripColours.dayAnchors.map { Int($0) }, (f["day_anchors"] as! [Int]))
        XCTAssertEqual(TripColours.nightAnchors.map { Int($0) }, (f["night_anchors"] as! [Int]))
        let cs = FX.arr(f["colours"])
        XCTAssertGreaterThanOrEqual(cs.count, 10)
        for c in cs {
            let anchors = (c["anchors"] as! [Int]).map { UInt32($0) }
            XCTAssertEqual(TripColours.rgb(FX.i(c["n"])!, anchors: anchors).map { Int($0) }, c["expect"] as! [Int], "\(c)")
        }
    }

    func testTheTripIsTheDaysInItsSkiDaysAndACutDayIsNot() throws {
        let t = try FX.load("trip-colours")["trip_days"] as! [String: Any]
        let tr = t["trip"] as! [String]
        let days = FX.arr(t["days"]).map { TripColours.Listed(date: $0["date"] as! String, hasSummary: !FX.b($0["cut"])) }
        XCTAssertEqual(TripColours.tripDays(days, trip: tr[0]...tr[1]).map { $0.date }, t["expect"] as! [String])
        XCTAssertEqual(TripColours.tripDays(days, trip: nil).map { $0.date }, t["no_trip_expect"] as! [String])
    }
}

final class MyDaysRulesTests: XCTestCase {
    func testTheSharedCases() throws {
        let f = try FX.load("my-days")
        let tol = FX.d(f["tol"])
        XCTAssertEqual(MyDaysRules.bigTextFrom, FX.f(f["big_text_from"]))

        for c in FX.arr(f["frame"]) {
            let pts = (c["pts"] as! [Any]).map { FX.fn($0) }
            let e = c["expect"] as! [String: Any]
            let r = MyDaysRules.frame(pts: pts.isEmpty ? [] : [pts], w: FX.f(c["w"]), h: FX.f(c["h"]), vw: FX.f(c["vw"]), vh: FX.f(c["vh"]))
            let name = c["name"] as! String
            XCTAssertTrue(FX.near(Double(r.k), FX.d(e["k"]), tol), "\(name) k \(r.k)")
            XCTAssertTrue(FX.near(Double(r.ox), FX.d(e["ox"]), tol), "\(name) ox \(r.ox)")
            XCTAssertTrue(FX.near(Double(r.oy), FX.d(e["oy"]), tol), "\(name) oy \(r.oy)")
        }
        for c in FX.arr(f["strip"]) {
            let lines = FX.arr(c["lines"]).map { MyDaysRules.Line(band: ($0["band"] as! [Int]), t: ($0["t"] as! [Any]).map { FX.i64($0) }) }
            XCTAssertEqual(MyDaysRules.strip(lines), c["expect"] as! [Int], "\(c)")
        }
        for c in FX.arr(f["cells"]) {
            let got = MyDaysRules.cells(c["bands"] as! [Int], FX.i(c["n"])!)
            XCTAssertEqual(got, c["expect"] as! [Int], "\(c)")
            if let n = FX.i(c["expect_len"]) { XCTAssertEqual(got.count, n) }
        }
        for c in FX.arr(f["bars"]) {
            let got = MyDaysRules.bars((c["drops"] as! [Any]).map { FX.d($0) })
            let e = (c["expect"] as! [Any]).map { FX.d($0) }
            XCTAssertEqual(got.count, e.count)
            for (a, b) in zip(got, e) { XCTAssertTrue(FX.near(Double(a), b, tol), "\(c)") }
        }
        for c in FX.arr(f["wedge"]) {
            let got = MyDaysRules.wedge(deg: FX.d(c["deg"]), width: FX.f(c["width"]))
            let e = (c["expect"] as! [Any]).map { FX.d($0) }
            for (a, b) in zip(got, e) { XCTAssertTrue(FX.near(Double(a), b, tol), "\(c) got \(got)") }
        }
        for c in FX.arr(f["tag"]) {
            XCTAssertEqual(MyDaysRules.tag(isRecordDay: FX.b(c["record"]), cut: FX.b(c["cut"])).rawValue, c["expect"] as? String)
        }
        let sm = f["sum"] as! [String: Any]
        let s = MyDaysRules.sum((sm["days"] as! [[Any]]).map { (descents: FX.i($0[0])!, dropM: FX.d($0[1]), skiM: FX.d($0[2])) })
        let e = sm["expect"] as! [String: Any]
        XCTAssertEqual(s.days, FX.i(e["days"])); XCTAssertEqual(s.descents, FX.i(e["descents"]))
        XCTAssertEqual(s.dropM, FX.d(e["drop_m"]), accuracy: 1e-6); XCTAssertEqual(s.km, FX.d(e["km"]), accuracy: 1e-6)
        for c in FX.arr(f["same"]) { XCTAssertEqual(MyDaysRules.same(FX.d(c["a"]), FX.d(c["b"])), FX.b(c["expect"]), "\(c)") }
        for c in FX.arr(f["stats_per_row"]) { XCTAssertEqual(MyDaysRules.statsPerRow(fontScale: FX.f(c["font_scale"])), FX.i(c["expect"]), "\(c)") }
        for c in FX.arr(f["shrink"]) { XCTAssertEqual(Double(MyDaysRules.shrink(FX.f(c["sp"]))), FX.d(c["expect"]), accuracy: tol, "\(c)") }
    }
}

final class RecordsTests: XCTestCase {
    private func day(_ j: [String: Any]) -> Records.SavedDay {
        let r = j["result"] as! [String: Any]
        let st = r["stats"] as! [String: Any]
        var stats: [String: Double] = [:]
        for (k, v) in st where v is NSNumber && k != "max_at" { stats[k] = FX.d(v) }
        let at = (st["max_at"] as? [String: Any]).map { (t: FX.i64($0["t"]), lat: FX.d($0["lat"]), lon: FX.d($0["lon"])) }
        let ds = (r["segments"] as! [[String: Any]]).filter { ($0["type"] as? String) == "descent" }.map { s -> Records.Descent in
            var runs: [String] = []
            for l in (s["legs"] as? [[String: Any]]) ?? [] where (l["kind"] as? String) == "run" { for name in l["runs"] as! [String] where !runs.contains(name) { runs.append(name) } }
            return Records.Descent(t0: FX.i64(s["t0"]), t1: FX.i64(s["t1"]), distM: FX.d(s["dist_m"]), runs: runs)
        }
        let items = ((j["moments"] as? [String: Any])?["items"] as? [[String: Any]] ?? []).map { i -> Records.Item in
            let p = i["p"] as? [String: Any]
            return Records.Item(key: i["key"] as! String, what: p?["what"] as? String, ever: (p?["ever"] as? Bool) ?? false,
                                deg: (p?["deg"] as? NSNumber)?.intValue ?? 0, run: p?["run"] as? String)
        }
        return Records.SavedDay(id: j["id"] as! String, start: FX.i64(j["start"]), isDay: (r["mode"] as? String ?? "day") == "day",
                                stats: stats, maxAt: at, descents: ds, items: items)
    }

    func testTheSharedCases() throws {
        let f = try FX.load("records")
        XCTAssertEqual(Records.order, f["order"] as! [String])
        for c in FX.arr(f["cases"]) {
            let name = c["name"] as! String
            let best = (c["best"] as! [String: Any]).mapValues { FX.d($0) }
            let rows = Records.rows(best: best, days: FX.arr(c["days"]).map(day))
            XCTAssertEqual(rows.map { $0.what }, Records.order, name)
            let want = c["expect"] as! [String: Any]
            for r in rows {
                let e = (want[r.what] as? [String: Any]) ?? [:]
                let tag = "\(name) / \(r.what)"
                if let v = e["value"] as? NSNumber { XCTAssertEqual(r.value ?? .nan, v.doubleValue, accuracy: 1e-9, tag) } else { XCTAssertNil(r.value, tag) }
                XCTAssertEqual(r.day?.id, e["day"] as? String, tag)
                XCTAssertEqual(r.runs, e["runs"] as? [String] ?? [], tag)
                XCTAssertEqual(r.fresh, e["fresh"].map { FX.b($0) } ?? false, tag)
                XCTAssertEqual(r.atT, FX.i(e["at_t"]).map { Int64($0) }, tag)
                if let a = e["at"] as? [Any] {
                    XCTAssertEqual(r.at?.lat ?? .nan, FX.d(a[0]), accuracy: 1e-9, tag); XCTAssertEqual(r.at?.lon ?? .nan, FX.d(a[1]), accuracy: 1e-9, tag)
                } else { XCTAssertNil(r.at, tag) }
            }
        }
    }
}

final class StoryRulesTests: XCTestCase {
    func testTheSharedCases() throws {
        let f = try FX.load("story-rules")
        let tol = FX.d(f["tol"])
        XCTAssertEqual(StoryRules.hidden, Set(f["hidden"] as! [String]))
        XCTAssertEqual(StoryRules.momentMs, FX.i64(f["moment_ms"]))
        XCTAssertEqual(StoryRules.glideMs, FX.i(f["glide_ms"]))
        let keys = f["keys"] as! [String]

        for c in FX.arr(f["fill"]) {
            let wordless = Set(c["wordless"] as! [Int])
            let r = StoryRules.fill(keys: (c["keys"] as? [String]) ?? keys, story: c["story"] as! [Int], hasWords: { !wordless.contains($0) })
            XCTAssertEqual(r.cards, c["cards"] as! [Int], "\(c)"); XCTAssertEqual(r.more, c["more"] as! [Int], "\(c)")
        }
        for c in FX.arr(f["tap_back"]) { XCTAssertEqual(StoryRules.tapBack(x: FX.f(c["x"]), width: FX.f(c["width"]), rtl: FX.b(c["rtl"])), FX.b(c["expect"]), "\(c)") }
        for c in FX.arr(f["next"]) { XCTAssertEqual(StoryRules.next(FX.i(c["i"])!, count: FX.i(c["count"])!), FX.i(c["expect"]), "\(c)") }
        for c in FX.arr(f["prev"]) { XCTAssertEqual(StoryRules.prev(FX.i(c["i"])!), FX.i(c["expect"]), "\(c)") }
        for c in FX.arr(f["segment_fill"]) {
            XCTAssertEqual(Double(StoryRules.segmentFill(seg: FX.i(c["seg"])!, cur: FX.i(c["cur"])!, frac: FX.f(c["frac"]))), FX.d(c["expect"]), accuracy: tol, "\(c)")
        }
        for c in FX.arr(f["button"]) {
            XCTAssertEqual(StoryRules.button(kind: c["kind"] as! String, pressed: FX.s(c["pressed"]), saved: FX.b(c["saved"]), failKind: FX.s(c["fail"])).rawValue, c["expect"] as? String, "\(c)")
        }
        for c in FX.arr(f["button_fill"]) {
            let p: Float? = c["progress"] is NSNull ? nil : FX.f(c["progress"])
            XCTAssertEqual(Double(StoryRules.fill(video: FX.b(c["video"]), progress: p)), FX.d(c["expect"]), accuracy: tol, "\(c)")
        }
        for c in FX.arr(f["ease"]) { XCTAssertEqual(Double(StoryRules.ease(FX.f(c["f"]))), FX.d(c["expect"]), accuracy: tol, "\(c)") }
        var last: Float = 0
        for k in 1...10 { let v = StoryRules.ease(Float(k) / 10); XCTAssertGreaterThanOrEqual(v, last); last = v }
        for c in FX.arr(f["lerp"]) { XCTAssertEqual(Double(StoryRules.lerp(FX.f(c["a"]), FX.f(c["b"]), FX.f(c["f"]))), FX.d(c["expect"]), accuracy: tol, "\(c)") }
        for c in FX.arr(f["pin"]) { XCTAssertEqual(StoryRules.pin(key: c["key"] as! String, deg: FX.i(c["deg"]), kmh: FX.i(c["kmh"])), FX.s(c["expect"]), "\(c)") }
        for c in FX.arr(f["solo"]) { XCTAssertEqual(StoryRules.solo(cards: FX.i(c["cards"])!), FX.b(c["expect"]), "\(c)") }
        for c in FX.arr(f["clock"]) { XCTAssertEqual(StoryRules.clock(FX.i64(c["ms"])), c["expect"] as? String, "\(c)") }
        for c in FX.arr(f["clock_pair"]) { XCTAssertEqual(StoryRules.clockPair(posMs: FX.i64(c["pos"]), totalMs: FX.i64(c["total"])), c["expect"] as? String) }
        for c in FX.arr(f["video_frac"]) { XCTAssertEqual(Double(StoryRules.videoFrac(posMs: FX.i64(c["pos"]), totalMs: FX.i64(c["total"]))), FX.d(c["expect"]), accuracy: tol, "\(c)") }
        for c in FX.arr(f["press"]) {
            XCTAssertEqual(StoryRules.press(kind: c["kind"] as! String, pressed: FX.s(c["pressed"]), queued: FX.s(c["queued"])).rawValue, c["expect"] as? String, "\(c)")
        }
        for c in FX.arr(f["toggle"]) {
            XCTAssertEqual(StoryRules.toggle(StoryRules.Film(rawValue: c["state"] as! String)!).rawValue, c["expect"] as? String, "\(c)")
        }
        for c in FX.arr(f["card_size"]) {
            let r = StoryRules.cardSize(maxW: FX.f(c["max_w"]), maxH: FX.f(c["max_h"]), video: FX.b(c["video"]))
            let e = (c["expect"] as! [Any]).map { FX.d($0) }
            XCTAssertEqual(Double(r.w), e[0], accuracy: 0.01, "\(c)"); XCTAssertEqual(Double(r.h), e[1], accuracy: 0.01, "\(c)")
        }
    }
}
