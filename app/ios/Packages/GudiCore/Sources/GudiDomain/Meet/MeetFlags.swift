import Foundation

/// The meeting point's flag on the mountain (design/handoff/2026-11-21-redesign-around, section 5; as Android's `MeetFlags`):
/// from the meetups of all my groups, which ones show a flag now. A meetup shows when its day, in the resort's time zone
/// (UTC+4, never the phone's), is today there, and now is no more than an hour after its time; one flag per station (of
/// several, the nearest in time); a station that is not known gets none. Cases: `tools/fixtures/meet-flag.json`.
public enum MeetFlags {
    public struct In: Sendable, Equatable {
        public var id, group, station: String
        public var at: Date
        public init(id: String, group: String, station: String, at: Date) { self.id = id; self.group = group; self.station = station; self.at = at }
    }

    private static func day(_ d: Date) -> Int { Int(((d.timeIntervalSince1970 + Double(Meet.gudauriOffsetS)) / 86_400).rounded(.down)) }

    public static func pick(_ meetups: [In], now: Date, known: Set<String>) -> [In] {
        let today = day(now)
        var best: [String: In] = [:]
        for m in meetups where known.contains(m.station) && day(m.at) == today && now <= m.at.addingTimeInterval(3600) {
            if let b = best[m.station], abs(b.at.timeIntervalSince(now)) <= abs(m.at.timeIntervalSince(now)) { continue }
            best[m.station] = m
        }
        return best.values.sorted { $0.station < $1.station }
    }

    /// The "+ meetup" pill on the menu's group tile: only with a group, and for a registered or joined member (not a guest with none).
    public static func showsNewMeetupPill(groups: Int) -> Bool { groups > 0 }
}
