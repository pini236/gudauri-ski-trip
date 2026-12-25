import Foundation
@testable import GudiDomain

/// Reads a shared fixture from tools/fixtures (the same file the Android unit tests read) as untyped JSON.
enum RulesFixture {
    static func load(_ name: String) throws -> [String: Any] {
        let url = Repo.root.appendingPathComponent("tools/fixtures/\(name)")
        return try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as! [String: Any]
    }
    static func loadAt(_ path: String) throws -> [String: Any] {
        return try JSONSerialization.jsonObject(with: Data(contentsOf: Repo.root.appendingPathComponent(path))) as! [String: Any]
    }
    static func isNull(_ v: Any?) -> Bool { v == nil || v is NSNull }
    static func num(_ v: Any?) -> Double { (v as! NSNumber).doubleValue }
    static func f(_ v: Any?) -> Float { Float(num(v)) }
    static func int(_ v: Any?) -> Int { (v as! NSNumber).intValue }
    static func optInt(_ v: Any?) -> Int? { isNull(v) ? nil : int(v) }
    static func optF(_ v: Any?) -> Float? { isNull(v) ? nil : f(v) }
    static func optBool(_ v: Any?) -> Bool? { isNull(v) ? nil : (v as! Bool) }
    static func optStr(_ v: Any?) -> String? { isNull(v) ? nil : (v as! String) }
    static func floats(_ v: Any?) -> [Float] { (v as! [Any]).map { f($0) } }
    static func objs(_ v: Any?) -> [[String: Any]] { v as! [[String: Any]] }

    /// A recording of day-screen.json and day-media.json.
    static func rec(_ o: [String: Any]) -> DaysByDate.Rec {
        func i64(_ k: String) -> Int64? { (o[k] as? NSNumber)?.int64Value }
        return .init(id: o["id"] as! String, start: i64("start")!, first: i64("first"), end: i64("end"), tz: o["tz"] as? String,
                     state: .init(rawValue: o["state"] as! String)!, inside: o["inside"] as! Bool, descents: int(o["descents"]),
                     dropM: num(o["drop_m"]), distM: num(o["dist_m"]), maxKmh: (o["max_kmh"] as? NSNumber)?.doubleValue,
                     cutAt: i64("cut_at"), record: o["record"] as! Bool, stopAt: i64("stop_at"))
    }

    /// Its analysis. The fixtures hold only the fields that are read.
    static func result(_ o: [String: Any]) throws -> DayRec.Analysis {
        var r: [String: Any] = ["analysis": 0, "v": 1, "mode": "day", "points": 1, "falls": [Any]()], s: [String: Any] = ["ski_s": 0, "lift_s": 0, "lift_rise_m": 0]
        s.merge(o["stats"] as! [String: Any]) { $1 }
        r.merge(o) { $1 }
        r["stats"] = s
        return try DayRecMomentsTests.analysis(r)
    }
}
