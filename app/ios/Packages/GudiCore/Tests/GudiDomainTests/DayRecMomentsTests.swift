import XCTest
import GudiData
@testable import GudiDomain

/// The moments engine against tools/fixtures/dayrec-moments.json, exactly (README, "The moments"): each case on the
/// reference's expected final result (not this app's analysis, so the engine is tested on its own), the chain of four
/// days, each from the history the one before returned, and the cards on the lift.
final class DayRecMomentsTests: XCTestCase {
    static func url(_ p: String) -> URL { Repo.root.appendingPathComponent(p) }
    func url(_ p: String) -> URL { Self.url(p) }
    func load() throws -> (fx: [String: Any], finals: [String: Any], runs: [String: DayRec.RunInfo], M: DayRec.MomentConfig) { try Self.loadFixtures() }
    func analysis(_ o: Any) throws -> DayRec.Analysis { try Self.analysis(o) }

    /// Not named `load`: on Apple's compiler `load()` also names `NSObject.load`, and a call from another test class is ambiguous.
    static func loadFixtures() throws -> (fx: [String: Any], finals: [String: Any], runs: [String: DayRec.RunInfo], M: DayRec.MomentConfig) {
        let fx = try JSONSerialization.jsonObject(with: Data(contentsOf: url("tools/fixtures/dayrec-moments.json"))) as! [String: Any]
        let cases = try JSONSerialization.jsonObject(with: Data(contentsOf: url("tools/fixtures/dayrec-cases.json"))) as! [String: Any]
        var finals: [String: Any] = [:]
        for c in cases["cases"] as! [[String: Any]] { finals[c["name"] as! String] = (c["expected"] as! [String: Any])["final"] }
        let params = try DayRec.Params(Data(contentsOf: url("tools/fixtures/dayrec-params.json")))
        let net = try DayRec.Net(runsAndLifts: Data(contentsOf: url("site/data/runs-and-lifts.json")),
                                 terrain: Terrain.parse(Data(contentsOf: url("site/data/terrain.json"))), params: params)
        let M = try XCTUnwrap(params.moments)
        XCTAssertEqual((fx["moments"] as! NSNumber).intValue, M.version)
        return (fx, finals, net.runs, M)
    }

    static func analysis(_ o: Any) throws -> DayRec.Analysis {
        let d = JSONDecoder(); d.keyDecodingStrategy = .convertFromSnakeCase
        return try d.decode(DayRec.Analysis.self, from: JSONSerialization.data(withJSONObject: o))
    }

    func history(_ o: Any) throws -> DayRec.History {
        try JSONDecoder().decode(DayRec.History.self, from: JSONSerialization.data(withJSONObject: o))
    }

    func json<T: Encodable>(_ v: T?) throws -> Any {
        guard let v else { return NSNull() }
        return try JSONSerialization.jsonObject(with: JSONEncoder().encode(v), options: .fragmentsAllowed)
    }

    func testEveryCase() throws {
        let (fx, finals, runs, M) = try load()
        for c in fx["cases"] as! [[String: Any]] {
            let r = try analysis(finals[c["final"] as! String]!)
            let trip = (c["trip"] as? [String: Any]).map { DayRec.TripKey(start: $0["start"] as! String, last: $0["last"] as! Bool) }
            let got = DayRec.moments(r, history: try history(c["history"]!), runs: runs, M, trip: trip)
            let diff = Self.diff(c["expected"]!, try json(got), "")
            XCTAssertNil(diff, "\(c["name"]!): \(diff ?? "")")
        }
    }

    func testTheChain() throws {
        let (fx, finals, runs, M) = try load()
        var h: DayRec.History?
        for c in fx["chain"] as! [[String: Any]] {
            let given = try history(c["history"]!)
            if let h { XCTAssertEqual(h, given, "the chain's history") }
            let got = DayRec.moments(try analysis(finals[c["final"] as! String]!), history: h ?? given, runs: runs, M)
            let diff = Self.diff(c["expected"]!, try json(got), "")
            XCTAssertNil(diff, "chain \(c["final"]!): \(diff ?? "")")
            h = got.history
        }
    }

