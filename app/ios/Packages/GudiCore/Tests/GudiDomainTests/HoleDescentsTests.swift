import XCTest
import GudiData
@testable import GudiDomain

/// A descent that only a hole in the recording shows (tools/dayrec/README.md, step 11): every case of tools/fixtures/dayrec-gap.json,
/// compared by the rules of tools/dayrec/compare.py, plus `gap`, `gap_parts` and which heights are null; and every older day of
/// dayrec-cases.json with the step on and off. Android's `HoleDescentsTest`. All the cases are synthetic.
final class HoleDescentsTests: XCTestCase {
    private static func url(_ p: String) -> URL { Repo.root.appendingPathComponent(p) }
    private struct Case { let name: String, off: Bool, day: DayJournal.Day, expected: [String: Any] }

    private func object(_ p: String) throws -> [String: Any] {
        try JSONSerialization.jsonObject(with: Data(contentsOf: Self.url(p))) as! [String: Any]
    }

    private func params() throws -> DayRec.Params { try DayRec.Params(Data(contentsOf: Self.url("tools/fixtures/dayrec-params.json"))) }

    private func analyzer(patch: [String: Any]? = nil) throws -> DayRec.Analyzer {
        let p = try params()
        let runs = try Data(contentsOf: Self.url("site/data/runs-and-lifts.json"))
        let terrain = try Terrain.parse(Data(contentsOf: Self.url("site/data/terrain.json")))
        let net = try patch.map { try DayRec.Net(runsAndLifts: runs, terrain: terrain, params: p, patch: $0) }
            ?? DayRec.Net(runsAndLifts: runs, terrain: terrain, params: p)
        return DayRec.Analyzer(net: net, params: p)
    }

    private func cases() throws -> [Case] {
        let fx = try object("tools/fixtures/dayrec-gap.json")
        XCTAssertEqual((fx["schema"] as! NSNumber).intValue, 1)
        XCTAssertEqual((fx["analysis"] as! NSNumber).intValue, try params().analysis)
        let out = try (fx["cases"] as! [[String: Any]]).map { c -> Case in
            let name = c["name"] as! String
            let log = (c["log"] as! [String]).joined(separator: "\n") + "\n"
            return Case(name: name, off: c["off"] as! Bool, day: try XCTUnwrap(DayJournal.read(Data(log.utf8)), name),
                        expected: c["expected"] as! [String: Any])
        }
        XCTAssertEqual(out.count, 32)
        return out
    }

    private func json(_ a: DayRec.Analysis) throws -> [String: Any] {
        try JSONSerialization.jsonObject(with: DayRec.encoder.encode(a)) as! [String: Any]
    }

    /// What compare.py does not look at: the marks, the parts (exactly), and whether a descent has heights.
    private func marks(_ o: [String: Any]) -> [String] {
        Compare.list(o["segments"]).map { s in
            let parts = Compare.list(s["gap_parts"]).map { "\(Compare.d($0["t0"])!) \(Compare.d($0["t1"])!) \(Compare.d($0["drop_m"])!)" }
            let gap = (s["gap"] as? Bool) == true
            return "gap \(gap) parts \(parts) top \(Compare.d(s["top_m"]) != nil) bottom \(Compare.d(s["bottom_m"]) != nil)"
        }
    }

    func testEveryCaseMatchesTheReference() throws {
        let a = try analyzer()
        var failures: [String] = []
        for c in try cases() {
            let got = try json(a.final(c.day, holes: true))
            var errs = Compare.final(c.expected, got)
            let e = marks(c.expected), g = marks(got)
            if e != g { errs.append("marks: expected \(e), got \(g)") }
            if !errs.isEmpty { failures.append("\(c.name): " + errs.prefix(4).joined(separator: "; ")) }
        }
        XCTAssertTrue(failures.isEmpty, "\(failures.count) cases differ:\n" + failures.joined(separator: "\n"))
    }

