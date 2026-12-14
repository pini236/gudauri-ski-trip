import Foundation
#if canImport(Compression)
import Compression
#endif

/// The painted mountain's projection contract (`site/data/peak.json`, schema 1; the architect's conditions of
/// 25.11.2026 and Gate 0 of 30.11.2026), the same in every client and checked against `tools/fixtures/peak-projection.json`
/// (Android's `redesign/PeakContract.kt`). Pure: no UIKit, no SwiftUI. Points are metres of the site's projection
/// (x east, y south, around terrain.json's proj) and the height model's metres. The pick radius is the one the file
/// carries (`radius`, 24), whatever a handoff says.
public struct PeakContract: Sendable {
    public let radius: Double
    /// The picture's colours by day and night (`pal`: run colours, case, wire, station, shadow), as "#RRGGBB" strings.
    public let pal: [String: [String: String]]
    public let views: [View]

    public func view(_ id: String) -> View? { views.first { $0.id == id } }

    public struct Image: Sendable, Equatable {
        public let light: String, file: String
        public let alt: Double, az: Double
        public let night: Bool
        public let bytes: Int
        public let sha256: String
    }
    /// A run's drawn lines in the picture's points, `[x0, y0, x1, y1, ...]` each.
    public struct Run: Sendable {
        public let key: String
        public let named: Bool
        public let lines: [[Double]]
    }
    public struct Lift: Sendable {
        public let name: String
        public let wire: [[Double]], ground: [[Double]]
        /// Towers `[x0, y0, x1, y1]` (foot, top), cabins `[x0, y0, x1, y1]`, stations `[x, y]`, all in picture points.
        public let towers: [[Double]], cabins: [[Double]], stations: [[Double]]
    }
    /// One drawing step of the small real things: `k` "l" (line), "p" (polygon), "c" (circle) or "sh" (building shadow `i`).
    public struct Op: Sendable {
        public let k: String
        public let p: [Double]
        public let fill: String?, stroke: String?
        public let w: Double, o: Double
        public let i: Int
        public let x: Double, y: Double, r: Double
    }
    /// The shadows of a view: the offset of a point 100 m up per light, and the buildings' shadow polygons per light.
    public struct Shadows: Sendable {
        public let shadow: [String: [Double]]
        public let bshadow: [String: [[Double]]]
    }
    /// A name on the picture: text, an optional height in metres, and where it sits.
    public struct Name: Sendable, Equatable { public let t: String; public let sub: Int?; public let x: Double, y: Double }
    /// The near view (390 x 560): x_near = x_far * k + tx. Its pictures are `zoom-<light>.webp`.
    public struct Zoom: Sendable {
        public let width: Int, height: Int
        public let k: Double, tx: Double, ty: Double
        public let details: [String: [Op]]
        public let shadows: Shadows
        public let lifts: [String: (towers: [[Double]], cabins: [[Double]], stations: [[Double]])]
    }
    /// Where a point is drawn: picture points `x`, `y`, and its distance `d` from the eye (for the depth grid).
    public struct Screen: Sendable, Equatable { public let x: Double, y: Double, d: Double }

    public struct View: Sendable {
        public let id: String
        public let packaged: Bool
        public let rev: String?, path: String?
        public let width: Int, height: Int
        public let images: [Image]
        public let runs: [Run]
        public let lifts: [Lift]
        public let details: [String: [Op]]
        public let shadows: Shadows
        public let names: [Name]
        public let zoom: Zoom?
        let s: Double, cx: Double, cn: Double, near: Double, yc: Double, zref: Double, step: Double
        let f: [Double], c: [Double]
        let fe: Double, fn: Double, re: Double, rn: Double
        let cell: Int, tol: Double, dnx: Int, dny: Int
        let depth: [UInt16]

        private func table(_ t: [Double], _ d: Double) -> Double {
            let i = min(max(d / step, 0), Double(t.count - 1))
            let i0 = min(Int(i.rounded(.down)), t.count - 2)
            let k = i - Double(i0)
            return t[i0] * (1 - k) + t[i0 + 1] * k
        }

        /// Where the picture draws ground at site `x`, `y` (metres east, south) and height `z`.
        public func project(x: Double, y: Double, z: Double) -> Screen {
            let e = x - cx, n = -y - cn
            let u = e * re + n * rn, d = e * fe + n * fn + near
            return Screen(x: Double(width) / 2 + s * u, y: yc - s * (table(f, d) + (z - zref) * table(c, d)), d: d)
        }

        /// Whether a projected point is seen: inside the picture and not behind a ridge (the depth grid, nearest cell).
        public func visible(_ p: Screen) -> Bool {
            if p.x < 0 || p.x > Double(width) || p.y < 0 || p.y > Double(height) { return false }
            let j = min(max(Int(p.x / Double(cell)), 0), dnx - 1), i = min(max(Int(p.y / Double(cell)), 0), dny - 1)
            return p.d <= Double(depth[i * dnx + j]) + tol
        }

