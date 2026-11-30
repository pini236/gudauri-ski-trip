import Foundation

/// The picture stage's colours (A-015; Android's `redesign/PeakScreen.kt`, `peak-poc.json` "pal" and "slope"): the run
/// colours by day and night, the white case (dark at night), the lift wire, the glow of lit runs at night. Checked in the
/// tests against Android's own file. Pure: no UIKit, no SwiftUI.
public enum StagePalette {
    public struct RGB: Sendable, Equatable {
        public let r: Double, g: Double, b: Double
        public init(hex: UInt32) { r = Double((hex >> 16) & 255) / 255; g = Double((hex >> 8) & 255) / 255; b = Double(hex & 255) / 255 }
    }
    public struct Colors: Sendable {
        public let green: RGB, blue: RGB, red: RGB, black: RGB, casing: RGB, wire: RGB, station: RGB, shadow: RGB
        public func run(_ color: String) -> RGB {
            switch color { case "green": return green; case "blue": return blue; case "red": return red; default: return black }
        }
    }
    public static let day = Colors(green: .init(hex: 0x178A4A), blue: .init(hex: 0x1B6FDB), red: .init(hex: 0xD8362C), black: .init(hex: 0x14171B),
                                casing: .init(hex: 0xFFFFFF), wire: .init(hex: 0x22303F), station: .init(hex: 0xFFFFFF), shadow: .init(hex: 0x1B2E55))
    public static let night = Colors(green: .init(hex: 0x4FD893), blue: .init(hex: 0x6CB4FF), red: .init(hex: 0xFF776A), black: .init(hex: 0xEEF2F6),
                                  casing: .init(hex: 0x081020), wire: .init(hex: 0xC9D5E2), station: .init(hex: 0x0A1120), shadow: .init(hex: 0x000510))
    public static func set(night n: Bool) -> Colors { n ? night : day }
    /// The glow of a lit run at night: a wide faint line under a narrower stronger one (widths and opacities in picture points).
    public static let glowWide = (color: RGB(hex: 0xFFD08A), width: 16.0, opacity: 0.2)
    public static let glowNarrow = (color: RGB(hex: 0xFFE2B0), width: 8.0, opacity: 0.3)
    /// The sky's colour while a picture loads or when it does not.
    public static let sky = RGB(hex: 0x9DB6D8)
    /// The chosen run (only highlighted in I2a-1): a white case under a line of its colour, in picture points.
    public static let chosenCase = 6.0, chosenLine = 3.6

    /// Widths in picture points (A-016): the case of a named run 4.6, its line 2.7; an unnamed run or ski-way 1.5, dotted "1 5".
    public static func caseWidth(zr: Double) -> Double { 4.6 * zr }
    public static func lineWidth(named: Bool, zr: Double) -> Double { (named ? 2.7 : 1.5) * zr }
    public static let caseOpacity = 0.92
    /// Lifts (A-017): the cable 1 wide, a station 6.8 x 5 with a corner of 1.4 and an outline of 1.2, at each end of the cable.
    public static let wireWidth = 1.0, stationW = 6.8, stationH = 5.0, stationCorner = 1.4, stationOutline = 1.2
    public static let dots = (on: 1.0, off: 5.0)
}
