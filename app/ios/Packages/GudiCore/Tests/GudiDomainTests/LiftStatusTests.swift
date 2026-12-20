import XCTest
import GudiData
@testable import GudiDomain

/// The same cases as Android's LiftStatusTest: the site's /api/status, read the way the site does.
final class LiftStatusTests: XCTestCase {
    private let t0: Int64 = 1_799_740_800_000 // 2027-01-12T08:00:00Z
    private let sample = #"{"updated":"2027-01-12T08:00:00Z","lifts":{"Goodaura":{"open":true},"Sadzele":{"open":false,"reason":"wind"},"Kudebi":{"open":false}},"pistes":{"Tatra 2":{"open":false},"Kudebi 1":{"open":true}}}"#
    private func report(_ s: String) -> Report { Report.parse(Data(s.utf8))! }

    func testTheSitesRules() throws {
        let app = try String(contentsOf: Repo.root.appendingPathComponent("site/js/app.js"), encoding: .utf8)
        XCTAssertTrue(app.contains("STALE=30*6e4"), "30 minutes, as on the site")
        XCTAssertTrue(app.contains("fetch('api/status'"), "the same file")
        XCTAssertTrue(app.contains("setInterval(load,5*6e4)"), "every five minutes")
        XCTAssertEqual(LiftStatus.staleMs, 30 * 60_000)
        XCTAssertEqual(LiftStatus.everyMs, 5 * 60_000)
    }

