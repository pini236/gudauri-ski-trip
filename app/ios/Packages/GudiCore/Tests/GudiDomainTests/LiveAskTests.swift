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
                  LiveAsk.Group(id: "over", mine: nil, tripOver: LiveAsk.tripEnded(Day(epochDay: today.epochDay - 1), now: now)),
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

    /// The small map's crop is fixed by the run lines, fitted to the tile; a point outside it is not drawn.
    func testMiniMapCrop() throws {
        let m = try XCTUnwrap(LiveMiniMap(lines: [[(0, 0), (1000, 500)]], width: 300, height: 100, pad: 0))
        // the 1000 x 500 bounds widened to 3:1 -> 1500 x 500, centred on (500, 250)
        XCTAssertEqual(m.x0, -250, accuracy: 1e-9); XCTAssertEqual(m.x1, 1250, accuracy: 1e-9)
        XCTAssertEqual(m.y0, 0, accuracy: 1e-9); XCTAssertEqual(m.y1, 500, accuracy: 1e-9)
        let c = try XCTUnwrap(m.place(x: 500, y: 250, width: 300, height: 100))
        XCTAssertEqual(c.x, 150, accuracy: 1e-9); XCTAssertEqual(c.y, 50, accuracy: 1e-9)
        XCTAssertNil(m.place(x: 5000, y: 250, width: 300, height: 100))
        XCTAssertNil(m.place(x: 1250, y: 250, width: 300, height: 100, inset: 8))
        XCTAssertNil(LiveMiniMap(lines: [], width: 300, height: 100))
        XCTAssertFalse(m.turned)
        // a tall area (the real one is about 2.4 by 7.8 km) in a wide tile is turned: north to the right
        let t = try XCTUnwrap(LiveMiniMap(lines: [[(0, 0), (300, -1000)]], width: 300, height: 100, pad: 0))
        XCTAssertTrue(t.turned)
        let north = try XCTUnwrap(t.place(x: 150, y: -900, width: 300, height: 100))
        let south = try XCTUnwrap(t.place(x: 150, y: -100, width: 300, height: 100))
        XCTAssertGreaterThan(north.x, south.x)
    }

    // MARK: tools/fixtures/live-share.json `cards` and `card_runs` (the same cases Android's tests and tools/liveshare read)

    struct FState { var groups: [[String: Any]]; var shares: [String: (ends: Double, paused: Bool)]; var marks: [String: Double] }

    func state(_ o: [String: Any]) -> FState {
        var sh: [String: (ends: Double, paused: Bool)] = [:]
        for (k, v) in (o["shares"] as? [String: Any] ?? [:]) {
            let d = v as! [String: Any]; sh[k] = (ends: RulesFixture.num(d["ends_in_s"]), paused: d["paused"] as? Bool ?? false)
        }
        var mk: [String: Double] = [:]
        for (k, v) in (o["marks"] as? [String: Any] ?? [:]) { mk[k] = RulesFixture.num(v) }
        return FState(groups: RulesFixture.objs(o["groups"]), shares: sh, marks: mk)
    }

    func evaluate(_ st: FState) -> (groups: [String], checked: [String], also: Int) {
        let gs = st.groups.map { g -> LiveAsk.Group in
            let id = g["id"] as! String
            let mine = st.shares[id].map { LiveShareRow(userId: "me", groupId: id, consentUntil: now.addingTimeInterval($0.ends), paused: $0.paused) }
            return LiveAsk.Group(id: id, mine: mine, read: g["read"] as? Bool ?? true, tripOver: g["trip_ended"] as? Bool ?? false)
        }
        let marks: (String) -> LiveAsk.Marks = { id in .init(declined: st.marks[id].map { self.now.addingTimeInterval(-$0) }) }
        let listed = LiveAsk.groups(gs, marks: marks, now: now)
        let shown = gs.filter { listed.contains($0.id) }
        let checked = LiveAsk.initialChecked(shown, marks: marks)
        return (listed, listed.filter { checked.contains($0) }, listed.isEmpty ? 0 : LiveAsk.also(gs, now: now))
    }

    func check(_ e: [String: Any], _ got: (groups: [String], checked: [String], also: Int), _ name: String) {
        XCTAssertEqual(got.groups, e["groups"] as! [String], name)
        XCTAssertEqual(got.checked, e["checked"] as! [String], name)
        XCTAssertEqual(got.also, RulesFixture.int(e["also"]), name)
    }

    func testFixtureCards() throws {
        let f = try RulesFixture.load("live-share.json")
        for c in RulesFixture.objs(f["cards"]) { check(c["expect"] as! [String: Any], evaluate(state(c)), c["name"] as! String) }
    }

    func testFixtureCardRuns() throws {
        let f = try RulesFixture.load("live-share.json")
        for r in RulesFixture.objs(f["card_runs"]) {
            var st = state(r["start"] as! [String: Any])
            for (i, step) in RulesFixture.objs(r["steps"]).enumerated() {
                let d = step["do"] as! [String: Any]
                let shown = evaluate(st).groups
                if let press = d["press"] as? [String] {
                    let p = LiveAsk.press(listed: shown, checked: Set(press))
                    for id in p.consent { st.shares[id] = (ends: 86_400, paused: false) }
                    for id in p.decline { st.marks[id] = 0 }
                }
                if d["not_now"] as? Bool == true { for id in shown { st.marks[id] = 0 } }
                if let j = d["join"] as? String { st.groups.append(["id": j]) }
                if let t = d["time_s"] {
                    let dt = RulesFixture.num(t)
                    for k in st.marks.keys { st.marks[k]! += dt }
                    for k in st.shares.keys { st.shares[k]!.ends -= dt }
                }
                check(step["expect"] as! [String: Any], evaluate(st), "\(r["name"] as! String) step \(i)")
            }
        }
    }
}
