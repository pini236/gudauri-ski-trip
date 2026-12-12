import Foundation

/// Putting the day on the painted mountain (Android `redesign/OnMountain`): site metres to the picture's points, and where the
/// picture sits in a card. Pure, no UIKit. `elev` is the height model's metres.
public enum OnMountain {
    /// `xy` pairs in site metres to picture points, `up` metres over the ground; NaN where the picture does not reach.
    public static func project(_ v: PeakContract.View, elev: (Double, Double) -> Double?, xy: [Float], up: Double) -> [Float] {
        var out = [Float](repeating: .nan, count: xy.count)
        for i in 0..<(xy.count / 2) {
            let x = Double(xy[i * 2]), y = Double(xy[i * 2 + 1])
            guard let e = elev(x, y) else { continue }
            let p = v.project(x: x, y: y, z: e + up)
            if p.x >= 0, p.x <= Double(v.width), p.y >= 0, p.y <= Double(v.height) {
                out[i * 2] = Float(p.x); out[i * 2 + 1] = Float(p.y)
            }
        }
        return out
    }

    /// The picture's scale and offset `(k, ox, oy)` for a card `w` by `h`: it covers the card, comes as near as the projected
    /// day allows (at most `maxZoom` times the covering scale), and centres the day in the card's top `area`.
    public static func place(vw: Float, vh: Float, projected: [[Float]], w: Float, h: Float, pad: Float, area: Float, maxZoom: Float = 2.6) -> (k: Float, ox: Float, oy: Float) {
        var a0 = Float.greatestFiniteMagnitude, a1 = -Float.greatestFiniteMagnitude
        var b0 = Float.greatestFiniteMagnitude, b1 = -Float.greatestFiniteMagnitude
        for l in projected { for i in 0..<(l.count / 2) {
            let x = l[i * 2], y = l[i * 2 + 1]
            if x.isNaN || y.isNaN { continue }
            a0 = min(a0, x); a1 = max(a1, x); b0 = min(b0, y); b1 = max(b1, y)
        } }
        let cover = max(w / vw, h / vh)
        if a0 > a1 { return (cover, (w - vw * cover) / 2, (h - vh * cover) / 2) }
        let k = min(max(min((w - pad * 2) / max(a1 - a0, 1), (area - pad * 2) / max(b1 - b0, 1)), cover), cover * maxZoom)
        func clamp(_ v: Float, _ lo: Float, _ hi: Float) -> Float { min(max(v, lo), hi) }
        let ox = clamp(w / 2 - (a0 + a1) / 2 * k, min(w - vw * k, 0), 0)
        let oy = clamp(area / 2 - (b0 + b1) / 2 * k, min(h - vh * k, 0), 0)
        return (k, ox, oy)
    }
}