    func testAReportNeedsATimeAndLifts() {
        XCTAssertNil(Report.parse(Data(#"{"lifts":{}}"#.utf8)))
        XCTAssertNil(Report.parse(Data(#"{"updated":"2027-01-12T08:00:00Z"}"#.utf8)))
        XCTAssertNil(Report.parse(Data("<html>not found</html>".utf8)))
        XCTAssertEqual(report(#"{"updated":"2027-01-12T12:00:00+04:00","lifts":{}}"#).updated, t0)
        let r = report(sample)
        XCTAssertEqual(r.updated, t0)
        XCTAssertEqual(r.lifts["Sadzele"]?.reason, "wind")
        XCTAssertNil(r.lifts["Kudebi"]?.reason)
        XCTAssertEqual(r.pistes["Tatra 2"], false)
    }

    func testOlderThanHalfAnHourIsNoInformation() {
        let names = ["Goodaura", "Sadzele", "Kudebi", "Zuma"]
        let fresh = LiftStatus(names: names, report: report(sample), now: t0 + 29 * 60_000)
        XCTAssertTrue(fresh.fresh)
        XCTAssertEqual(fresh.isOpen("Goodaura"), true)
        XCTAssertEqual(fresh.isOpen("Sadzele"), false)
        XCTAssertNil(fresh.isOpen("Zuma"))
        XCTAssertEqual(fresh.open, 1)
        XCTAssertEqual(fresh.reason("Sadzele"), "wind")
        let stale = LiftStatus(names: names, report: report(sample), now: t0 + 31 * 60_000)
        XCTAssertFalse(stale.fresh)
        XCTAssertNil(stale.isOpen("Goodaura"))
        XCTAssertNil(stale.reason("Sadzele"))
        XCTAssertEqual(stale.open, 0)
        XCTAssertFalse(LiftStatus(names: names, report: nil, now: t0).fresh)
        XCTAssertEqual(LiftStatus(names: names, report: report(sample), now: t0 + 6 * 60_000 + 20_000).minutesAgo, 6)
    }

    func testARunIsOpenForMeOnlyWithALiftUpToIt() {
        let s = LiftStatus(names: [], report: report(sample), now: t0)
        XCTAssertEqual(s.runOpen(Piste(key: "Tatra 2", fromLifts: ["Goodaura"])), false)
        XCTAssertEqual(s.runOpen(Piste(key: "Soliko 1", fromLifts: ["Goodaura", "Sadzele"])), true)
        XCTAssertEqual(s.runOpen(Piste(key: "Kudebi 1", fromLifts: ["Kudebi"])), false)
        XCTAssertNil(s.runOpen(Piste(key: "Zuma 1", fromLifts: ["Zuma"])))
        XCTAssertNil(LiftStatus(names: [], report: report(sample), now: t0 + 31 * 60_000).runOpen(Piste(key: "Tatra 2")))
    }

    func testWhatChangedSinceYouChecked() {
        let names = ["Goodaura", "Sadzele", "Kudebi", "Zuma"]
        let s = LiftStatus(names: names, report: report(sample), now: t0)
        XCTAssertTrue(s.changes(nil).isEmpty)
        let before: [String: Bool?] = ["Goodaura": false, "Sadzele": false, "Kudebi": true, "Zuma": true]
        let c = s.changes(before)
        XCTAssertEqual(c.map(\.0), ["Goodaura", "Kudebi"]); XCTAssertEqual(c.map(\.1), [true, false])
        let snap = s.snapshot()
        XCTAssertEqual(snap["Goodaura"], .some(true)); XCTAssertEqual(snap["Kudebi"], .some(false))
        XCTAssertNil(snap["Zuma"] ?? nil); XCTAssertFalse(snap.keys.contains("Zuma"))
    }

    func testTheBoardHasTheSitesLifts() throws {
        let rl = try RunsAndLifts.decode(Data(contentsOf: Repo.root.appendingPathComponent("site/data/runs-and-lifts.json")))
        let names = LiftStatus.names(rl.lifts)
        XCTAssertEqual(names.count, LiftRules.board(rl.lifts).count)
        XCTAssertTrue(names.count > rl.mainLifts.count - 1 && names.contains("Kobi") && names.contains("Truso"))
        XCTAssertTrue(["Goodaura", "New Goodaura", "Sadzele", "Kudebi", "Snow Park"].allSatisfy(names.contains))
        XCTAssertGreaterThanOrEqual(rl.pistes.filter { !$0.fromLifts.isEmpty }.count, 20)
    }

    /// One board for the sheet, pill and tiles: a fresh report that omits a lift drops it from the board and the counts.
    func testTheBoardFollowsTheFreshReport() {
        let board = ["Kobi", "Truso", "Goodaura", "Khada"]
        let r = #"{"updated":"2027-01-12T08:00:00Z","lifts":{"Kobi":{"open":true},"Truso":{"open":true},"Goodaura":{"open":true}},"pistes":{}}"#
        let fresh = LiftStatus(names: board, report: report(r), now: t0)
        XCTAssertEqual(fresh.names, ["Kobi", "Truso", "Goodaura"])
        XCTAssertEqual(fresh.open, 3)
        let stale = LiftStatus(names: board, report: report(r), now: t0 + 31 * 60_000)
        XCTAssertEqual(stale.names, board)
        XCTAssertEqual(LiftStatus(names: board, report: nil, now: t0).names, board)
    }

    /// The shared fixture tools/fixtures/lift-board.json (owned by the Android builder), read as is.
    func testTheLiftBoardFixture() throws {
        let root = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: Repo.root.appendingPathComponent("tools/fixtures/lift-board.json"))) as? [String: Any])
        let lifts = (root["lifts"] as? [[String: Any]]) ?? []
        let data = try JSONSerialization.data(withJSONObject: lifts.map { l -> [String: Any] in
            var o: [String: Any] = ["name": l["name"] as? String ?? ""]
            if let st = l["status"] { o["status"] = st }
            o["g"] = [[(l["kobi"] as? Bool) == true ? 42.52 : 42.50, 44.5], [(l["kobi"] as? Bool) == true ? 42.52 : 42.50, 44.51]]
            return o
        })
        let board = LiftStatus.names(try JSONDecoder().decode([Lift].self, from: data))
        let cases = (root["cases"] as? [[String: Any]]) ?? []
        XCTAssertFalse(cases.isEmpty)
        for c in cases {
            let name = c["name"] as? String ?? "?"
            let ex = try XCTUnwrap(c["expect"] as? [String: Any], name)
            var report: Report?
            var ageMin = 0
            if let r = c["report"] as? [String: Any] {
                ageMin = r["ageMin"] as? Int ?? 0
                var ls: [String: Any] = [:]
                for n in (r["open"] as? [String]) ?? [] { ls[n] = ["open": true] }
                for n in (r["closed"] as? [String]) ?? [] { ls[n] = ["open": false] }
                report = Report.parse(try JSONSerialization.data(withJSONObject: ["updated": "2027-01-12T08:00:00Z", "lifts": ls]))
            }
            let st = LiftStatus(names: board, report: report, now: t0 + Int64(ageMin) * 60_000)
            XCTAssertEqual(st.fresh, ex["fresh"] as? Bool, name)
            XCTAssertEqual(st.names, ex["board"] as? [String], name)
            if st.fresh {
                XCTAssertEqual(st.open, ex["open"] as? Int, name)
                XCTAssertEqual(st.names.count, ex["total"] as? Int, name)
            }
        }
    }
}
