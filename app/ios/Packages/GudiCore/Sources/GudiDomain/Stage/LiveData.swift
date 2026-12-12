import Foundation

/// The designer's constants for the live model (`peak-live.json`, Android's `LiveData`): the world box of the textures, the
/// opening camera, the haze and the far horizon's strip. The seven light keys are `LiveLight.keys`.
public struct LiveData: Sendable, Equatable {
    public let x0: Float, x1: Float, z0: Float, z1: Float
    public let camTx: Float, camTy: Float, camTz: Float, camDist: Float, camYawDeg: Float, camPitchDeg: Float, fovDeg: Float
    public let ripple: Float
    /// start (times the camera distance), length (times it), max
    public let haze: SIMD3<Float>
    public let valley: Float
    /// far air: at 9 km, more
    public let air: SIMD2<Float>
    public let skyTop: Float
    /// the horizon strip: low degrees, high degrees, far metres
    public let strip: SIMD3<Float>

    public static func parse(_ json: Data) throws -> LiveData {
        guard let o = try JSONSerialization.jsonObject(with: json) as? [String: Any],
              let w = o["world"] as? [String: Any], let c = o["camera"] as? [String: Any], let k = o["k"] as? [String: Any],
              let hz = k["haze"] as? [String: Any], let air = k["far_air"] as? [String: Any],
              let tex = o["tex"] as? [String: Any], let h = tex["horizon"] as? [String: Any] else { throw CocoaError(.coderReadCorrupt) }
        func f(_ d: [String: Any], _ n: String) -> Float { (d[n] as? NSNumber)?.floatValue ?? 0 }
        return LiveData(x0: f(w, "x0"), x1: f(w, "x1"), z0: f(w, "z0"), z1: f(w, "z1"),
                        camTx: f(c, "tx"), camTy: f(c, "ty"), camTz: f(c, "tz"), camDist: f(c, "dist"), camYawDeg: f(c, "yaw_deg"), camPitchDeg: f(c, "pitch_deg"), fovDeg: f(c, "fov_deg"),
                        ripple: f(k, "ripple"), haze: SIMD3(f(hz, "start_x_dist"), f(hz, "length_x_dist"), f(hz, "max")), valley: f(hz, "valley"),
                        air: SIMD2(f(air, "at_9km"), f(air, "more")), skyTop: f(k, "sky_top_deg"),
                        strip: SIMD3(f(h, "lo_deg"), f(h, "hi_deg"), f(h, "far_m")))
    }
}
