import Foundation
import GudiData

/// A lift chosen on the mountain (L-3, decision 109; design `design/handoff/2026-12-13-selection-and-food-map/README.md`, section 1):
/// the lift twin of a chosen run. Both stages (`PictureStage`, `LiveStage`) draw it with these numbers, in screen points, and frame
/// its whole line in the free share above the sheet. Same numbers as Android's `Stage.chooseLift` (A1).
public enum LiftFocus {
    // the look (the board's `sf_boards.py`: halo, casing, line, then a ring at the bottom station and a filled top station)
    public static let haloWidth = 20.0, caseWidth = 9.0, lineWidth = 4.5
    public static let bottomRing = 7.0, topDot = 8.0, stationStroke = 3.0
    public static let haloDay: UInt32 = 0x6B3FD4, haloDayAlpha = 0.30
    public static let haloNight: UInt32 = 0xB79CFF, haloNightAlpha = 0.34
    public static let caseDay: UInt32 = 0xFFFFFF, caseNight: UInt32 = 0x0B1220
    public static let inkDay: UInt32 = 0x0E2233, inkNight: UInt32 = 0xEAF1F8
    /// Every other run and lift while a lift is chosen (Android's `setQuiet(.4f)`).
    public static let quiet = 0.4
    /// The line in the free share above the sheet (`free .54`), under the top pill (100 points).
    public static let free = 0.54, topInset = 100.0
    /// The line and the quiet come and go in 200 ms (150 ms with reduced motion).
    public static let fadeMs = 200.0, reducedFadeMs = 150.0

    /// The share of the full strength the rest of the mountain keeps when the chosen lift is `on` (0...1) in.
    public static func rest(on: Double) -> Double { 1 - (1 - quiet) * min(max(on, 0), 1) }

    /// The lift's two stations, the lower first, by the height model (the data's order is not trusted).
    public static func ends<P>(_ line: [P], elev: (P) -> Double) -> (bottom: P, top: P)? {
        guard let a = line.first, let b = line.last, line.count >= 2 else { return nil }
        return elev(a) <= elev(b) ? (a, b) : (b, a)
    }

    /// Beyond the ridge (Kobi, Truso; the Kobi run): the picture stage has no face for it, so it hands over to the live model.
    public static func beyondRidge(lat: Double) -> Bool { lat > RunsAndLifts.kobiLat }
}
