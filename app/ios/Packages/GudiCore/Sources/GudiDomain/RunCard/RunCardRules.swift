import Foundation

/// The run card's profile (design/handoff/2026-11-27-redesign-run-card): slope classes, stretches, the steepest pin, ticks.
/// A port of Android's redesign/RunCardRules.kt; the shared cases are in tools/fixtures/run-card.json.
public enum RunCardRules {
    /// The approved slope thresholds: up to 15 degrees 0, to 25 1, to 30 2, above 3.
    public static func slopeClass(_ deg: Double) -> Int {
        if deg <= 15 { return 0 }
        if deg <= 25 { return 1 }
        if deg <= 30 { return 2 }
        return 3
    }

    /// A stretch of the profile: points `from`...`to` (inclusive) of one slope class.
    public struct Seg: Sendable, Equatable { public let from: Int, to: Int, cls: Int }

    /// Consecutive points of one class joined into stretches; neighbours share their end point so the line has no gaps.
    /// `angles` is the slope (`RunPoint.a`) of each point.
    public static func segments(angles: [Double]) -> [Seg] {
        if angles.count < 2 { return [] }
        var out: [Seg] = []
        var start = 0
        var cls = slopeClass(angles[1])
        for i in 1..<angles.count {
            let c = slopeClass(angles[i])
            if c != cls { out.append(Seg(from: start, to: i - 1, cls: cls)); start = i - 1; cls = c }
        }
        out.append(Seg(from: start, to: angles.count - 1, cls: cls))
        return out
    }

    public static func segments(_ points: [RunPoint]) -> [Seg] { segments(angles: points.map(\.a)) }

    /// The steepest point (by the 40 m slope of each point; the first of equals), or -1 for no points.
    public static func steepestAt(angles: [Double]) -> Int {
        if angles.isEmpty { return -1 }
        var best = 0
        for i in angles.indices where angles[i] > angles[best] { best = i }
        return best
    }

    public static func steepestAt(_ points: [RunPoint]) -> Int { steepestAt(angles: points.map(\.a)) }

    /// Distances (metres from the top) of a baseline tick every `every` metres, none at the two ends.
    public static func ticks(length: Double, every: Double = 500) -> [Double] {
        var out: [Double] = []
        var d = every
        while d < length - 1 { out.append(d); d += every }
        return out
    }

    /// At most `max` video frames in the foot row.
    public static func frames(videos: Int, max m: Int = 3) -> Int { min(max(videos, 0), m) }

    /// The open card's tallest height: 112 from the top, 44 from the bottom and 38 for the dots under it, never under 320.
    public static func openMaxHeight(screen: Double) -> Double { max(screen - 112 - 44 - 38, 320) }

    /// What one conditions card says (RK2): the temperature, and the wind when there is one; nil is "no data", never a guess.
    public static func conditionLines(temp: Int?, wind: Int?) -> (temp: Int?, wind: Int?) { (temp, wind) }

    /// The foot row shows when there is a video or a forecast.
    public static func footRow(videos: Int, hasForecast: Bool) -> Bool { videos > 0 || hasForecast }
}

/// The runs button's picture geometry (Android's RunsCrop; tools/fixtures/runs-crop.json): the crop on the peak, and the
/// window covering it. All integers in pixels, as `[x, y, width, height]`.
public enum RunsCrop {
    /// the hero picture is cropped 264 by 96 points around the peak, centre (128, 172) (end on the left) or (262, 176) (end on the right)
    static let w: Float = 264
    static let h: Float = 96

    private static func round(_ x: Float) -> Int { Int((x + 0.5).rounded(.down)) }
    private static func clamp(_ v: Int, _ lo: Int, _ hi: Int) -> Int { min(max(v, lo), hi) }

    /// The crop's x, y, width and height in the picture of `fullW` by `fullH` pixels, whose view is `viewW` points wide.
    public static func rect(fullW: Int, fullH: Int, viewW: Float, endOnLeft: Bool) -> [Int] {
        let k = Float(fullW) / viewW
        let rw = clamp(round(w * k), 1, fullW), rh = clamp(round(h * k), 1, fullH)
        let cx = (endOnLeft ? 128 : 262) * k, cy = (endOnLeft ? 172 : 176) * k
        return [clamp(round(cx - Float(rw) / 2), 0, fullW - rw), clamp(round(cy - Float(rh) / 2), 0, fullH - rh), rw, rh]
    }

    /// The part of a picture `imgW` by `imgH` that covers a window of `aspect` (width over height), centred: x, y, width, height.
    public static func cover(imgW: Int, imgH: Int, aspect: Float) -> [Int] {
        var sw = imgW
        var sh = round(Float(sw) / aspect)
        if sh > imgH { sh = imgH; sw = round(Float(sh) * aspect) }
        return [(imgW - sw) / 2, (imgH - sh) / 2, sw, sh]
    }
}

/// The packaged thumbs of the runs button (tools/build-runs-thumbs.py): one per light and end, 264 by 96 pixels, cut with the
/// same numbers as `RunsCrop.rect`. The file is named by the light key and the end the picture sits at.
public enum RunsThumbs {
    /// The seven lights, as the hero pictures name them.
    public static let lights = ["dawn", "morning", "noon", "after", "sunset", "blue", "night"]

    /// `runs-<light>-l.webp` when the picture sits at the left end (Hebrew), `-r` at the right; nil for a light with no thumb.
    public static func file(light: String, endOnLeft: Bool) -> String? {
        lights.contains(light) ? "runs-\(light)-\(endOnLeft ? "l" : "r").webp" : nil
    }
}
