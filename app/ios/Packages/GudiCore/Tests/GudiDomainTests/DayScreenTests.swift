import XCTest
@testable import GudiDomain

/// The day screen over the recordings of a date: every case of tools/fixtures/day-screen.json (tools/dayrec/dayscreen.py; Android's
/// `DayScreenTest` reads the same file).
final class DayScreenTests: XCTestCase {
    private typealias TL = DayRec.DayTimelineRules
    private typealias O = [String: Any]
    private func i64(_ v: Any?) -> Int64? { (v as? NSNumber)?.int64Value }
    private func dbl(_ v: Any?) -> Double? { (v as? NSNumber)?.doubleValue }

    private func rec(_ o: O) -> DaysByDate.Rec {
        .init(id: o["id"] as! String, start: i64(o["start"])!, first: i64(o["first"]), end: i64(o["end"]), tz: o["tz"] as? String,
              state: .init(rawValue: o["state"] as! String)!, inside: o["inside"] as! Bool, descents: RulesFixture.int(o["descents"]),
              dropM: RulesFixture.num(o["drop_m"]), distM: RulesFixture.num(o["dist_m"]), maxKmh: dbl(o["max_kmh"]), cutAt: i64(o["cut_at"]), record: o["record"] as! Bool,
              stopAt: i64(o["stop_at"]))
    }

    /// The fixture holds only the fields the screen reads.
    private func result(_ o: O) throws -> DayRec.Analysis {
        var r: O = ["analysis": 0, "v": 1, "mode": "day", "points": 1, "falls": [Any]()], s: O = ["ski_s": 0, "lift_s": 0, "lift_rise_m": 0]
        s.merge(o["stats"] as! O) { $1 }
        r.merge(o) { $1 }
        r["stats"] = s
        return try DayRecMomentsTests.analysis(r)
    }

    /// One recording's rows, through the same model and rules as its own page.
    private func rowsOf(_ r: DayRec.Analysis, _ topAt: Int64?) -> [TL.Row] {
        TL.rows(items: DayRec.DayModel.build(r, zone: TimeZone(identifier: "Asia/Tbilisi")!).chapters.flatMap(\.items),
                lifts: r.segments.filter { $0.type == "lift" }.map { .init(t0: $0.t0, name: $0.name!, kind: nil, minutes: Int(($0.t1 - $0.t0) / 60_000), riseM: $0.riseM) },
                stopsOf: { _ in 0 }, topAt: topAt, gapOf: { _ in nil }, kindOf: { _, l in .bench(atopLift: l) })
    }

    private func text(_ r: DayScreen.Row) -> String {
        switch r {
        case .cut(let c): return "cut \(c.t) \(c.at)"
        case .blank(let b): return "unrec \(b.id) \(b.why.rawValue) \(b.t) \(b.at) \(b.to ?? "-")"
        case .unread(let u): return "\(u.rec.state.rawValue) \(u.rec.id) \(u.t) \(u.at) \(u.to ?? "-")"
        case .own(let rec, let x):
            let head = "\(rec.id) \(r.t) \(r.at) "
            switch x {
            case .lift(_, let name, _, let min, _, let q): return head + "lift \(name) \(min) \(q)"
            case .descent(let d, _, let top, _): return head + "descent \(d.gap) \(top)"
            case .queue(_, let m): return head + "queue \(m)"
            case .rest(_, let m, .bench(let l)): return head + "break \(m) \(l ?? "-")"
            case .rest: return head + "break of a place"
            case .walk: return head + "walk"
            }
        }
    }

    private func text(_ o: O) -> String {
        func s(_ k: String) -> String { o[k] as? String ?? "-" }
        func b(_ k: String) -> Bool { o[k] as! Bool }
        let k = s("kind")
        if k == "head" { return "head \(o["part"] as? String ?? s("date")) \(RulesFixture.int(o["descents"]))" }
        let t = i64(o["t"])!
        if k == "cut" { return "cut \(t) \(s("at"))" }
        if k == "unrec" { return "unrec \(s("id")) \(s("reason")) \(t) \(s("at")) \(s("to"))" }
        if ["pending", "failed", "running"].contains(k) { return "\(k) \(s("id")) \(t) \(s("at")) \(s("to"))" }
        let head = "\(s("id")) \(t) \(s("at")) "
        switch k {
        case "lift": return head + "lift \(s("name")) \(RulesFixture.int(o["min"])) \(RulesFixture.int(o["queue"]))"
        case "descent": return head + "descent \(b("gap")) \(b("top"))"
        case "queue": return head + "queue \(RulesFixture.int(o["min"]))"
        case "break": return head + "break \(RulesFixture.int(o["min"])) \(s("after_lift"))"
        default: return head + k
        }
    }

