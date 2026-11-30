import Foundation

/// The light of a moment for the live model, by the designer's rule (live handoff section 4; Android's `LiveLight`,
/// `redesign/LiveData.kt`): the seven keys ordered by the sun's height on its side of noon, blended linearly between
/// neighbours; at noon's height and above it is noon, more than 12 degrees under the horizon it is night (A-032, A-033).
/// Pure, so the tests can walk a whole day. Values: `tools/fixtures/live-rules.json`, read by both suites.
public enum LiveLight {
    public typealias V3 = SIMD3<Float>

    /// One of the seven keys of `peak-live.json` (`lights[]`).
    public struct Key: Sendable, Equatable {
        public let name: String, side: String
        public let alt: Float
        public let lit: V3, shade: V3, rock: V3, rockS: V3, zen: V3, hor: V3
        public let band: V3?
        public let direct: Float, stars: Float, az: Float
    }

    /// What the shader gets for a moment.
    public struct Mix: Sendable, Equatable {
        public let lit: V3, shade: V3, rock: V3, rockS: V3, zen: V3, hor: V3, band: V3
        public let bandOn: Float, direct: Float, stars: Float
        /// Towards the light: the sun above 5.5 degrees under the horizon (lifted to 1.2 degrees at least), else the moon.
        public let dir: V3
        public let glow: Float, sunUp: Float
    }

    public static let nightBelow: Float = -12
    public static let sunUntil: Float = -5.5

    /// The keys of `peak-live.json` (the designer's handoff, the same file Android packs).
    public static func keys(json: Data) throws -> [Key] {
        guard let o = try JSONSerialization.jsonObject(with: json) as? [String: Any], let ls = o["lights"] as? [[String: Any]] else { throw CocoaError(.coderReadCorrupt) }
        func v3(_ a: Any?) -> V3? { guard let a = a as? [Any], a.count == 3 else { return nil }; let n = a.map { ($0 as! NSNumber).floatValue }; return V3(n[0], n[1], n[2]) }
        func f(_ a: Any?) -> Float { (a as? NSNumber)?.floatValue ?? 0 }
        return try ls.map { l in
            guard let name = l["name"] as? String, let lit = v3(l["lit"]), let shade = v3(l["shade"]), let rock = v3(l["rock"]), let rockS = v3(l["rockS"]),
                  let zen = v3(l["zen"]), let hor = v3(l["hor"]) else { throw CocoaError(.coderReadCorrupt) }
            return Key(name: name, side: l["side"] as? String ?? "am", alt: f(l["alt"]), lit: lit, shade: shade, rock: rock, rockS: rockS, zen: zen, hor: hor,
                       band: v3(l["band"]), direct: f(l["direct"]), stars: f(l["stars"]), az: f(l["az"]))
        }
    }

    /// `altDeg` the sun's altitude, `am` before noon, `sunDir` towards the sun, `nightDir` the engine's light without a sun
    /// (the moon, or the weak light from the south-east), `moonUp` whether that is the moon.
    public static func at(_ keys: [Key], altDeg: Float, am: Bool, sunDir: V3, nightDir: V3, moonUp: Bool) -> Mix {
        func k(_ n: String) -> Key { keys.first { $0.name == n }! }
        let seq = am ? ["night", "blue", "dawn", "morning", "noon"] : ["night", "blue", "sunset", "after", "noon"]
        let alts = seq.map { $0 == "night" ? nightBelow : k($0).alt }
        var a = k(seq.last!), b = a, t: Float = 0
        if altDeg >= alts.last! {
        } else if altDeg <= alts.first! {
            a = k("night"); b = a
        } else {
            var i = 0
            while altDeg > alts[i + 1] { i += 1 }
            a = k(seq[i]); b = k(seq[i + 1]); t = (altDeg - alts[i]) / (alts[i + 1] - alts[i])
        }
        func m(_ x: V3, _ y: V3) -> V3 { x + (y - x) * t }
        let bandOn: Float = (a.band != nil ? 1 - t : 0) + (b.band != nil ? t : 0)
        let band = a.band ?? b.band ?? V3(1, 1, 1)
        var direct = a.direct + (b.direct - a.direct) * t
        let stars = a.stars + (b.stars - a.stars) * t
        let sun = altDeg > sunUntil
        let dir: V3
        if sun {
            // the sun's own direction, lifted to at least 1.2 degrees for the light and the shadows
            let h = max(Double(hypot(sunDir.x, sunDir.z)), 1e-6)
            let alt = max(atan2(Double(sunDir.y), h), 1.2 * Double.pi / 180)
            dir = V3(Float(Double(sunDir.x) / h * cos(alt)), Float(sin(alt)), Float(Double(sunDir.z) / h * cos(alt)))
        } else {
            dir = nightDir
            if !moonUp { direct *= 0.6 }
        }
        let glow: Float = sun ? direct * (1 - smooth(4, 7, altDeg)) : 0
        let sunUp: Float = (altDeg > 0 && direct > 0 && stars < 1) ? 1 : 0
        return Mix(lit: m(a.lit, b.lit), shade: m(a.shade, b.shade), rock: m(a.rock, b.rock), rockS: m(a.rockS, b.rockS), zen: m(a.zen, b.zen), hor: m(a.hor, b.hor),
                   band: band, bandOn: bandOn, direct: direct, stars: stars, dir: dir, glow: glow, sunUp: sunUp)
    }

    static func smooth(_ e0: Float, _ e1: Float, _ x: Float) -> Float { let t = min(max((x - e0) / (e1 - e0), 0), 1); return t * t * (3 - 2 * t) }

    /// The cast shadow, smoothed once with a 3 by 3 (1 2 1) kernel so its edge is not stepped (the handoff, section 3).
    public static func soften(_ s: [Float], nx: Int, ny: Int) -> [Float] {
        var o = s
        guard nx > 2, ny > 2 else { return o }
        for r in 1..<(ny - 1) { for c in 1..<(nx - 1) {
            var a: Float = 0
            for j in -1...1 { for i in -1...1 { a += s[(r + j) * nx + c + i] * ((i != 0 && j != 0) ? 1 : ((i != 0 || j != 0) ? 2 : 4)) } }
            o[r * nx + c] = a / 16
        } }
        return o
    }
}
