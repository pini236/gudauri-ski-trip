import Foundation

/// UX part 7, far from the mountain (NM1 to NM3): no dot is ever drawn outside the model and the camera never follows a
/// point outside it; the app says how far Gudauri is and in which direction. A port of Android's `FarRules` (redesign/Far.kt).
/// Nothing here leaves the phone or is kept.
public enum FarRules {
    /// The resort's centre: the Goodaura lift's bottom station (site/data/runs-and-lifts.json, its first point).
    public static let lat = 42.471146, lon = 44.492189
    private static let earthKm = 6371.0088

    /// Great-circle distance in km from (`lat`, `lon`) to the resort's centre.
    public static func km(lat: Double, lon: Double) -> Double {
        let p1 = lat * .pi / 180, p2 = Self.lat * .pi / 180
        let dp = p2 - p1, dl = (Self.lon - lon) * .pi / 180
        let a = sin(dp / 2) * sin(dp / 2) + cos(p1) * cos(p2) * sin(dl / 2) * sin(dl / 2)
        return 2 * earthKm * asin(sqrt(min(max(a, 0), 1)))
    }

    /// The initial bearing toward the resort, degrees clockwise from north, 0 to 360.
    public static func bearing(lat: Double, lon: Double) -> Double {
        let p1 = lat * .pi / 180, p2 = Self.lat * .pi / 180, dl = (Self.lon - lon) * .pi / 180
        let y = sin(dl) * cos(p2), x = cos(p1) * sin(p2) - sin(p1) * cos(p2) * cos(dl)
        return (atan2(y, x) * 180 / .pi + 360).truncatingRemainder(dividingBy: 360)
    }

    /// The arrow's turn on the screen: toward the resort relative to where the phone points, or to north (up) with no compass.
    public static func arrow(bearing: Double, heading: Double?) -> Double {
        let d = (bearing - (heading ?? 0)).truncatingRemainder(dividingBy: 360)
        return (d + 360).truncatingRemainder(dividingBy: 360)
    }

    /// Under 10 km one decimal ("3.2"), from 10 whole with the language's thousands separator ("1,430").
    public static func formatKm(_ km: Double, locale: Locale) -> String {
        let f = NumberFormatter()
        f.locale = locale
        f.numberStyle = .decimal
        f.usesGroupingSeparator = true
        if km < 10 { f.minimumFractionDigits = 1; f.maximumFractionDigits = 1; return f.string(from: NSNumber(value: km)) ?? "" }
        f.minimumFractionDigits = 0; f.maximumFractionDigits = 0
        return f.string(from: NSNumber(value: (km + 0.5).rounded(.down))) ?? ""
    }

    /// The card stays this long (ms) unless a touch closes it sooner.
    public static let cardMs = 6000
}