    /// Three days of one trip, each from the history the one before returned, with "your trip" passed (README, trip_chain).
    func testTheTripChain() throws {
        let (fx, finals, runs, M) = try load()
        var h: DayRec.History?
        for c in fx["trip_chain"] as! [[String: Any]] {
            let given = try history(c["history"]!)
            if let h { XCTAssertEqual(h, given, "the trip chain's history") }
            let t = c["trip"] as! [String: Any]
            let trip = DayRec.TripKey(start: t["start"] as! String, last: t["last"] as! Bool)
            let got = DayRec.moments(try analysis(finals[c["final"] as! String]!), history: h ?? given, runs: runs, M, trip: trip)
            let diff = Self.diff(c["expected"]!, try json(got), "")
            XCTAssertNil(diff, "trip chain \(c["final"]!): \(diff ?? "")")
            h = got.history
        }
    }

    /// The trip by dates and its summary shown once (tools/fixtures/dayrec-moments-days.json, synthetic): the trip key, the
    /// totals, the summary, and which recording shows it after each one is added.
    func testTheTripByDates() throws {
        let (_, finals, runs, M) = try load()
        let fx = try JSONSerialization.jsonObject(with: Data(contentsOf: url("tools/fixtures/dayrec-moments-days.json"))) as! [String: Any]
        let ski = fx["ski_days"] as! [String: String]
        func day(_ s: String) -> Day { let p = s.split(separator: "-").map { Int($0)! }; return Day(p[0], p[1], p[2])! }
        let days = day(ski["first"]!)...day(ski["last"]!)
        func ints(_ o: Any?) -> [Int] { (o as! [Any]).map { ($0 as! NSNumber).intValue } }
        func key(_ o: [String: Any], _ name: String) -> DayRec.TripKey? {
            let got = DayRec.tripKey(days, start: (o["start"] as! NSNumber).int64Value, tz: o["tz"] as? String)
            let want = (o["trip"] as? [String: Any]).map { DayRec.TripKey(start: $0["start"] as! String, last: $0["last"] as! Bool, day: $0["day"] as? String) }
            XCTAssertEqual(got, want, name)
            return got
        }
        for d in fx["dates"] as! [[String: Any]] { _ = key(d, "\(d)") }
        XCTAssertNil(DayRec.tripKey(nil, start: 0, tz: nil))
        for s in fx["scenarios"] as! [[String: Any]] {
            let name = s["name"] as! String, recs = s["recordings"] as! [[String: Any]]
            var h = DayRec.History()
            if let old = s["old_trip"] as? [String: Any] {
                h.trip = try JSONDecoder().decode(DayRec.TripTotals.self, from: JSONSerialization.data(withJSONObject: old))
            }
            var done: [DayRec.TripRecording] = [], all: [DayRec.Moments] = []
            for (i, c) in recs.enumerated() {
                let at = "\(name) [\(i)]"
                var trip = key(c, at)
                trip?.days = (c["days"] as! NSNumber).intValue   // the one count, over what is on the phone then
                let m = DayRec.moments(try analysis(finals[c["final"] as! String]!), history: h, runs: runs, M, trip: trip)
                h = m.history
                let sum = m.items.first { $0.key == "trip" }
                XCTAssertNil(Self.diff(c["totals"]!, try json(h.trip), ""), at)
                XCTAssertNil(Self.diff(c["summary"]!, try json(sum?.p), ""), at)
                let start = (c["start"] as! NSNumber).int64Value
                done.append(.init(start: start, day: DayUploadSummary.day(start: start, tz: c["tz"] as? String), hasTrip: sum != nil))
                all.append(m)
                XCTAssertEqual(done.indices.filter { DayRec.showsTrip(done[$0], among: done) }, ints(c["shown"]), at)
            }
            for (i, c) in recs.enumerated() {
                let m = all[i], shown = DayRec.showsTrip(done[i], among: done) ? m : DayRec.withoutTrip(m)
                let view = c["view"] as! [String: Any]
                XCTAssertEqual(shown.items.map(\.key), view["keys"] as! [String], "\(name) [\(i)]")
                XCTAssertEqual(shown.story, ints(view["story"]), "\(name) [\(i)]")
                XCTAssertEqual(shown.share, (view["share"] as? NSNumber)?.intValue, "\(name) [\(i)]")
            }
        }
    }

