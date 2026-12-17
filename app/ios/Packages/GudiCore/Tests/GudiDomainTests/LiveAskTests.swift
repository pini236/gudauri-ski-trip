import XCTest
@testable import GudiDomain

/// The round 3 consent card (no-go lines 1, 3, 5, 6 of docs/handoff/2026-12-17-group-location-card-3/BUILD-BRIEF.md):
/// one card for every due group, every row checked on open, the button follows the count and is dead at zero, the press
/// sends only consents, "not now" and a declined row send nothing and are never re-asked (or re-checked) this trip.
final class LiveAskTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    func row(_ g: String, endsIn: Double, paused: Bool = false) -> LiveShareRow {
        LiveShareRow(userId: "me", groupId: g, consentUntil: now.addingTimeInterval(endsIn), paused: paused)
    }

    func testFourDueGroupsGiveOneCardWithAllChecked() {
        let gs = ["a", "b", "c", "d"].map { LiveAsk.Group(id: $0, mine: nil) }
        let listed = LiveAsk.groups(gs, marks: { _ in .init() }, now: now)
        XCTAssertEqual(listed, ["a", "b", "c", "d"])
        XCTAssertEqual(LiveAsk.initialChecked(gs, marks: { _ in .init() }), ["a", "b", "c", "d"])
    }

    func testNotDueWhenActivePausedUnreadOrTripOver() {
        let today = Day(epochDay: Int(now.timeIntervalSince1970 / 86_400))
        let gs = [LiveAsk.Group(id: "active", mine: row("active", endsIn: 3600)),
                  LiveAsk.Group(id: "paused", mine: row("paused", endsIn: 3600, paused: true)),
                  LiveAsk.Group(id: "unread", mine: nil, read: false),
                  LiveAsk.Group(id: "over", mine: nil, endsOn: Day(epochDay: today.epochDay - 1)),
                  LiveAsk.Group(id: "ended", mine: row("ended", endsIn: -60))]
        XCTAssertEqual(LiveAsk.groups(gs, marks: { _ in .init() }, now: now), ["ended"])
    }

    func testButtonLabelFollowsTheCountAndIsDeadAtZero() {
        XCTAssertEqual(LiveAsk.label(listed: 4, checked: 4).label, .count(4))
        XCTAssertEqual(LiveAsk.label(listed: 4, checked: 1).label, .count(1))
        XCTAssertTrue(LiveAsk.label(listed: 4, checked: 1).enabled)
        XCTAssertEqual(LiveAsk.label(listed: 4, checked: 0).label, .plain)
        XCTAssertFalse(LiveAsk.label(listed: 4, checked: 0).enabled)
        XCTAssertEqual(LiveAsk.label(listed: 1, checked: 1).label, .plain)
        XCTAssertTrue(LiveAsk.label(listed: 1, checked: 1).enabled)
        XCTAssertFalse(LiveAsk.label(listed: 1, checked: 0).enabled)
    }

    func testPressSendsOnlyTheChecked() {
        let p = LiveAsk.press(listed: ["a", "b", "c"], checked: ["a", "c"])
        XCTAssertEqual(p.consent, ["a", "c"])
        XCTAssertEqual(p.decline, ["b"])
        XCTAssertEqual(LiveAsk.retry(listed: ["a", "b", "c"], failed: ["c", "a"]), ["a", "c"])
    }

    func testNotNowKeepsTheCardAwayThisTripOnly() {
        let g = LiveAsk.Group(id: "a", mine: nil)
        XCTAssertFalse(LiveAsk.due(g, marks: .init(notNow: now), now: now))
        // a consent that ended after the "not now" asks again (next trip)
        let ended = LiveAsk.Group(id: "a", mine: row("a", endsIn: -60))
        XCTAssertTrue(LiveAsk.due(ended, marks: .init(notNow: now.addingTimeInterval(-86_400)), now: now))
        XCTAssertFalse(LiveAsk.due(ended, marks: .init(notNow: now), now: now))
    }

    /// Two cards in a row: B left unchecked at the first press; a later card (a new group joined) never lists B, and a card
    /// that does list B (asked for another group) never shows it checked.
    func testDeclinedIsNeverCheckedOnALaterCard() {
        var marks: [String: LiveAsk.Marks] = [:]
        let first = ["a", "b"].map { LiveAsk.Group(id: $0, mine: nil) }
        let p = LiveAsk.press(listed: LiveAsk.groups(first, marks: { marks[$0] ?? .init() }, now: now), checked: ["a"])
        for d in p.decline { marks[d] = .init(declined: now) }
        let second = [LiveAsk.Group(id: "a", mine: row("a", endsIn: 3600)), LiveAsk.Group(id: "b", mine: nil), LiveAsk.Group(id: "c", mine: nil)]
        XCTAssertEqual(LiveAsk.groups(second, marks: { marks[$0] ?? .init() }, now: now), ["c"])
        let both = [LiveAsk.Group(id: "b", mine: nil), LiveAsk.Group(id: "c", mine: nil)]
        XCTAssertEqual(LiveAsk.initialChecked(both, marks: { marks[$0] ?? .init() }), ["c"])
        // switched on by hand in the sharing sheet: that group's own card, checked
        XCTAssertEqual(LiveAsk.initialChecked([both[0]], marks: { marks[$0] ?? .init() }, asked: "b"), ["b"])
    }

    func testSwitchNeverConsentsSilently() {
        XCTAssertEqual(LiveAsk.switchAction(mine: nil, on: true, now: now), .card)
        XCTAssertEqual(LiveAsk.switchAction(mine: row("a", endsIn: -1), on: true, now: now), .card)
        XCTAssertEqual(LiveAsk.switchAction(mine: row("a", endsIn: 60, paused: true), on: true, now: now), .resume)
        XCTAssertEqual(LiveAsk.switchAction(mine: row("a", endsIn: 60), on: false, now: now), .pause)
        XCTAssertEqual(LiveAsk.switchAction(mine: nil, on: false, now: now), .none)
        XCTAssertTrue(LiveAsk.switchOn(mine: row("a", endsIn: 60), now: now))
        XCTAssertFalse(LiveAsk.switchOn(mine: row("a", endsIn: 60, paused: true), now: now))
    }
}