        /// The named run whose drawn line is nearest to the point (picture points), within `radius`; nil if none.
        public func tap(x: Double, y: Double, radius: Double) -> String? { tapHit(x: x, y: y, radius: radius)?.key }

        /// `tap` with the distance (picture points) of the run it chooses.
        public func tapHit(x: Double, y: Double, radius: Double) -> (key: String, d: Double)? {
            StagePick.nearestHit(runs.filter(\.named).flatMap { r in r.lines.map { StagePick.Line(key: r.key, xy: $0, seen: nil) } },
                                  x: x, y: y, radius: radius)
        }
    }

    public enum ParseError: Error, Equatable { case schema(Int), depth(Int, Int), unreadable }

    public static func parse(_ data: Data) throws -> PeakContract {
        guard let o = try JSONSerialization.jsonObject(with: data) as? [String: Any] else { throw ParseError.unreadable }
        let schema = (o["schema"] as? NSNumber)?.intValue ?? 0
        guard schema == 1 else { throw ParseError.schema(schema) }
        guard let radius = (o["radius"] as? NSNumber)?.doubleValue, let vs = o["views"] as? [[String: Any]] else { throw ParseError.unreadable }
        return PeakContract(radius: radius, pal: (o["pal"] as? [String: [String: String]]) ?? [:], views: try vs.map(parseView))
    }

    private static func num(_ o: [String: Any], _ k: String) throws -> Double {
        guard let v = (o[k] as? NSNumber)?.doubleValue else { throw ParseError.unreadable }
        return v
    }
    private static func nums(_ o: [String: Any], _ k: String) throws -> [Double] {
        guard let a = o[k] as? [NSNumber] else { throw ParseError.unreadable }
        return a.map(\.doubleValue)
    }
    private static func lines(_ a: Any?) throws -> [[Double]] {
        guard let a = a as? [[NSNumber]] else { throw ParseError.unreadable }
        return a.map { $0.map(\.doubleValue) }
    }

    /// Lines that may be missing: empty then.
    private static func lines0(_ a: Any?) -> [[Double]] { ((a as? [[NSNumber]]) ?? []).map { $0.map(\.doubleValue) } }

    private static func ops(_ a: Any?) -> [String: [Op]] {
        guard let o = a as? [String: [[String: Any]]] else { return [:] }
        return o.mapValues { list in
            list.compactMap { e in
                guard let k = e["k"] as? String else { return nil }
                func d(_ n: String, _ def: Double) -> Double { (e[n] as? NSNumber)?.doubleValue ?? def }
                return Op(k: k, p: ((e["p"] as? [NSNumber]) ?? []).map(\.doubleValue), fill: e["f"] as? String, stroke: e["s"] as? String,
                          w: d("w", 0), o: d("o", 1), i: Int(d("i", -1)), x: d("x", 0), y: d("y", 0), r: d("r", 0))
            }
        }
    }

    private static func shadows(_ a: Any?) -> Shadows {
        let o = a as? [String: Any] ?? [:]
        let sh = (o["shadow"] as? [String: [NSNumber]])?.mapValues { $0.map(\.doubleValue) } ?? [:]
        let bs = (o["bshadow"] as? [String: [[NSNumber]]])?.mapValues { $0.map { $0.map(\.doubleValue) } } ?? [:]
        return Shadows(shadow: sh, bshadow: bs)
    }

    private static func zoom(_ z: [String: Any]) -> Zoom? {
        guard let w = (z["W"] as? NSNumber)?.intValue, let h = (z["H"] as? NSNumber)?.intValue,
              let f = z["from_hero"] as? [String: NSNumber], let k = f["k"]?.doubleValue, let tx = f["tx"]?.doubleValue, let ty = f["ty"]?.doubleValue else { return nil }
        var lifts: [String: (towers: [[Double]], cabins: [[Double]], stations: [[Double]])] = [:]
        for (n, v) in (z["lifts"] as? [String: [String: Any]]) ?? [:] { lifts[n] = (lines0(v["towers"]), lines0(v["cabins"]), lines0(v["stations"])) }
        return Zoom(width: w, height: h, k: k, tx: tx, ty: ty, details: ops(z["details"]), shadows: shadows(z["shadows"]), lifts: lifts)
    }

