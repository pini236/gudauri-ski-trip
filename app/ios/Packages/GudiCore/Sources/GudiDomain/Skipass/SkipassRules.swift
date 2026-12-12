import Foundation

/// What the redesigned ski pass shows (UX pass part 3, Android's `LiveSkipass.kt`); the prices and the cheapest-ticket rule stay
/// `Prices` (shared fixture `tools/fixtures/skipass-calc.json`). Nothing here is drawn.
public enum SkipassRules {
    /// The tiles go to two weeks, the rule's own limit (Pini: 14 on both phones; the old iPhone screen's 16 is retired).
    public static let maxTiles = Prices.maxDays
    /// The ticket office, "Ski Pass Office" (OSM, medium certainty; confirm on site in January): walking directions in Apple Maps
    /// (adaptation board IP7, always installed, no query scheme).
    public static let officeLat = 42.470828
    public static let officeLon = 44.487555
    public static let officeNavURL = "https://maps.apple.com/?daddr=\(officeLat),\(officeLon)&dirflg=w"
    /// SKIPASS by Lemondo in the App Store: shown with StoreKit's own sheet ("Open" when installed, "Get" when not).
    public static let skipassAppStoreID = "6698866856"
    /// What opens when StoreKit's sheet cannot load (offline, no store): the same app's web page, handed to the system.
    public static let skipassAppStoreURL = "https://apps.apple.com/app/id\(skipassAppStoreID)"
    public static let tripFitFrom = 1
    /// The pass with its lanyard is 452 pt tall; it shrinks, top-anchored, to the room the sheet leaves, never below 45 percent.
    public static let passHeight = 452.0

    public enum Answer: Equatable, Sendable {
        /// Past `until` (or no file): "no information", no tiles.
        case noInfo
        /// More days than the rule covers.
        case tooLong
        case price(total: Int, parts: [Int])
    }

    public static func answer(_ prices: Prices?, today: Day, days: Int, child: Bool) -> Answer {
        guard let p = prices, p.valid(today) else { return .noInfo }
        guard let q = p.price(days: days, child: child) else { return .tooLong }
        return .price(total: q.total, parts: q.parts)
    }

    /// The saving against day tickets, shown only when it is positive.
    public static func saving(_ prices: Prices?, days: Int, child: Bool, total: Int) -> Int? {
        guard let daily = prices?.daily(child: child), daily * days > total else { return nil }
        return daily * days - total
    }

    /// The starting days: the trip's ski days when they are within the rule, else one day (no trip).
    public static func startDays(tripDays: Int?) -> (days: Int, fromTrip: Bool) {
        if let t = tripDays, (1...maxTiles).contains(t) { return (t, true) }
        return (1, false)
    }

    /// One tile of the row: the number of days and its price (nil prints a dash).
    public struct Tile: Equatable, Sendable { public let days: Int; public let price: Int?; public let dot: Bool }

    public static func tiles(_ prices: Prices?, child: Bool) -> [Tile] {
        (1...maxTiles).map { d in Tile(days: d, price: prices?.price(days: d, child: child)?.total, dot: d == 7 || d == 10) }
    }

    /// The pass shrinks to the room the sheet leaves; 1 until the sheet is measured.
    public static func fit(sheetHeight: Double, screenHeight: Double) -> Double {
        if sheetHeight <= 0 { return 1 }
        return min(1, max(0.45, (screenHeight - sheetHeight - 8) / passHeight))
    }

    /// The footnote under the rows: the check-the-site line after `until`, else the source and the date it was checked.
    public enum Foot: Equatable, Sendable { case checkSite, source }
    public static func foot(valid: Bool) -> Foot { valid ? .source : .checkSite }

    /// Shown under the pass for a tile's accessibility reading: nothing here, the days and the price are read by the view.
    public static func showNamedNote(days: Int) -> Bool { days >= 7 }
}
