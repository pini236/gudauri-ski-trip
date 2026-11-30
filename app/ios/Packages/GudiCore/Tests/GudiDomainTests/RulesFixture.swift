import Foundation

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
}