    /// A descent only a hole in the recording shows (`gap`; tools/fixtures/dayrec-moments-gap.json, synthetic): never the
    /// longest descent, and no length or distance in the history. The history is read back from its own file each time.
    func testTheHoles() throws {
        let (_, _, runs, M) = try load()
        let fx = try JSONSerialization.jsonObject(with: Data(contentsOf: url("tools/fixtures/dayrec-moments-gap.json"))) as! [String: Any]
        for c in fx["cases"] as! [[String: Any]] {
            let got = DayRec.moments(try analysis(c["final"]!), history: try history(c["history"]!), runs: runs, M)
            let diff = Self.diff(c["expected"]!, try json(got), "")
            XCTAssertNil(diff, "\(c["name"]!): \(diff ?? "")")
            XCTAssertEqual(try JSONDecoder().decode(DayRec.History.self, from: JSONEncoder().encode(got.history)), got.history)
        }
    }

    /// tools/fixtures/dayrec-moments-away.json (tools/dayrec/awaymoments.py, synthetic): outside Gudauri no personal best is written.
    func testARecordingOutsideSetsNoBest() throws {
        let (_, _, runs, M) = try load()
        let chains = try JSONSerialization.jsonObject(with: Data(contentsOf: url("tools/fixtures/dayrec-moments-away.json"))) as! [String: Any]
        let all = chains["chains"] as! [[String: Any]]
        XCTAssertGreaterThanOrEqual(all.count, 3)
        for c in all {
            var h = DayRec.History()
            for (i, s) in (c["steps"] as! [[String: Any]]).enumerated() {
                let got = DayRec.moments(try analysis(s["final"]!), history: h, runs: runs, M, inside: s["inside"] as! Bool)
                let diff = Self.diff(s["expected"]!, try json(got), "")
                XCTAssertNil(diff, "\(c["name"]!) [\(i)]: \(diff ?? "")")
                h = got.history
            }
        }
    }

    func testTheLiftCards() throws {
        let (fx, _, _, M) = try load()
        for c in fx["lift_cards"] as! [[String: Any]] {
            let got = DayRec.liftCard(try analysis(c["final"]!), M)
            let diff = Self.diff(c["expected"]!, try json(got), "")
            XCTAssertNil(diff, "\(c["name"]!): \(diff ?? "")")
        }
    }

    func testTheSeedIsCRC32() {
        XCTAssertEqual(DayRec.seed("queue", 1799645400000), 60599824)
    }

    /// The same JSON: equal keys, values and order of arrays; numbers by value.
    static func diff(_ a: Any, _ b: Any, _ path: String) -> String? {
        switch (a, b) {
        case (is NSNull, is NSNull): return nil
        case let (x as String, y as String): return x == y ? nil : "\(path): \(x) != \(y)"
        case let (x as [Any], y as [Any]):
            if x.count != y.count { return "\(path): \(x.count) items != \(y.count)" }
            for (i, (p, q)) in zip(x, y).enumerated() { if let d = diff(p, q, "\(path)[\(i)]") { return d } }
            return nil
        case let (x as [String: Any], y as [String: Any]):
            if Set(x.keys) != Set(y.keys) { return "\(path): keys \(x.keys.sorted()) != \(y.keys.sorted())" }
            for k in x.keys.sorted() { if let d = diff(x[k]!, y[k]!, "\(path).\(k)") { return d } }
            return nil
        case let (x as Bool, y as Bool) where !(a is NSNumber && b is NSNumber):
            return x == y ? nil : "\(path): \(x) != \(y)"
        case let (x as NSNumber, y as NSNumber):
            return x.doubleValue == y.doubleValue ? nil : "\(path): \(x) != \(y)"
        default: return "\(path): \(a) != \(b)"
        }
    }
}