    /// What the recording's own screens ask for: no hole descents, and the same day where there is none.
    func testTheyAreOnlyInTheSavedResult() throws {
        let a = try analyzer()
        for c in try cases() {
            let off = a.final(c.day)
            XCTAssertTrue(off.segments.allSatisfy { $0.gap == nil && $0.gapParts == nil }, c.name)
            XCTAssertEqual(off != a.final(c.day, holes: true), c.off, c.name)
        }
    }

    /// Every older day gives exactly the same result with the step on and off.
    func testTheOlderDaysAreAsBefore() throws {
        let list = try object("tools/fixtures/dayrec-cases.json")["cases"] as! [[String: Any]]
        let base = try analyzer()
        XCTAssertGreaterThanOrEqual(list.count, 25)
        for c in list {
            let name = c["name"] as! String
            let day = try XCTUnwrap(DayJournal.read(Data(contentsOf: Self.url(c["log"] as! String))), name)
            let a = try (c["network_patch"] as? [String: Any]).map { try analyzer(patch: $0) } ?? base
            let off = a.final(day), on = a.final(day, holes: true)
            XCTAssertEqual(on, off, name)
            XCTAssertTrue(on.segments.allSatisfy { $0.gap == nil && $0.gapParts == nil }, name)
        }
    }

    func testAHoleDescentNamesNoRunAndGoesToTheServerWithoutOne() throws {
        let a = try analyzer()
        var n = 0
        for c in try cases() {
            let r = a.final(c.day, holes: true)
            let holes = r.segments.filter { $0.gap == true }
            for h in holes {
                n += 1
                XCTAssertEqual(h.legs, [], c.name); XCTAssertEqual(h.distM, 0, c.name); XCTAssertEqual(h.movingS, 0, c.name)
                XCTAssertTrue(h.maxKmh == nil && h.avgKmh == nil && h.maxAt == nil, c.name)
                XCTAssertTrue(h.dropM! >= 50 && h.t1 - h.t0 < 1_800_000, c.name)
            }
            // the file as the app saves it, read back by the uploader's rule
            let summary = try XCTUnwrap(DayUploadSummary.make(c.day, analysis: JSONEncoder().encode(r)), c.name)
            let unnamed = summary.objects("seq").filter { $0.string("k") == "run" && ($0["n"]?.array ?? []).isEmpty }
            XCTAssertEqual(unnamed.count, holes.count, c.name)
            XCTAssertEqual(try JSONDecoder().decode(DayRec.Analysis.self, from: JSONEncoder().encode(r)), r, c.name)
        }
        XCTAssertEqual(n, 13)
    }

    /// What the day's timeline draws: the hole descents are marked, with their minutes; a joined run is an ordinary row with a chip.
    func testTheDayScreenKnowsAHoleDescent() throws {
        let a = try analyzer()
        for c in try cases() {
            let r = a.final(c.day, holes: true)
            let ds = r.segments.filter { $0.type == "descent" }
            let rows = DayRec.DayModel.build(r, zone: TimeZone(identifier: "Asia/Tbilisi")!).chapters.flatMap(\.items)
                .compactMap { i -> DayRec.DayModel.Descent? in if case .descent(let d) = i { return d }; return nil }
            XCTAssertEqual(rows.map(\.gap), ds.map { $0.gap == true }, c.name)
            // the chip of a run that lost its start or its end; the 72 seconds inside a run have the older chip (minuteGap)
            if c.name.contains(" of a run without") {
                XCTAssertEqual(rows.count, 1, c.name); XCTAssertTrue((1...3).contains(rows[0].holeMinutes), c.name)
            } else { XCTAssertTrue(rows.allSatisfy { $0.holeMinutes == 0 }, c.name) }
            for d in rows where d.gap {
                XCTAssertTrue(d.runs.isEmpty && !d.offRuns, c.name)
                XCTAssertEqual(d.gapMinutes, Int((Double(d.t1 - d.t0) / 60_000).rounded()), c.name)
            }
            XCTAssertEqual(DayRec.DayModel.onlyHoles(r.segments), !ds.isEmpty && ds.allSatisfy { $0.gap == true }, c.name)
        }
    }