    private static func parseView(_ v: [String: Any]) throws -> View {
        guard let id = v["id"] as? String, let dp = v["depth"] as? [String: Any], let b64 = dp["b64"] as? String,
              let packed = Data(base64Encoded: b64), let im = v["images"] as? [[String: Any]],
              let rs = v["runs"] as? [[String: Any]], let ls = v["lifts"] as? [[String: Any]] else { throw ParseError.unreadable }
        let nx = Int(try num(dp, "nx")), ny = Int(try num(dp, "ny"))
        let raw = try inflate(packed, count: nx * ny * 2)
        let depth: [UInt16] = (0..<nx * ny).map { UInt16(raw[$0 * 2]) | UInt16(raw[$0 * 2 + 1]) << 8 }
        let az = try num(v, "az") * .pi / 180
        let c = try nums(v, "c")
        return View(
            id: id, packaged: (v["packaged"] as? Bool) ?? false,
            rev: (v["rev"] as? String).flatMap { $0.isEmpty ? nil : $0 }, path: (v["path"] as? String).flatMap { $0.isEmpty ? nil : $0 },
            width: Int(try num(v, "W")), height: Int(try num(v, "H")),
            images: try im.map {
                guard let light = $0["light"] as? String, let file = $0["file"] as? String, let sha = $0["sha256"] as? String,
                      let night = $0["night"] as? Bool else { throw ParseError.unreadable }
                return Image(light: light, file: file, alt: try num($0, "alt"), az: try num($0, "az"), night: night,
                             bytes: Int(try num($0, "bytes")), sha256: sha)
            },
            runs: try rs.map {
                guard let key = $0["key"] as? String, let named = $0["named"] as? Bool else { throw ParseError.unreadable }
                return Run(key: key, named: named, lines: try lines($0["l"]))
            },
            lifts: try ls.map {
                guard let name = $0["name"] as? String else { throw ParseError.unreadable }
                return Lift(name: name, wire: try lines($0["wire"]), ground: try lines($0["ground"]),
                            towers: lines0($0["towers"]), cabins: lines0($0["cabins"]), stations: lines0($0["stations"]))
            },
            details: ops(v["details"]), shadows: shadows(v["shadows"]),
            names: ((v["names"] as? [[String: Any]]) ?? []).compactMap { n in
                guard let t = n["t"] as? String, let x = (n["x"] as? NSNumber)?.doubleValue, let y = (n["y"] as? NSNumber)?.doubleValue else { return nil }
                return Name(t: t, sub: (n["sub"] as? NSNumber)?.intValue, x: x, y: y)
            },
            zoom: (v["zoom"] as? [String: Any]).flatMap(zoom),
            s: try num(v, "S"), cx: c[0], cn: c[1], near: try num(v, "near"), yc: try num(v, "y_c"), zref: try num(v, "zref"),
            step: try num(v, "step"), f: try nums(v, "F"), c: try nums(v, "C"),
            fe: sin(az), fn: cos(az), re: cos(az), rn: -sin(az),
            cell: Int(try num(dp, "cell")), tol: try num(dp, "tol"), dnx: nx, dny: ny, depth: depth)
    }

    /// The depth grid is zlib (header, raw deflate, checksum); the system decoder takes the raw deflate in the middle.
    static func inflate(_ z: Data, count: Int) throws -> [UInt8] {
        #if canImport(Compression)
        guard z.count > 6 else { throw ParseError.depth(0, count) }
        var out = [UInt8](repeating: 0, count: count)
        let n = z.dropFirst(2).dropLast(4).withUnsafeBytes { src in
            compression_decode_buffer(&out, count, src.bindMemory(to: UInt8.self).baseAddress!, src.count, nil, COMPRESSION_ZLIB)
        }
        guard n == count else { throw ParseError.depth(n, count) }
        return out
        #else
        throw ParseError.depth(0, count)
        #endif
    }
}

/// The pick rule, the same for the picture and the live model (Android's `StagePick`, `redesign/Stage.kt`). The radius
/// is the contract's (`PeakContract.radius`, 24 in the file), never a number of its own.
public enum StagePick {
    /// One run's line on the screen, `[x0, y0, x1, y1, ...]`, with a seen flag per point when some can be hidden.
    public struct Line: Sendable {
        public let key: String
        public let xy: [Double]
        public let seen: [Bool]?
        public init(key: String, xy: [Double], seen: [Bool]?) { self.key = key; self.xy = xy; self.seen = seen }
    }

    /// The key of the line passing nearest the point within `radius` (strictly inside it); a segment with a hidden end
    /// is never chosen (behind a ridge or the eye), and a tie keeps the earlier line in the list.
    public static func nearest(_ lines: [Line], x px: Double, y py: Double, radius: Double) -> String? {
        nearestHit(lines, x: px, y: py, radius: radius)?.key
    }

    /// `nearest` with the distance of the line it chooses (WN tap rule, `WnRules.approxWins`), or nil when none is within `radius`.
    public static func nearestHit(_ lines: [Line], x px: Double, y py: Double, radius: Double) -> (key: String, d: Double)? {
        var best: String?, bd = radius
        for l in lines {
            let p = l.xy, n = p.count / 2
            guard n >= 2 else { continue }
            for i in 0..<(n - 1) {
                if let s = l.seen, !s[i] || !s[i + 1] { continue }
                let ax = p[i * 2], ay = p[i * 2 + 1], vx = p[i * 2 + 2] - ax, vy = p[i * 2 + 3] - ay
                let t = min(max(((px - ax) * vx + (py - ay) * vy) / max(vx * vx + vy * vy, 1e-9), 0), 1)
                let d = hypot(ax + t * vx - px, ay + t * vy - py)
                if d < bd { bd = d; best = l.key }
            }
        }
        return best.map { ($0, bd) }
    }
}
