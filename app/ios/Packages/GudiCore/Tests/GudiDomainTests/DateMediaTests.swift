import XCTest
@testable import GudiDomain

/// The film and the story of a date with several recordings: every case of tools/fixtures/day-media.json
/// (tools/dayrec/daymedia.py; Android's `DateMediaTest` reads the same file).
final class DateMediaTests: XCTestCase {
    private struct Fixture: Decodable { var tol: Double, cases: [Case] }
    private struct Case: Decodable { var name: String, saved: [String: Saved?], want: Want, delete: [String], after: [Want] }
    private struct Saved: Decodable { var items: [DayRec.Moment] }
    private struct Want: Decodable { var ready: Bool, film: Film?, story: Story? }
    private struct Film: Decodable { var length_ms: Int64, at: [[Int64]], of: [[Int64]] }
    private struct Story: Decodable { var items: [DayRec.Moment], story: [Int], share: Int?, theme: String? }

    /// One case, ready to run: the untyped part of the file gives the recordings and their results.
    private struct Given { var c: Case, recs: [DaysByDate.Rec], results: [String: DayRec.Analysis], saved: [String: [DayRec.Moment]] }

    private func rules() throws -> DayRec.MomentConfig {
        try XCTUnwrap(DayRec.Params(Data(contentsOf: Repo.root.appendingPathComponent("tools/fixtures/dayrec-params.json"))).moments)
    }

    private func load() throws -> (tol: Double, all: [Given]) {
        let typed = try JSONDecoder().decode(Fixture.self, from: Data(contentsOf: Repo.root.appendingPathComponent("tools/fixtures/day-media.json")))
        let raw = RulesFixture.objs(try RulesFixture.load("day-media.json")["cases"])
        XCTAssertEqual(typed.cases.count, raw.count)
        return (typed.tol, try zip(typed.cases, raw).map { c, o in
            Given(c: c, recs: RulesFixture.objs(o["recordings"]).map(RulesFixture.rec),
                  results: try (o["results"] as! [String: [String: Any]]).mapValues(RulesFixture.result), saved: c.saved.compactMapValues { $0?.items })
        })
    }

    /// Equal, a number within `tol`.
    private func same(_ a: DayRec.Value, _ b: DayRec.Value, _ tol: Double) -> Bool {
        switch (a, b) {
        case let (.num(x), .num(y)): return abs(x - y) <= tol
        case let (.list(x), .list(y)): return x.count == y.count && zip(x, y).allSatisfy { same($0, $1, tol) }
        case let (.obj(x), .obj(y)): return Set(x.keys) == Set(y.keys) && x.allSatisfy { same($0.value, y[$0.key]!, tol) }
        default: return a == b
        }
    }

    private func check(_ n: String, _ got: DateMedia.Media, _ want: Want, _ tol: Double) {
        XCTAssertEqual(got.ready, want.ready, n)
        XCTAssertEqual(got.film == nil, want.film == nil, "\(n) film")
        if let g = got.film, let w = want.film {
            // whole milliseconds, and equal: no tolerance
            XCTAssertEqual(g.length, w.length_ms, "\(n) length")
            for x in w.at { XCTAssertEqual(g.at(x[0]), x[1], "\(n) at \(x[0])") }
            for x in w.of { XCTAssertEqual(g.of(x[0]), x[1], "\(n) of \(x[0])") }
        }
        XCTAssertEqual(got.story == nil, want.story == nil, "\(n) story")
        if let g = got.story, let w = want.story {
            XCTAssertEqual(g.items.map(\.key), w.items.map(\.key), n)
            for (a, b) in zip(g.items, w.items) {
                XCTAssertEqual(a.t, b.t, "\(n) \(b.key)"); XCTAssertEqual(a.seed, b.seed, "\(n) \(b.key)")
                XCTAssertTrue(same(.obj(a.p), .obj(b.p), tol), "\(n) \(b.key): \(a.p) != \(b.p)")
            }
            XCTAssertEqual(g.story, w.story, n); XCTAssertEqual(g.share, w.share, n); XCTAssertEqual(g.theme, w.theme, n)
        }
    }

    /// In phones of several time zones. The language cannot be changed inside a running test; that the rules never ask for it is
    /// `testNothingOfThePhoneIsRead`.
    func testEveryCaseAndEveryDeleteInAnyPhoneZone() throws {
        let M = try rules(), (tol, all) = try load()
        XCTAssertGreaterThanOrEqual(all.count, 46)
        let was = NSTimeZone.default
        defer { NSTimeZone.default = was }
        for zone in ["Asia/Tbilisi", "America/Los_Angeles", "Pacific/Auckland"] {
            NSTimeZone.default = TimeZone(identifier: zone)!
            for g in all {
                let n = "\(g.c.name) \(zone)"
                check(n, DateMedia.media(g.recs, g.results, saved: g.saved, M), g.c.want, tol)
                // the order they are given in says nothing
                check("\(n), turned", DateMedia.media(g.recs.reversed(), g.results, saved: g.saved, M), g.c.want, tol)
                XCTAssertEqual(g.c.delete.count, g.c.after.count, n)
                var recs = g.recs
                for (id, want) in zip(g.c.delete, g.c.after) {
                    recs.removeAll { $0.id == id }
                    check("\(n) without \(id)", DateMedia.media(recs, g.results, saved: g.saved, M), want, tol)
                }
            }
        }
    }

