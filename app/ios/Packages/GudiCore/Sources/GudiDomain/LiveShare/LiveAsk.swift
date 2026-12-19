import Foundation

/// The consent card for one group or many (round 3, `GL22` to `GL26`; docs/ARCHITECTURE.md, the 17.12 verdicts on one card
/// for several groups and on pre-checked rows). Pure rules, no network: which groups the card lists, which rows start
/// checked, what the main button says and whether it is live, and what the press sends.
///
/// - **Nothing is sent before the press** (condition 3): opening, unchecking, re-checking and "not now" only change local
///   state; the press gives one `live_share_consent` per checked group. An unchecked group is declined on the phone only
///   (the server has no decline action: declining is no call, server/CONTRACT.md "Live location").
/// - **"Not now" records nothing on the server** (condition 5): a mark on the phone keeps the card away for that trip.
/// - **A declined group is never shown checked on a later card** (no-go 6).
public enum LiveAsk {
    /// One group the card could ask about.
    public struct Group: Sendable, Equatable {
        public var id: String
        /// My share there; nil = none.
        public var mine: LiveShareRow?
        /// The group's shares were read (never guess from an unread group).
        public var read: Bool
        /// The group's trip is over (`tripEnded(endsOn, now:)`).
        public var tripOver: Bool
        public init(id: String, mine: LiveShareRow?, read: Bool = true, tripOver: Bool = false) {
            self.id = id; self.mine = mine; self.read = read; self.tripOver = tripOver
        }
    }

    /// What the phone remembers per group: when "not now" was said, and when the group was left unchecked at a press.
    public struct Marks: Sendable, Equatable {
        public var notNow: Date?
        public var declined: Date?
        public init(notNow: Date? = nil, declined: Date? = nil) { self.notNow = notNow; self.declined = declined }
    }

    /// The trip ended: the day after `endsOn`, 00:00 UTC (as the server's consent end and Android's `tripEnded`).
    public static func tripEnded(_ endsOn: Day?, now: Date) -> Bool {
        guard let e = endsOn else { return false }
        return now >= Date(timeIntervalSince1970: Double(e.epochDay + 1) * 86_400)
    }

    /// A mark still holds for a group: there is no share (said during this trip), or it was said after the consent ended
    /// (a consent that ended after the mark asks again: nothing carries to the next trip).
    static func holds(_ mark: Date?, mine: LiveShareRow?) -> Bool {
        guard let mark else { return false }
        guard let until = mine?.consentUntil else { return true }
        return mark >= until
    }

    /// The card is due for a group: read, the trip not over, no share or its consent ended, and no "not now" or decline
    /// that still holds.
    public static func due(_ g: Group, marks: Marks, now: Date) -> Bool {
        guard g.read, !g.tripOver else { return false }
        if let m = g.mine, m.state(now) != .consent_ended { return false }
        return !holds(marks.notNow, mine: g.mine) && !holds(marks.declined, mine: g.mine)
    }

    /// Every due group, in the given order: ONE card lists them all (four groups: one card, not four).
    public static func groups(_ gs: [Group], marks: (String) -> Marks, now: Date) -> [String] {
        gs.filter { due($0, marks: marks($0.id), now: now) }.map(\.id)
    }

    /// A later card's line (`GL26`): how many of my groups already share (an active share of mine).
    public static func also(_ gs: [Group], now: Date) -> Int { gs.filter { $0.mine?.state(now) == .active }.count }

    /// The rows checked when the card opens: every listed group (Pini's A), except one declined at an earlier press that
    /// still holds (no-go 6). A group the person asked for by hand (its switch in the sharing sheet) starts checked.
    public static func initialChecked(_ listed: [Group], marks: (String) -> Marks, asked: String? = nil) -> Set<String> {
        Set(listed.filter { $0.id == asked || !holds(marks($0.id).declined, mine: $0.mine) }.map(\.id))
    }

    /// The main button (condition 1): it names the action and the scope and follows the count; dead at zero.
    public enum Label: Sendable, Equatable {
        /// `לשתף מיקום` (zero checked: disabled; or a card for one group: live).
        case plain
        /// `לשתף מיקום עם {n} קבוצות` (one: `... עם קבוצה אחת`).
        case count(Int)
    }

    public static func label(listed: Int, checked: Int) -> (label: Label, enabled: Bool) {
        if checked == 0 { return (.plain, false) }
        if listed == 1 { return (.plain, true) }
        return (.count(checked), true)
    }

    /// What the press sends: one consent per still-checked group (in the listed order); the unchecked are declined on the
    /// phone only (no call).
    public static func press(listed: [String], checked: Set<String>) -> (consent: [String], decline: [String]) {
        (listed.filter { checked.contains($0) }, listed.filter { !checked.contains($0) })
    }

    /// After a press with failures (`GL25`): "try again" sends only the failed ids, still in order.
    public static func retry(listed: [String], failed: Set<String>) -> [String] { listed.filter { failed.contains($0) } }

    /// The sharing sheet's switch (`GL27`): what turning a group's switch on or off does. Never a silent consent.
    public enum Switch: Sendable, Equatable {
        case pause, resume
        /// Never agreed, declined or ended: that group's own card.
        case card
        case none
    }

    public static func switchAction(mine: LiveShareRow?, on: Bool, now: Date) -> Switch {
        let s = mine?.state(now)
        if on {
            switch s {
            case .paused: return .resume
            case .active: return .none
            default: return .card
            }
        }
        return s == .active ? .pause : .none
    }

    /// The switch's position: on only while the share is active.
    public static func switchOn(mine: LiveShareRow?, now: Date) -> Bool { mine?.state(now) == .active }
}
