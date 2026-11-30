import Foundation

/// Part 3 of the redesign (design/handoff/2026-11-23-redesign-people): the rules behind the people screens, apart from how
/// they are drawn. As Android's `PeopleRules`; the cases are in `tools/fixtures/people-rules.json`, read by both suites.
public enum PeopleRules {
    /// A person's circle: one of seven, by the user id, the same person the same colour on every screen (sRGB 0xRRGGBB).
    public static let colors: [UInt32] = [0x7A5AE0, 0x1F7A7A, 0xB34A33, 0x3B6FB8, 0x8A6420, 0x5C7A3A, 0x6A5A8C]
    /// A group's circle, in "my groups".
    public static let groupColor: UInt32 = 0x5A6A7A

    /// The colour's index: the id's UTF-16 code units summed, modulo 7 (not a hash, so every platform reaches the same one).
    public static func colorIndex(_ userId: String) -> Int { userId.utf16.reduce(0) { $0 + Int($1) } % 7 }
    public static func color(_ userId: String) -> UInt32 { colors[colorIndex(userId)] }

    /// The first letter of a name, upper-cased where the script has cases; "?" for an empty name.
    public static func initial(_ name: String?) -> String {
        let n = (name ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard let c = n.first else { return "?" }
        return String(c).uppercased()
    }

    /// What "me" opens: an account (R09), a guest in a group (R10), or nobody yet (R10 without the box).
    public enum MeKind: String, Sendable { case account, guest, nobody }

    public static func meKind(_ me: Me?, groups: Int) -> MeKind {
        if me?.registered == true { return .account }
        if me != nil && groups > 0 { return .guest }
        return .nobody
    }

    /// The tab the group opens on: before the trip the flights, during it the meetups, after it the scores.
    public static func openingTab(start: Day?, end: Day?, today: Day) -> String {
        guard let start else { return "meetups" }
        if today < start { return "flights" }
        if let end, today > end { return "scores" }
        return "meetups"
    }

    /// One top for every tab, so the sheet never jumps when the tab or the group arrives (points under the screen's top).
    public static let sheetTop: Double = 254

    /// The meetups still on the list: one more than an hour past leaves it; the soonest first.
    public static func upcoming(_ meetups: [GroupMeetup], now: Date) -> [GroupMeetup] {
        meetups.filter { now.timeIntervalSince($0.at) <= 3600 }.sorted { $0.at < $1.at }
    }

    /// The table's places (rows come sorted): a tie shares the place, and the next one skips (1, 2, 2, 4).
    public static func places(_ bests: [Int]) -> [Int] {
        var out: [Int] = []
        for (i, b) in bests.enumerated() { out.append(i > 0 && bests[i - 1] == b ? out[i - 1] : i + 1) }
        return out
    }

    /// At most six circles, and "+N" for the rest (R02).
    public static func circles(_ n: Int) -> (shown: Int, more: Int) { (min(n, 6), max(n - 6, 0)) }

    /// What the six boxes keep from typed or pasted text: a whole link's code or token, else the letters.
    public static func codeFrom(_ text: String) -> String { InviteCode.fromLink(text) ?? InviteCode.clean(text) }
}
