import XCTest
@testable import GudiDomain

/// P.25: every state of the top pill (TP1 to TP7) from the shared values in tools/fixtures/top-pill.json.
final class TopPillTests: XCTestCase {
    typealias X = RulesFixture

    func testTheLiftsHalf() throws {
        for c in X.objs(try X.load("top-pill.json")["lifts"]) {
            let st = c["status"] as? [String: Any]
            let status = st.map { TopPill.Status(fresh: $0["fresh"] as! Bool, total: X.int($0["total"]), open: X.int($0["open"]), wind: X.int($0["wind"])) }
            let op = c["opening"] as? [String: Any]
            let opening = op.map { TopPill.Opening(kind: TopPill.Opening.Kind(rawValue: $0["kind"] as! String)!, days: X.int($0["days"]), progress: X.f($0["progress"]), postponed: $0["postponed"] as! Bool) }
            let got = TopPill.lifts(status: status, opening: opening, lateOpen: (c["lateOpen"] as? Bool) ?? false, localHour: X.int(c["hour"]))
            let e = c["expect"] as! [String: Any]
            let name = c["name"] as! String
            XCTAssertEqual(got.kind.rawValue, e["kind"] as! String, name)
            if let v = e["open"] { XCTAssertEqual(got.open, X.int(v), name) }
            if let v = e["total"] { XCTAssertEqual(got.total, X.int(v), name) }
            if let v = e["windStopped"] { XCTAssertEqual(got.windStopped, X.int(v), name) }
            if let v = e["days"] { XCTAssertEqual(got.days, X.int(v), name) }
            if let v = e["progress"] { XCTAssertEqual(got.progress, X.f(v), accuracy: 0.0001, name) }
            if let v = e["postponed"] { XCTAssertEqual(got.postponed, v as! Bool, name) }
            if e.keys.contains("tomorrowAt") { XCTAssertEqual(got.tomorrowAt, X.optStr(e["tomorrowAt"]), name) }
        }
    }

    func testTheConstantsAreTheSharedOnes() throws {
        let f = try X.load("top-pill.json")
        XCTAssertEqual(TopPill.firstLift, f["firstLift"] as! String)
        XCTAssertEqual(TopPill.eveningHour, X.int(f["eveningHour"]))
        XCTAssertEqual(TopPill.freshSnowCm, X.int(f["freshSnowCm"]))
        XCTAssertEqual(TopPill.gustsKmh, X.int(f["gustsKmh"]))
        XCTAssertEqual(TopPill.longCaption, X.int(f["longCaption"]))
        XCTAssertEqual(TopPill.bigTextFrom, X.f(f["bigTextFrom"]))
    }

    func testConditionCodes() throws {
        for c in X.objs(try X.load("top-pill.json")["cond"]) {
            XCTAssertEqual(TopPill.cond(code: X.optInt(c["code"]), gust: X.optInt(c["gust"]), night: c["night"] as! Bool).rawValue, c["expect"] as! String, "\(c)")
        }
    }

    func testTheWeatherHalf() throws {
        for c in X.objs(try X.load("top-pill.json")["weather"]) {
            let now = c["now"] as? [String: Any]
            let got = TopPill.weather(temp: now.flatMap { X.optInt($0["temp"]) }, gust: now.flatMap { X.optInt($0["gust"]) }, snow24: now.flatMap { X.optInt($0["snow24"]) },
                                      code: X.optInt(c["code"]), hour: X.int(c["hour"]), preSeason: c["preSeason"] as! Bool, snowAhead: X.optInt(c["snowAhead"]))
            let name = c["name"] as! String
            if X.isNull(c["expect"]) { XCTAssertNil(got, name); continue }
            let e = c["expect"] as! [String: Any]
            guard let w = got else { XCTFail("no weather: \(name)"); continue }
            if let v = e["cond"] { XCTAssertEqual(w.cond.rawValue, v as! String, name) }
            if let v = e["line"] { XCTAssertEqual(w.line.rawValue, v as! String, name) }
            if let v = e["temp"] { XCTAssertEqual(w.temp, X.int(v), name) }
            if let v = e["n"] { XCTAssertEqual(w.n, X.int(v), name) }
            if let v = e["night"] { XCTAssertEqual(w.night, v as! Bool, name) }
        }
    }

    func testTheWeatherWordDropsForLongCaptionsAndBigText() throws {
        for c in X.objs(try X.load("top-pill.json")["compact"]) {
            let kind = TopPill.LiftsKind(rawValue: c["liftsKind"] as! String)!
            XCTAssertEqual(TopPill.compactWeather(fontScale: X.f(c["fontScale"]), liftsChars: TopPill.liftsChars(TopPill.Lifts(kind))), c["expect"] as! Bool, "\(c)")
        }
    }
}
