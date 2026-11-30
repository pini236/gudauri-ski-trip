import Foundation
import GudiData

/// Which picture of the painted mountain to show (the handoff's rule, the architect's condition: by the sun, not the
/// clock; Android's `redesign/PeakLight.kt`). The sun over Gudauri now: from 1 degree up, the nearest of the day pictures
/// by height and direction together; from 1 down to 9 degrees under the horizon, the blue hour; lower, night. The day and
/// night switch: day is the morning picture, night is night. Values in `tools/fixtures/peak-light.json`, read by both suites.
public enum PeakLight {
    public struct Light: Sendable, Equatable {
        public let name: String
        public let alt: Double, az: Double
        public let night: Bool
        public init(name: String, alt: Double, az: Double, night: Bool) { self.name = name; self.alt = alt; self.az = az; self.night = night }
    }

    /// The lights of a view's pictures, as `peak.json` lists them (`light`, `alt`, `az`, `night`).
    public static func lights(_ v: PeakContract.View) -> [Light] {
        v.images.map { Light(name: $0.light, alt: $0.alt, az: $0.az, night: $0.night) }
    }

    /// The picture for a sun at `alt` / `az` (degrees). Pure.
    public static func pick(_ lights: [Light], altDeg alt: Double, azDeg az: Double, mode: DayNight.Mode) -> Light {
        func by(_ n: String) -> Light { lights.first { $0.name == n }! }
        switch mode {
        case .day: return by("morning")
        case .night: return by("night")
        case .auto:
            if alt >= 1 {
                var best: Light?, bd = Double.infinity
                for l in lights where !l.night {
                    var da = abs(az - l.az); if da > 180 { da = 360 - da }
                    let d = hypot(alt - l.alt, da)
                    if d < bd { bd = d; best = l }
                }
                return best!
            }
            return alt >= -9 ? by("blue") : by("night")
        }
    }

    /// The same for a moment: the sun over Gudauri then.
    public static func pick(_ lights: [Light], epochMs: Int64, mode: DayNight.Mode) -> Light {
        let p = Sun.position(epochMs)
        return pick(lights, altDeg: p.alt * 180 / .pi, azDeg: p.az * 180 / .pi, mode: mode)
    }
}