    /// The film's place at a second is half up: 60000 * 3 / 64 = 2812.5 is 2813 (a half to the even one would be 2812).
    func testTheFilmRoundsHalfUp() throws {
        let f = try XCTUnwrap(DateMedia.Film([.init(from: 0, to: 64_000, ids: ["a"], minutes: nil)], [:], maxAt: nil))
        XCTAssertEqual(f.ms.count, 65)
        XCTAssertEqual(f.of(3000), 2813)
        XCTAssertEqual(f.of(1000), 938)
        XCTAssertEqual(f.length, 60_000)
        XCTAssertEqual(f.at(-1), 0); XCTAssertEqual(f.at(60_001), 64_000)
        XCTAssertNil(DateMedia.Film([], [:], maxAt: nil))
        XCTAssertNil(DateMedia.Film([.init(from: 5, to: 5, ids: ["a"], minutes: nil)], [:], maxAt: nil), "nothing lasts")
    }

    /// The story's seconds and minutes: a half goes to the even one. Two queues of 2.5 s are 2 + 2, and 32.5 minutes are 32.
    func testTheStoryRoundsAHalfToTheEven() throws {
        let M = try rules(), all = try load().all
        let split = try XCTUnwrap(all.first { $0.c.name.contains("a half minute to the even one") })
        let told = try XCTUnwrap(DateMedia.media(split.recs, split.results, saved: split.saved, M).story?.items.first { $0.key == "time_split" })
        XCTAssertEqual(split.results.values.reduce(0) { $0 + ($1.stats?.skiS ?? 0) }, 32 * 60 + 30)
        XCTAssertEqual(told.p["ski"], DayRec.Value.int(32))

        func one(_ id: String, _ t: Int64) throws -> (DaysByDate.Rec, DayRec.Analysis) {
            let r = try RulesFixture.result(["gaps": [Any](), "stats": ["descents": 1, "lifts": 0, "ski_dist_m": 900.0, "drop_m": 200.0] as [String: Any], "segments": [
                ["type": "stop", "kind": "queue", "t0": t, "t1": t + 2500] as [String: Any],
                ["type": "descent", "t0": t + 60_000, "t1": t + 120_000, "dist_m": 900.0, "drop_m": 200.0] as [String: Any],
            ]])
            return (.init(id: id, start: t, first: t, end: t + 120_000, tz: "Asia/Tbilisi", state: .ok, inside: true, descents: 1, dropM: 200, distM: 900), r)
        }
        let a = try one("a", 1_799_643_600_000), b = try one("b", 1_799_650_000_000)
        let q = DayRec.Moment(key: "queue", t: a.0.start, seed: 0, p: ["s": .int(2), "lift": .str("Goodaura"), "total_s": .int(2), "count": .int(1)])
        let m = DateMedia.media([a.0, b.0], ["a": a.1, "b": b.1], saved: ["a": [q], "b": []], M)
        XCTAssertEqual(m.story?.items.first?.p["total_s"], DayRec.Value.int(4))
        XCTAssertEqual(m.story?.items.first?.p["count"], DayRec.Value.int(2))
    }

    /// Every moment the engine has is in a case, told or on purpose not.
    func testEveryMomentIsInACase() throws {
        let seen = try load().all.flatMap { $0.saved.values.flatMap { $0 } }
        XCTAssertEqual(Set(try rules().priority.keys), Set(seen.map(\.key)))
        for m in seen { XCTAssertEqual(m.seed, DayRec.seed(m.key, m.t)) }
    }

    /// A pure function: the rules name no file, clock, zone or language, and none of the counters of the moments (read as text, since
    /// a test cannot see a call that was not made).
    func testNothingOfThePhoneIsRead() throws {
        let src = try String(contentsOf: Repo.root.appendingPathComponent("app/ios/Packages/GudiCore/Sources/GudiDomain/MyDays/DateMedia.swift"), encoding: .utf8)
        let code = src.split(separator: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }.joined(separator: "\n")
        XCTAssertTrue(code.contains("DayRec.choose"))
        for word in ["FileManager", "Data(", "URL", "Date(", "Calendar", "TimeZone", "Locale", "Formatter", "format:", "UserDefaults", "History", "tripAdd", "update(", "DayRec.moments", "MomentsBook", "write("] {
            XCTAssertFalse(code.contains(word), word)
        }
    }
}
