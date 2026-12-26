import XCTest
import GudiData
@testable import GudiDomain

/// My days by date, part A1: tools/fixtures/days-by-date.json (Android's `DaysByDateTest` reads the same file), and the files
/// behind it. All synthetic.
final class DaysByDateTests: XCTestCase {
    private var dir: URL!
    override func setUpWithError() throws {
        dir = FileManager.default.temporaryDirectory.appendingPathComponent("dates-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    }
    override func tearDown() { try? FileManager.default.removeItem(at: dir) }

    private func i64(_ v: Any?) -> Int64? { (v as? NSNumber)?.int64Value }
    private func rec(_ o: [String: Any]) -> DaysByDate.Rec {
        .init(id: o["id"] as! String, start: i64(o["start"])!, first: i64(o["first"]), end: i64(o["end"]), tz: o["tz"] as? String,
              state: DaysByDate.State(rawValue: o["state"] as! String)!, inside: o["inside"] as! Bool, descents: RulesFixture.int(o["descents"]),
              dropM: RulesFixture.num(o["drop_m"]), distM: RulesFixture.num(o["dist_m"]), maxKmh: (o["max_kmh"] as? NSNumber)?.doubleValue,
              cutAt: i64(o["cut_at"]), record: o["record"] as! Bool, stopAt: i64(o["stop_at"]))
    }

    /// The phone's own time zone never moves a recording: the same results wherever it is.
    private func inEveryZone(_ run: () throws -> Void) rethrows {
        let was = NSTimeZone.default
        defer { NSTimeZone.default = was }
        for z in ["Asia/Tbilisi", "Asia/Jerusalem", "Pacific/Kiritimati", "America/Los_Angeles"] { NSTimeZone.default = TimeZone(identifier: z)!; try run() }
    }

    func testTheDateIsTheServers() throws {
        let days = RulesFixture.objs(try RulesFixture.load("days-by-date.json")["day_of"])
        XCTAssertNil(DayRecMomentsTests.diff(try RulesFixture.load("dayrec-summary.json")["days"]!, days, ""))
        inEveryZone { for d in days { XCTAssertEqual(DayUploadSummary.day(start: i64(d["start"])!, tz: d["tz"] as? String), d["day"] as! String) } }
    }

    func testEveryCase() throws {
        let cases = RulesFixture.objs(try RulesFixture.load("days-by-date.json")["cases"])
        XCTAssertGreaterThanOrEqual(cases.count, 26)
        inEveryZone {
            for c in cases {
                let recs = RulesFixture.objs(c["recordings"]).map(rec)
                check(DaysByDate.dates(recs), trip: DaysByDate.trip(recs), c)
            }
        }
    }

    /// Part A2: what stays in the list, and what is behind "Other recordings".
    func testEveryHideCase() throws {
        let cases = RulesFixture.objs(try RulesFixture.load("days-by-date.json")["hide"])
        XCTAssertGreaterThanOrEqual(cases.count, 20)
        inEveryZone {
            for c in cases {
                let n = c["name"] as! String, recs = RulesFixture.objs(c["recordings"]).map(rec)
                check(DaysByDate.dates(recs.filter { !DaysByDate.hidden($0) }), trip: DaysByDate.trip(recs), c)
                let got = DaysByDate.others(recs), want = RulesFixture.objs(c["other"])
                XCTAssertEqual(got.count, RulesFixture.int(c["count"]), n)
                XCTAssertEqual(got.map(\.id), want.map { $0["id"] as! String }, n)
                for (g, w) in zip(got, want) {
                    XCTAssertEqual([g.date, g.place.rawValue, g.from, g.to, g.toDate],
                                   [w["date"] as? String, w["where"] as? String, w["from"] as? String, w["to"] as? String, w["to_date"] as? String], n)
                    XCTAssertEqual([g.descents, g.minutes], [RulesFixture.int(w["descents"]), (w["minutes"] as? NSNumber)?.intValue], n)
                }
                // nothing is lost, and nothing that is not analysed is hidden
                XCTAssertEqual(got.count + DaysByDate.dates(recs.filter { !DaysByDate.hidden($0) }).reduce(0) { $0 + $1.recs.count }, recs.count, n)
                for r in recs where r.state != .ok { XCTAssertFalse(DaysByDate.hidden(r), n) }
            }
        }
    }

    /// A saved day with what the fixture says of a recording, as its analysis and its moments would.
    private func saved(_ o: [String: Any]) -> Records.SavedDay {
        let r = rec(o), longest = (o["longest_m"] as? NSNumber)?.doubleValue ?? 0
        var stats = ["descents": Double(r.descents), "drop_m": r.dropM, "ski_dist_m": r.distM]
        stats["max_kmh"] = r.maxKmh
        return .init(id: r.id, start: r.start, isDay: o["mode"] as! String == "day", stats: stats,
                     descents: (0..<r.descents).map { .init(t0: Int64($0), t1: Int64($0), distM: $0 == 0 ? longest : 0, runs: []) },
                     items: (o["steep_deg"] as? NSNumber).map { [.init(key: "steepest", deg: $0.intValue, run: "x")] } ?? [])
    }
    private func recordRows(_ c: [String: Any]) -> [Records.Row] {
        let os = RulesFixture.objs(c["recordings"])
        return Records.byDate(best: (c["best"] as! [String: Any]).compactMapValues { ($0 as? NSNumber)?.doubleValue }, recs: os.map(rec),
                              days: os.filter { $0["state"] as! String == "ok" }.map(saved))
    }

    /// D9 and rule 10: the numbers "in a day" are of the biggest date, and only from Gudauri.
    func testEveryRecordsCase() throws {
        let cases = RulesFixture.objs(try RulesFixture.load("days-by-date.json")["records"])
        XCTAssertGreaterThanOrEqual(cases.count, 15)
        inEveryZone {
            for c in cases {
                let rows = recordRows(c), expect = c["expect"] as! [String: Any]
                XCTAssertEqual(rows.map(\.what), Records.order)
                for a in rows {
                    guard let w = expect[a.what] as? [String: Any] else { continue }
                    let at = "\(c["name"]!) \(a.what)", value = (w["value"] as? NSNumber)?.doubleValue
                    XCTAssertEqual(a.value == nil, value == nil, at)
                    XCTAssertEqual(a.value ?? 0, value ?? 0, accuracy: 0.051, at)
                    XCTAssertEqual(a.date?.date, w["date"] as? String, at)
                    XCTAssertEqual(a.date != nil && a.fresh, w["fresh"] as! Bool, at)
                    if let d = a.date { XCTAssertEqual(a.day?.id, d.recs.first { $0.state == .ok && $0.descents > 0 }?.id, at) }
                }
            }
        }
    }

    /// Rule 10: the records of one descent, only from Gudauri.
    func testTheRecordsOfADescentAreFromGudauri() throws {
        let cases = RulesFixture.objs(try RulesFixture.load("days-by-date.json")["of_descent"])
        XCTAssertGreaterThanOrEqual(cases.count, 11)
        inEveryZone {
            for c in cases {
                let rows = recordRows(c)
                for (what, w) in c["expect"] as! [String: [String: Any]] {
                    let r = rows.first { $0.what == what }
                    XCTAssertEqual(r?.value, (w["value"] as? NSNumber)?.doubleValue, "\(c["name"]!) \(what)")
                    XCTAssertEqual(r?.day?.id, w["id"] as? String, "\(c["name"]!) \(what)")
                }
            }
        }
    }

    /// A descent in a hole has no measured length, so it neither holds nor drops the longest descent.
    func testAHoleIsNotTheLongestDescent() {
        let hole = Records.SavedDay(id: "a", start: 1, descents: [.init(t0: 0, t1: 1, distM: 5000, runs: [], gap: true), .init(t0: 2, t1: 3, distM: 900, runs: [])])
        XCTAssertEqual(Records.here(["longest_m": 5000], ours: [], outside: [hole])["longest_m"], 5000)
        XCTAssertEqual(Records.here([:], ours: [hole], outside: [])["longest_m"], 900)
    }

    /// DD25, DD29: with seconds only under an hour.
    func testTheLengthOnTheEndScreen() {
        XCTAssertEqual([12, 724, 3_599, 3_600, 12_498, 43_559].map { DaysByDate.length(ms: $0 * 1000) }, ["0:12", "12:04", "59:59", "1:00", "3:28", "12:05"])
        XCTAssertEqual(DaysByDate.length(ms: -5), "0:00")
    }

    private func check(_ got: [DaysByDate.DateCard], trip t: DaysByDate.Trip, _ c: [String: Any]) {
        let n = c["name"] as! String, want = RulesFixture.objs(c["dates"])
        XCTAssertEqual(got.map(\.date), want.map { $0["date"] as! String }, n)
        for (g, w) in zip(got, want) {
            let at = "\(n) \(g.date)"
            XCTAssertEqual(g.recs.map(\.id), w["ids"] as! [String], at)
            XCTAssertEqual(g.show.rawValue, w["show"] as! String, at)
            XCTAssertEqual(g.descents, RulesFixture.int(w["descents"]), at)
            XCTAssertEqual(g.dropM, RulesFixture.num(w["drop_m"]), accuracy: 0.051, at)
            XCTAssertEqual(g.distM, RulesFixture.num(w["dist_m"]), accuracy: 0.051, at)
            XCTAssertEqual(g.maxKmh, (w["max_kmh"] as? NSNumber)?.doubleValue, at)
            XCTAssertEqual([g.from, g.to, g.toDate], [w["from"] as? String, w["to"] as? String, w["to_date"] as? String], at)
            XCTAssertEqual(g.record, w["record"] as! Bool, at)
            XCTAssertEqual(g.cutAt, i64(w["cut_at"]), at)
            var opened: String?
            DaysByDate.open(g) { opened = $0.id }
            XCTAssertEqual(opened, (g.recs.first { $0.state != .ok || DaysByDate.counts($0) } ?? g.recs[0]).id, "\(at) opens by the first that is in its day")
        }
        let w = c["trip"] as! [String: Any]
        XCTAssertEqual(t.days, RulesFixture.int(w["days"]), n); XCTAssertEqual(t.dates, w["dates"] as! [String], n)
        XCTAssertEqual(t.descents, RulesFixture.int(w["descents"]), n)
        XCTAssertEqual(t.dropM, RulesFixture.num(w["drop_m"]), accuracy: 0.051, n); XCTAssertEqual(t.distM, RulesFixture.num(w["dist_m"]), accuracy: 0.051, n)
        let bars = (w["bars"] as! [Any]).map { RulesFixture.num($0) }
        XCTAssertEqual(t.bars.count, bars.count, n)
        for (a, b) in zip(t.bars, bars) { XCTAssertEqual(a, b, accuracy: 0.051, n) }
    }

    // MARK: the files of a phone

    /// The reference's logs moved to a date, with the reference's results beside them; `cut`: without the closing line.
    private func put(_ name: String, _ day: Int, _ h: Int, cut: Bool = false, analysed: Bool = true) throws -> Int64 {
        let start = Int64(Day(2027, 1, day)!.epochDay) * 86_400_000 + Int64(h - 4) * 3_600_000
        var d = try XCTUnwrap(DayJournal.read(Data(contentsOf: Repo.root.appendingPathComponent("tools/fixtures/dayrec-logs/\(name).jsonl"))))
        let by = start - d.header.start
        d.header.start = start
        var out = DayJournal.encode(.header(d.header))
        for var p in d.points { p.t += by; out.append(DayJournal.encode(.point(p))) }
        if !cut { out.append(DayJournal.encode(.event(.init(.stop, t: (d.points.last?.t ?? 0) + by, reason: "user")))) }
        try out.write(to: dir.appendingPathComponent("\(start).jsonl"))
        if analysed {
            var r = try final(name)
            r.start = r.start.map { $0 + by }; r.end = r.end.map { $0 + by }
            try JSONEncoder().encode(r).write(to: dir.appendingPathComponent("\(start).json"))
        }
        return start
    }
    private func final(_ name: String) throws -> DayRec.Analysis {
        let c = try XCTUnwrap(RulesFixture.objs(try RulesFixture.load("dayrec-cases.json")["cases"]).first { $0["name"] as! String == name })
        return try DayRecMomentsTests.analysis((c["expected"] as! [String: Any])["final"]!)
    }
    private func result(_ start: Int64) -> DayRec.Analysis? {
        (try? Data(contentsOf: dir.appendingPathComponent("\(start).json"))).flatMap { try? JSONDecoder().decode(DayRec.Analysis.self, from: $0) }
    }
    private func read(running: Int64? = nil) throws -> [DaysByDate.Rec] {
        try DayStore(dir: dir).days().map { DaysByDate.rec($0, DayJournal.read(try Data(contentsOf: $0.url)), result($0.start), running: $0.start == running) }
    }

    func testRecordingsOnTheirDates() throws {
        _ = try put("run_single", 12, 9)
        let b = try put("shared_tatra", 12, 13, cut: true)
        _ = try put("lift_basic", 13, 9)
        _ = try put("run_single", 14, 9, analysed: false)
        let now = try put("run_single", 14, 12, cut: true)
        let recs = try read(running: now), cards = DaysByDate.dates(recs)
        XCTAssertEqual(cards.map(\.date), ["2027-01-14", "2027-01-13", "2027-01-12"])
        XCTAssertEqual(cards.map(\.show), [.hours, .none, .numbers])
        XCTAssertEqual(cards[2].descents, 2)
        XCTAssertEqual(cards[2].cutAt, recs.first { $0.start == b }?.end)
        XCTAssertNil(cards[0].cutAt, "a recording being made is not cut")
        // the list's count, and the menu's, which reads less: the same
        let list = DaysByDate.trip(recs), menu = DaysByDate.count(dir, running: now)
        XCTAssertEqual(list.days, 1); XCTAssertEqual(menu.days, 1); XCTAssertEqual(menu.distM, list.distM)
    }

    /// The old list, drawn only with the flag off, stays as it was: a row per recording (the lines of the screen then, kept here).
    func testTheOldListIsAsBefore() throws {
        let names = ["full_day", "shared_tatra", "lift_basic", "run_from_middle", "crash_resume"]
        var starts: [Int64] = []
        for (i, n) in names.enumerated() { starts.append(try put(n, 11 + i / 2, 9 + i)) }
        var want: [String] = [], got: [String] = []
        for (n, s) in zip(names, starts) {
            let r = try XCTUnwrap(result(s))
            if let st = r.stats, DayListRules.listed(descents: st.descents, dropM: st.dropM) {
                let a = r.start ?? s
                let hours = r.end.map { $0 > a } == true ? DaysByDate.hm(a, nil) + "-" + DaysByDate.hm(r.end!, nil) : DaysByDate.hm(a, nil)
                want.append("\(n) \(s) \(hours) \(st.descents) \(st.dropM) \(st.skiDistM) \(st.maxKmh ?? -1)")
            }
            if let x = DayListRules.row(s, r) {
                got.append("\(n) \(x.start) \(DaysByDate.hm(x.from, nil) + (x.to.map { "-" + DaysByDate.hm($0, nil) } ?? "")) \(x.descents) \(x.dropM) \(x.distM) \(x.maxKmh ?? -1)")
            }
        }
        XCTAssertEqual(got, want)
        XCTAssertEqual(got.map { $0.split(separator: " ")[0] }, ["full_day", "shared_tatra", "run_from_middle", "crash_resume"])
        XCTAssertNil(DayListRules.row(starts[0], nil))
        let days = try zip(names, starts).compactMap { try DayListRules.row($1, XCTUnwrap(result($1))) }
        let t = MyDaysRules.sum(days.map { ($0.descents, $0.dropM, $0.distM) })
        XCTAssertEqual([t.days, t.descents], [4, 16]); XCTAssertEqual(t.dropM, 5544.8 + 537.2 + 301.3 + 1088.9, accuracy: 0.01)
    }

    func testOneRecordingSaysWhatItsRowSaidBefore() throws {
        for (i, n) in ["full_day", "signal_loss", "run_from_middle"].enumerated() {
            let s = try put(n, 11 + i, 9)
            let was = try XCTUnwrap(DayListRules.row(s, result(s)))
            let c = try XCTUnwrap(DaysByDate.dates(try read()).first)
            XCTAssertEqual([Double(c.descents), c.dropM, c.distM, c.maxKmh ?? -1], [Double(was.descents), was.dropM, was.distM, was.maxKmh ?? -1], n)
            XCTAssertEqual([c.from, c.to], [DaysByDate.hm(was.from, nil), was.to.map { DaysByDate.hm($0, nil) }], n)
        }
    }

    func testARecordingWithNoReadings() throws {
        let store = try DayStore(dir: dir)
        let w = try store.begin(.init(tz: "Asia/Tbilisi", resort: "gudauri", device: "test", start: 1_799_645_400_000))
        try w.close(1_799_645_460_000, reason: "user")
        // closed and read whole: nothing to analyse, so it is behind "Other recordings", from its start to its closing line
        XCTAssertEqual(DaysByDate.others(try read()), [.init(id: "1799645400000", start: 1_799_645_400_000, date: "2027-01-11", place: .none, descents: 0,
                                                             from: "09:30", to: "09:31", toDate: nil, minutes: 1)])
        // never closed, or with a line that could not be read: it is not known what was in it, so it stays in the list
        let file = dir.appendingPathComponent("1799645400000.jsonl"), whole = try Data(contentsOf: file)
        let lines = String(decoding: whole, as: UTF8.self).split(separator: "\n").map(String.init)
        let open = lines.dropLast().joined(separator: "\n") + "\n"
        let torn = ([lines[0], "{\"t\":1799"] + lines.dropFirst()).joined(separator: "\n") + "\n"
        for broken in [open, torn, ""] {
            try Data(broken.utf8).write(to: file)
            let day = DayJournal.read(Data(broken.utf8))
            let r = DaysByDate.rec(try XCTUnwrap(DayStore(dir: dir).days().first), day, nil, running: false)
            XCTAssertEqual(r.state, .failed); XCTAssertFalse(DaysByDate.hidden(r))
            let c = try XCTUnwrap(DaysByDate.dates([r]).first)
            XCTAssertEqual(c.show, .hours); XCTAssertNil(c.to); XCTAssertNil(c.cutAt)
        }
    }

    /// Half a minute standing still in Gudauri (the case of the app's `DayKeptTests`): analysed, with no descents, so it is behind the entry
    /// and gets the end screen that says so.
    func testAStillRecordingIsBehindTheEntry() throws {
        func d(_ p: String) throws -> Data { try Data(contentsOf: Repo.root.appendingPathComponent(p)) }
        let params = try DayRec.Params(d("tools/fixtures/dayrec-params.json"))
        let net = try DayRec.Net(runsAndLifts: d("site/data/runs-and-lifts.json"), terrain: Terrain.parse(d("site/data/terrain.json")), params: params)
        let start: Int64 = 1_799_645_400_000, w = try DayStore(dir: dir).begin(.init(tz: "Asia/Tbilisi", resort: "gudauri", device: "test", start: start))
        for i in 0..<30 { w.append(.point(.init(t: start + Int64(i) * 1000, lat: 42.4770, lon: 44.4760, alt: 2000, spd: 0, sacc: 1, hacc: 5, vacc: 5))) }
        try w.close(start + 60_000, reason: "user")
        let e = try XCTUnwrap(DayStore(dir: dir).days().first), day = try XCTUnwrap(DayJournal.read(Data(contentsOf: e.url)))
        let r = DaysByDate.rec(e, day, DayRec.Analyzer(net: net, params: params).final(day, holes: true), running: false)
        XCTAssertEqual(r.state, .ok); XCTAssertTrue(r.inside); XCTAssertEqual(r.descents, 0)
        XCTAssertTrue(DaysByDate.hidden(r))
    }

    /// From real files: a day whose result is missing stays in the list whatever its journal holds; a lift ride alone is behind the entry.
    func testWhatThePhoneHidesFromItsFiles() throws {
        _ = try put("run_single", 12, 9)
        let ride = try put("lift_basic", 12, 13), bare = try put("lift_basic", 13, 9, analysed: false)
        let now = try put("lift_basic", 14, 12, cut: true)
        let recs = try read(running: now)
        XCTAssertEqual(DaysByDate.others(recs).map(\.start), [ride])
        XCTAssertEqual(DaysByDate.others(recs).map(\.place), [.in])
        XCTAssertEqual(DaysByDate.dates(recs.filter { !DaysByDate.hidden($0) }).flatMap(\.recs).map(\.start), [now, bare, recs[0].start])
    }

    /// Opening the list, "Other recordings" or an end screen reads what is saved: it never runs the moments' counters. And the app deletes a
    /// recording only where the user does it: the old list, the day of a date, and the two taps of the end screen.
    func testTheScreensOnlyRead() throws {
        let app = Repo.root.appendingPathComponent("app/ios/Gudi")
        for f in ["DayRec/DatesList.swift", "DayRec/OtherRecordings.swift", "DayRec/DayEndViews.swift", "Shell/ShellDayEnd.swift"] {
            let text = try String(contentsOf: app.appendingPathComponent(f), encoding: .utf8)
            for w in ["DayCounter", "MomentsBook(", ".story(", ".uncounted(", "DayEngine.shared.count("] { XCTAssertFalse(text.contains(w), "\(f) \(w)") }
        }
        var calls: [String] = []
        for case let u as URL in try XCTUnwrap(FileManager.default.enumerator(at: app, includingPropertiesForKeys: nil)) where u.pathExtension == "swift" {
            let n = try String(contentsOf: u, encoding: .utf8).components(separatedBy: "DayStore.deleteDay(").count - 1
            if n > 0 { calls.append("\(u.lastPathComponent) \(n)") }
        }
        XCTAssertEqual(calls.sorted(), ["DayOfDate.swift 1", "DayRecScreens.swift 1", "OtherRecordings.swift 1", "ShellView.swift 1"])
        // everything at once: the old list, and the two taps at the end of the list by date
        var all: [String] = []
        for case let u as URL in try XCTUnwrap(FileManager.default.enumerator(at: app, includingPropertiesForKeys: nil)) where u.pathExtension == "swift" {
            let text = try String(contentsOf: u, encoding: .utf8)
            for w in ["DayStore.deleteAll(", "store.deleteAll(", "DayStore.deleteEverything(", "RecordingDelete.everything(", "RecordingDelete.everythingAgain("] {
                let n = text.components(separatedBy: w).count - 1
                if n > 0 { all.append("\(u.lastPathComponent) \(w) \(n)") }
            }
        }
        XCTAssertEqual(all.sorted(), ["DatesList.swift DayStore.deleteEverything( 1", "DayRecScreens.swift DayStore.deleteAll( 1", "DayRecScreens.swift store.deleteAll( 1",
                                      "DeleteAll.swift RecordingDelete.everything( 1", "DeleteAll.swift RecordingDelete.everythingAgain( 1"])
    }

    func testDeleteEverythingIsOfferedOnlyWithAListAndNotWhileRecording() {
        XCTAssertEqual([0, 1, 3].map { MyDaysRules.deletesAll(cards: $0, recording: false) }, [false, true, true])
        XCTAssertEqual([0, 1, 3].map { MyDaysRules.deletesAll(cards: $0, recording: true) }, [false, false, false])
    }

    func testDeleteEverythingTakesTwoTaps() {
        var t = DeleteAllTaps()
        XCTAssertEqual(t.tap(at: 10, recording: false), .armed); XCTAssertTrue(t.armed)
        XCTAssertEqual(t.tap(at: 10.3, recording: false), .ignored); XCTAssertTrue(t.armed, "a double tap deletes nothing")
        XCTAssertEqual(t.tap(at: 10.69, recording: false), .ignored, "counted from the first tap")
        XCTAssertEqual(t.tap(at: 10.75, recording: false), .delete); XCTAssertFalse(t.armed)
        XCTAssertEqual(t.tap(at: 20, recording: false), .armed)
        t.rest()
        XCTAssertEqual(t.tap(at: 27, recording: false), .armed, "it rested: the first tap again")
        XCTAssertEqual(t.tap(at: 28, recording: true), .refused); XCTAssertFalse(t.armed, "a recording began")
        XCTAssertEqual(t.tap(at: 29, recording: true), .refused); XCTAssertFalse(t.armed)
    }

    func testDeletingOneRecordingLeavesTheOtherOfItsDate() throws {
        let a = try put("run_single", 12, 9), b = try put("shared_tatra", 12, 13)
        let store = try DayStore(dir: dir), kept = try Data(contentsOf: dir.appendingPathComponent("\(b).json"))
        store.delete(try XCTUnwrap(store.days().first { $0.start == a }))
        let c = DaysByDate.dates(try read())
        XCTAssertEqual(c.map { $0.recs.map(\.start) }, [[b]])
        XCTAssertEqual(try Data(contentsOf: dir.appendingPathComponent("\(b).json")), kept)
        XCTAssertEqual(DaysByDate.count(dir, running: nil).days, 1)
    }

    func testTheWindowsLinesAreThinnedAndKeepTheirShape() {
        let n = 2000
        var q = (0..<n).flatMap { [Float($0) * 0.1, Float($0 % 7) * 0.01] }
        q[1000 * 2] = .nan; q[1000 * 2 + 1] = .nan
        let (t, b) = DaysByDate.thin([(q, (0..<n).map { $0 / 400 })])[0]
        XCTAssertEqual(b.count, t.count / 2)
        XCTAssertTrue((150...260).contains(b.count), "\(b.count)")   // from 2000: about one a step
        XCTAssertEqual(t[0], q[0]); XCTAssertEqual(t[t.count - 2], q[n * 2 - 2])
        let gaps = b.indices.filter { t[$0 * 2].isNaN }
        XCTAssertEqual(gaps.count, 1)   // the gap stays a gap
        XCTAssertEqual(t[(gaps[0] - 1) * 2], q[999 * 2]); XCTAssertEqual(t[(gaps[0] + 1) * 2], q[1001 * 2])
        XCTAssertEqual(Set(b), [0, 1, 2, 3, 4])
        XCTAssertTrue(DaysByDate.thin([]).isEmpty)
    }
}

/// The list by date is on on both phones (Android 25.12.2026, the iPhone 26.12.2026), and the three texts it shares with Android are the
/// by-date ones. Android's `DaysByDateFlagTest` holds the same words.
final class DaysByDateFlagTests: XCTestCase {
    func testItIsOn() { XCTAssertTrue(DaysByDate.enabled) }

    func testTheSharedTextsAreByDate() throws {
        let all = try RulesFixture.loadAt("i18n/strings.json")["strings"] as! [String: Any]
        let byDate = [
            "app.day_records": ["השיאים", "Records", "Рекорды", "რეკორდები"],
            "app.days_delete_sure": ["למחוק את ההקלטה? לחצו שוב לאישור.", "Delete this recording? Tap again to confirm.",
                                     "Удалить запись? Нажмите ещё раз для подтверждения.", "წაიშალოს ჩანაწერი? დასადასტურებლად კვლავ დააჭირეთ."],
            "app.days_delete_all_sure": ["למחוק את כל ההקלטות, גם את האחרות, ואת ההיסטוריה? לחצו שוב לאישור.",
                                         "Delete all recordings, including Other recordings, and history? Tap again to confirm.",
                                         "Удалить все записи, включая другие, и историю? Нажмите ещё раз для подтверждения.",
                                         "წაიშალოს ყველა ჩანაწერი, სხვებიც, და ისტორია? დასადასტურებლად კვლავ დააჭირეთ."],
        ]
        for (k, want) in byDate {
            let e = all[k] as! [String: Any]
            XCTAssertEqual(["he", "en", "ru", "ka"].map { e[$0] as? String }, want, k)
        }
    }
}