    private func check(_ n: String, _ recs: [DaysByDate.Rec], _ results: [String: DayRec.Analysis], _ want: O, tol: Double) throws {
        let rs = DayScreen.inDay(recs)
        XCTAssertEqual(rs.map(\.id), want["ids"] as! [String], n)
        let page = DayScreen.page(rs)
        XCTAssertEqual(page.rawValue, want["page"] as! String, n)
        if page == .closed { return }
        let nums = DayScreen.numbers(rs, results)
        XCTAssertEqual(nums == nil, RulesFixture.isNull(want["numbers"]), n)
        if let g = nums, let w = want["numbers"] as? O, let p = w["where"] as? O {
            XCTAssertEqual(g.descents, RulesFixture.int(w["descents"]), n)
            XCTAssertEqual(g.dropM, RulesFixture.num(w["drop_m"]), accuracy: tol, n); XCTAssertEqual(g.distM, RulesFixture.num(w["dist_m"]), accuracy: tol, n)
            XCTAssertEqual(g.maxKmh, dbl(w["max_kmh"]), n); XCTAssertEqual(g.maxId, w["max_id"] as? String, n); XCTAssertEqual(g.maxAt, i64(w["max_at"]), n)
            XCTAssertEqual(g.holeOnly, w["hole_only"] as! Bool, n); XCTAssertEqual(g.timeMs, i64(w["time_ms"]), n); XCTAssertEqual(g.hours, w["hours"] as! String, n)
            for (k, v) in [("ski_s", g.spent.ski), ("lift_s", g.spent.lift), ("queue_s", g.spent.queue), ("rest_s", g.spent.rest)] {
                XCTAssertEqual(v, RulesFixture.num(p[k]), accuracy: tol + 1e-6, "\(n) \(k)")
            }
        }
        if page == .one { return }
        XCTAssertEqual(DayScreen.whole(rs), want["whole"] as! Bool, n)
        let groups = DayScreen.rows(recs) { r in rowsOf(results[r.id]!, r.id == nums?.maxId ? nums?.maxAt : nil) }
        let wantRows = RulesFixture.objs(want["rows"])
        XCTAssertEqual(groups.flatMap { g in ["head \(g.date ?? (g.part == 0 ? "morning" : "noon")) \(g.descents)"] + g.rows.map { text($0) } }, wantRows.map { text($0) }, n)
        // the line goes on only to a row of the same recording, and never past the end
        let flat = groups.flatMap(\.rows), of = flat.map { r -> String? in if case .own(let x, _) = r { return x.id }; return nil }
        for i in flat.indices {
            XCTAssertEqual(DayScreen.ends(flat, i), of[i] != nil && i < flat.count - 1 && of[i + 1] != of[i], "\(n) line \(i)")
        }
        let pieces = DayScreen.chart(rs)
        XCTAssertEqual(pieces, RulesFixture.objs(want["chart"]).map { .init(from: i64($0["from"])!, to: i64($0["to"])!, ids: $0["ids"] as? [String] ?? [], minutes: RulesFixture.optInt($0["min"])) }, n)
        for a in RulesFixture.objs(want["axis"]) {
            let axis = DayScreen.Axis(pieces, w: RulesFixture.num(a["w"]), seam: RulesFixture.num(a["seam"]))
            for p in a["x"] as! [[Any]] {
                let x = axis.x(i64(p[0])!)
                XCTAssertEqual(x, RulesFixture.num(p[1]), accuracy: tol, n)
                XCTAssertEqual(axis.x(axis.time(x)), x, accuracy: 0.1, n)
            }
        }
    }

    func testEveryCaseAndEveryDeleteInAnyPhoneZone() throws {
        let fx = try RulesFixture.load("day-screen.json"), cases = RulesFixture.objs(fx["cases"]), tol = RulesFixture.num(fx["tol"])
        XCTAssertGreaterThanOrEqual(cases.count, 32)
        let was = NSTimeZone.default
        defer { NSTimeZone.default = was }
        for zone in ["Asia/Tbilisi", "America/Los_Angeles", "Pacific/Auckland"] {
            NSTimeZone.default = TimeZone(identifier: zone)!
            for c in cases {
                let n = "\(c["name"]!) \(zone)", res = try (c["results"] as! [String: O]).mapValues(result)
                var recs = RulesFixture.objs(c["recordings"]).map(rec)
                XCTAssertEqual(DaysByDate.dates(recs).count, 1, n)
                try check(n, recs, res, c["screen"] as! O, tol: tol)
                let ids = c["delete"] as! [String], after = RulesFixture.objs(c["after"])
                XCTAssertEqual(ids.count, after.count, n)
                for (id, want) in zip(ids, after) {
                    recs.removeAll { $0.id == id }
                    try check("\(n) without \(id)", recs, res, want, tol: tol)
                }
            }
        }
    }

    /// The page of one recording: what came after midnight is last, under its date.
    func testOneRecordingOverMidnight() throws {
        let alone = RulesFixture.objs(try RulesFixture.load("day-screen.json")["alone"])
        XCTAssertGreaterThanOrEqual(alone.count, 7)
        let was = NSTimeZone.default
        defer { NSTimeZone.default = was }
        for zone in ["Asia/Tbilisi", "America/Los_Angeles", "Pacific/Auckland"] {
            NSTimeZone.default = TimeZone(identifier: zone)!
            for c in alone {
                let r = rec(c["recording"] as! O), res = try result(c["result"] as! O)
                let heads = DayScreen.heads(rowsOf(res, res.stats?.maxAt?.t), day: DayUploadSummary.day(start: r.start, tz: r.tz), t: { $0.t0 }, tz: { _ in r.tz })
                let got = heads.flatMap { h -> [String] in
                    let n = h.rows.filter { if case .descent = $0 { return true }; return false }.count
                    return ["head \(h.date ?? (h.part == 0 ? "morning" : "noon")) \(n)"] + h.rows.map { text(DayScreen.Row.own(r, $0)) }
                }
                XCTAssertEqual(got, RulesFixture.objs(c["rows"]).map { text($0) }, "\(c["name"]!) \(zone)")
            }
        }
    }
}
