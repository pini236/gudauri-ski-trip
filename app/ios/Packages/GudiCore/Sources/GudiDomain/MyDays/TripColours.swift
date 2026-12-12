import Foundation

/// The trip's colours, one a day, in its order (board L12: blue, violet, burning pink; at night lighter, the last to white),
/// and which recorded days are the trip. Port of the pure parts of Android `DayList.kt`; values in
/// `tools/fixtures/trip-colours.json`.
public enum TripColours {
    public static let dayAnchors: [UInt32] = [0x2F7BFF, 0x8A4FE0, 0xE0246E]
    public static let nightAnchors: [UInt32] = [0x6CB4FF, 0xB99CFF, 0xFFF2FA]

    /// The board draws three days; more are spread evenly between the same anchors, so the first is blue and the last pink.
    public static func rgb(_ n: Int, anchors: [UInt32]) -> [UInt32] {
        (0..<max(n, 0)).map { k -> UInt32 in
            if n == 1 { return anchors[0] }
            let f = Float(k) / Float(n - 1) * Float(anchors.count - 1)
            let i = min(Int(f), anchors.count - 2)
            let t = f - Float(i)
            func ch(_ c: UInt32, _ s: UInt32) -> Float { Float((c >> s) & 0xFF) }
            func mix(_ s: UInt32) -> UInt32 {
                let v = ch(anchors[i], s) + (ch(anchors[i + 1], s) - ch(anchors[i], s)) * t
                return UInt32((v + 0.5).rounded(.down))
            }
            return (mix(16) << 16) | (mix(8) << 8) | mix(0)
        }
    }

    public static func colours(_ n: Int, night: Bool) -> [UInt32] { rgb(n, anchors: night ? nightAnchors : dayAnchors) }

    /// A recorded day for the trip filter: its ski date (`yyyy-MM-dd`) and whether it has a summary (a cut day has none).
    public struct Listed: Equatable, Sendable {
        public var date: String, hasSummary: Bool
        public init(date: String, hasSummary: Bool) { self.date = date; self.hasSummary = hasSummary }
    }

    /// The recorded days inside the trip's ski days (`trip` is the first and last date, inclusive); a cut day is not the trip.
    /// ISO dates compare as text. Without a trip: none.
    public static func tripDays(_ days: [Listed], trip: ClosedRange<String>?) -> [Listed] {
        guard let trip else { return [] }
        return days.filter { trip.contains($0.date) && $0.hasSummary }
    }
}