    /// Lost at its start or its end: one descent, with the run of the recorded part, that has the whole drop.
    func testAHoleNextToARecordedRunIsPartOfIt() throws {
        let a = try analyzer()
        var n = 0
        for c in try cases() {
            let r = a.final(c.day, holes: true)
            let joined = r.segments.filter { $0.gapParts != nil }
            guard let s = joined.first else { continue }
            n += 1
            XCTAssertEqual(joined.count, 1, c.name); XCTAssertEqual(r.stats?.descents, 1, c.name); XCTAssertNil(s.gap, c.name)
            XCTAssertEqual(s.legs?.first?.runs.first, "Goodaura 1", c.name)
            XCTAssertEqual(s.dropM!, 545, accuracy: 8, c.name)
        }
        XCTAssertEqual(n, 2)
    }

    /// The end card (board DD66): the recorded descent when there is one, else the one in the hole with its minutes.
    func testTheEndCardPrefersARecordedDescent() throws {
        func seg(_ t0: Int64, _ t1: Int64, gap: Bool?) -> DayRec.Segment {
            var s = DayRec.Segment(type: "descent", t0: t0, t1: t1); s.gap = gap; return s
        }
        let run = seg(0, 180_000, gap: nil), hole = seg(400_000, 760_000, gap: true), stop = DayRec.Segment(type: "stop", t0: 760_000, t1: 800_000)
        typealias M = DayRec.DayModel
        XCTAssertEqual(M.oneDescent([run, hole, stop]), run)
        XCTAssertEqual(M.oneDescent([hole, stop]), hole)
        XCTAssertNil(M.oneDescent([stop]))
        XCTAssertNil(M.gapMinutes(run)); XCTAssertEqual(M.gapMinutes(hole), 6)
        XCTAssertEqual(M.gapMinutes(seg(0, 11_000, gap: true)), 1)
        XCTAssertFalse(M.onlyHoles([run, hole])); XCTAssertTrue(M.onlyHoles([hole, stop])); XCTAssertFalse(M.onlyHoles([stop]))
        // as before for a recording with no hole: the last descent
        let second = seg(900_000, 990_000, gap: nil)
        XCTAssertEqual(M.oneDescent([run, second]), second)
    }

    /// A hole descent never makes a longest-descent or a speed moment, and leaves no length or speed in the history, through the files of
    /// the moments book as the app keeps them.
    func testNoLongestOrSpeedMomentFromAHole() throws {
        let a = try analyzer()
        let config = try XCTUnwrap(a.params.moments)
        var n = 0
        for c in try cases() {
            let r = a.final(c.day, holes: true)
            let holes = r.segments.filter { $0.gap == true }
            guard !holes.isEmpty else { continue }
            n += 1
            let dir = FileManager.default.temporaryDirectory.appendingPathComponent("holes-\(UUID().uuidString)")
            defer { try? FileManager.default.removeItem(at: dir) }
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let start = try XCTUnwrap(r.start)
            let w = try DayStore(dir: dir).begin(.init(tz: "Asia/Tbilisi", resort: "gudauri", device: "test", start: start))
            try w.close(try XCTUnwrap(r.end), reason: "user")
            let e = try XCTUnwrap(DayStore(dir: dir).days().first)
            let m = try XCTUnwrap(MomentsBook(dir: dir, runs: a.net.runs, config: config, result: { _ in r }).story(e, sample: false, skiDays: nil), c.name)
            for i in m.items {
                XCTAssertFalse(["longest_descent", "fastest"].contains(i.key), "\(c.name): \(i.key)")
                if i.key == "record" { XCTAssertFalse([.str("longest_m"), .str("max_kmh")].contains(i.p["what"] ?? .null), c.name) }
            }
            let h = try XCTUnwrap(MomentsBook.history(dir), c.name)
            XCTAssertNil(h.best["longest_m"], c.name); XCTAssertNil(h.best["max_kmh"], c.name); XCTAssertNil(h.best["ski_dist_m"], c.name)
        }
        XCTAssertEqual(n, 12)
    }
}
