import XCTest
@testable import GudiDomain

/// Push to a group admin (M-16, canvas page `push`): the count, the tile line, the opening tab, the ask moment, the token's
/// life with a fake client, and the payload.
final class PushRulesTests: XCTestCase {
    private typealias P = PushRules.GroupPending

    func testPendingForAdminCountsOnlyGroupsIRun() {
        XCTAssertEqual(PushRules.pendingForAdmin([]), 0)
        XCTAssertEqual(PushRules.pendingForAdmin([P(groupId: "a", admin: true, pending: 2)]), 2)
        // a member's group never counts, two groups I run add up (PU13: the sum over the groups the person runs)
        XCTAssertEqual(PushRules.pendingForAdmin([P(groupId: "a", admin: true, pending: 2), P(groupId: "b", admin: false, pending: 5),
                                                  P(groupId: "c", admin: true, pending: 1)]), 3)
        XCTAssertEqual(PushRules.pendingForAdmin([P(groupId: "a", admin: true, pending: -1)]), 0)
    }

    func testPendingClearCases() {
        // PU14: I decided the last one, another admin did, the requester cancelled, or I am no longer an admin
        var g = [P(groupId: "a", admin: true, pending: 1)]
        g[0].pending = 0
        XCTAssertEqual(PushRules.pendingForAdmin(g), 0)
        g = [P(groupId: "a", admin: false, pending: 1)]
        XCTAssertEqual(PushRules.pendingForAdmin(g), 0)
        XCTAssertNil(PushRules.badge(0))
    }

    func testBadge() {
        XCTAssertEqual(PushRules.badge(1), "1")
        XCTAssertEqual(PushRules.badge(9), "9")
        XCTAssertEqual(PushRules.badge(10), "9+")
        XCTAssertEqual(PushRules.badge(42, more: "9+"), "9+")
    }

    func testTileLinePrecedence() {
        XCTAssertEqual(PushRules.tileLine(meetNow: "Meet now", pending: 3, rest: "6 members"), .meetNow("Meet now"))
        XCTAssertEqual(PushRules.tileLine(meetNow: nil, pending: 3, rest: "6 members"), .requests(3))
        XCTAssertEqual(PushRules.tileLine(meetNow: "", pending: 0, rest: "6 members"), .rest("6 members"))
    }

    func testOpeningTab() {
        XCTAssertEqual(PushRules.openingTab(usual: "flights", admin: true, pending: 2), "members")
        XCTAssertEqual(PushRules.openingTab(usual: "flights", admin: false, pending: 2), "flights")
        XCTAssertEqual(PushRules.openingTab(usual: "meetups", admin: true, pending: 0), "meetups")
        // with the usual rule in front: before the trip an admin with a request still opens on Members
        let usual = PeopleRules.openingTab(start: Day(iso: "2027-01-10"), end: Day(iso: "2027-01-15"), today: Day(iso: "2026-12-16")!)
        XCTAssertEqual(usual, "flights")
        XCTAssertEqual(PushRules.openingTab(usual: usual, admin: true, pending: 1), "members")
    }

    func testAskMoment() {
        XCTAssertEqual(PushRules.askAfterDecision(admin: true, asked: .never, permission: .notDetermined), .sheet)
        XCTAssertEqual(PushRules.askAfterDecision(admin: true, asked: .never, permission: .granted), .already)
        // the phone said no to the reminders before: no sheet, treated as "not now" (the blocked row shows)
        XCTAssertEqual(PushRules.askAfterDecision(admin: true, asked: .never, permission: .denied), .blocked)
        XCTAssertEqual(PushRules.askAfterDecision(admin: true, asked: .skipped, permission: .notDetermined), PushRules.Ask.none)
        XCTAssertEqual(PushRules.askAfterDecision(admin: false, asked: .never, permission: .notDetermined), PushRules.Ask.none)
    }

    /// tools/fixtures/push-rules.json, the cases the Android suite reads too.
    func testTheSharedCases() throws {
        let f = try FX.load("push-rules")
        for c in FX.arr(f["pending_for_admin"]) {
            let groups = FX.arr(c["groups"]).map { P(groupId: FX.s($0["id"])!, admin: FX.b($0["admin"]), pending: FX.i($0["pending"])!) }
            XCTAssertEqual(PushRules.pendingForAdmin(groups), FX.i(c["expect"]), "\(c)")
        }
        for c in FX.arr(f["dot_text"]) { XCTAssertEqual(PushRules.badge(FX.i(c["n"])!), FX.s(c["expect"]), "\(c)") }
        for c in FX.arr(f["tile_line"]) {
            let line = PushRules.tileLine(meetNow: FX.b(c["meet_now"]) ? "m" : nil, pending: FX.i(c["requests"])!, rest: "r")
            let name: String
            switch line { case .meetNow: name = "meetup"; case .requests: name = "requests"; case .rest: name = "rest" }
            XCTAssertEqual(name, FX.s(c["expect"]), "\(c)")
        }
        for c in FX.arr(f["opening_tab_admin"]) {
            let usual = PeopleRules.openingTab(start: FX.s(c["start"]).flatMap { Day(iso: $0) }, end: FX.s(c["end"]).flatMap { Day(iso: $0) },
                                               today: Day(iso: FX.s(c["today"])!)!)
            XCTAssertEqual(PushRules.openingTab(usual: usual, admin: true, pending: FX.i(c["admin_pending"])!), FX.s(c["expect"]), "\(c)")
        }
        for c in FX.arr(f["payload"]) {
            XCTAssertEqual(PushRules.groupId(c["data"] as! [String: Any]), FX.s(c["expect_group"]).map { $0.lowercased() }, "\(c)")
        }
        func asked(_ v: Any?) -> PushRules.Asked { PushRules.Asked(rawValue: FX.s(v)!)! }
        for c in FX.arr(f["ask"]) {
            let r = PushRules.askAfterDecision(admin: FX.b(c["admin"]), asked: asked(c["asked"]), permission: FX.b(c["phone_allows"]) ? .granted : .notDetermined)
            let name: String
            switch r { case .sheet: name = "sheet"; case .already: name = "already"; case .blocked: name = "blocked"; case .none: name = "none" }
            XCTAssertEqual(name, FX.s(c["expect"]), "\(c)")
        }
        for c in FX.arr(f["row"]) {
            // on the iPhone "the phone allows" and "the system was asked" make one permission value
            let allows = FX.b(c["phone_allows"]), sys = FX.b(c["system_asked"])
            let perm: PushRules.Permission = allows ? .granted : sys ? .denied : .notDetermined
            XCTAssertEqual(PushRules.row(admin: FX.b(c["admin"]), asked: asked(c["asked"]), permission: perm).rawValue, FX.s(c["expect"]), "\(c)")
        }
        for c in FX.arr(f["register"]) {
            XCTAssertEqual(PushRules.register(hasToken: FX.b(c["registered"]), permission: FX.b(c["phone_allows"]) ? .granted : .denied,
                                              asked: asked(c["asked"]), adminAny: FX.b(c["admin_any"])), FX.b(c["expect"]), "\(c)")
        }
    }

    func testRow() {
        XCTAssertEqual(PushRules.row(admin: true, asked: .never, permission: .notDetermined), PushRules.Row.none)
        XCTAssertEqual(PushRules.row(admin: true, asked: .skipped, permission: .notDetermined), .quiet)
        XCTAssertEqual(PushRules.row(admin: true, asked: .skipped, permission: .denied), .blocked)
        XCTAssertEqual(PushRules.row(admin: true, asked: .yes, permission: .granted), PushRules.Row.none)
        XCTAssertEqual(PushRules.row(admin: false, asked: .skipped, permission: .denied), PushRules.Row.none)
    }

    func testEventState() {
        XCTAssertEqual(PushRules.eventState(asked: .granted, skipped: false), "granted")
        XCTAssertEqual(PushRules.eventState(asked: .denied, skipped: false), "denied")
        XCTAssertEqual(PushRules.eventState(asked: nil, skipped: true), "skipped")
        XCTAssertEqual(PushRules.eventState(asked: nil, skipped: false), "already")
    }

    func testTokenAndEnv() {
        let hex = PushRules.hex(Data((0..<32).map { UInt8($0) }))
        XCTAssertEqual(hex.count, 64)
        XCTAssertTrue(hex.hasPrefix("000102"))
        XCTAssertTrue(PushRules.validHex(hex))
        XCTAssertFalse(PushRules.validHex("abc"))
        XCTAssertFalse(PushRules.validHex(String(repeating: "G", count: 64)))
        XCTAssertEqual(PushRules.env(debug: true), "sandbox")
        XCTAssertEqual(PushRules.env(debug: false), "prod")
    }

    func testPayloadMapping() {
        let id = "3F2504E0-4F89-11D3-9A0C-0305E82C3301"
        XCTAssertEqual(PushRules.groupId(["aps": ["alert": ["loc-key": PushRules.locKey]], "group_id": id]), id.lowercased())
        XCTAssertNil(PushRules.groupId(["group_id": "not a uuid"]))
        XCTAssertNil(PushRules.groupId(["open": "/meet/x"]))
        XCTAssertNil(PushRules.groupId(["type": "approved", "group_id": id]))
        XCTAssertEqual(PushRules.locKey, "push_join_request")
    }

    // MARK: the token's life

    actor FakeClient: PushTokenClient {
        var calls: [String] = []
        var fail = false
        func register(token: String, env: String) async throws {
            if fail { throw ApiError("offline") }
            calls.append("reg \(token.prefix(4)) \(env)")
        }
        func unregister(token: String) async throws { calls.append("unreg \(token.prefix(4))") }
        func setFail(_ f: Bool) { fail = f }
    }

    final class Box: @unchecked Sendable { var v: String?; var writes = 0 }

    func testTokenLifecycle() async {
        let c = FakeClient(), box = Box()
        let t = PushTokens(client: c, env: "prod", saved: nil, save: { box.v = $0; box.writes += 1 })
        let a = String(repeating: "a", count: 64), b = String(repeating: "b", count: 64)
        // a guest with no session, or no permission: nothing is sent
        let none1 = await t.got(a, signedIn: false, granted: true)
        let none2 = await t.got(a, signedIn: true, granted: false)
        XCTAssertFalse(none1); XCTAssertFalse(none2)
        // every start registers again (keeps it fresh)
        let ok1 = await t.got(a, signedIn: true, granted: true)
        let ok2 = await t.got(a, signedIn: true, granted: true)
        XCTAssertTrue(ok1); XCTAssertTrue(ok2)
        XCTAssertEqual(box.v, a)
        // a new token from the system replaces the old one on the server
        _ = await t.got(b, signedIn: true, granted: true)
        // sign-out or the alert turned off: the server forgets it, the phone too
        await t.forget()
        await t.forget()
        let calls = await c.calls
        XCTAssertEqual(calls, ["reg aaaa prod", "reg aaaa prod", "reg bbbb prod", "unreg aaaa", "unreg bbbb"])
        XCTAssertNil(box.v)
        let cur = await t.current
        XCTAssertNil(cur)
    }

    func testTokenRegisterFailureKeepsNothing() async {
        let c = FakeClient(), box = Box()
        await c.setFail(true)
        let t = PushTokens(client: c, env: "sandbox", saved: nil, save: { box.v = $0 })
        let ok = await t.got(String(repeating: "c", count: 64), signedIn: true, granted: true)
        XCTAssertFalse(ok)
        XCTAssertNil(box.v)
    }

    func testSavedTokenIsForgottenAfterRestart() async {
        let c = FakeClient(), box = Box()
        let t = PushTokens(client: c, env: "prod", saved: String(repeating: "d", count: 64), save: { box.v = $0 })
        await t.forget()
        let calls = await c.calls
        XCTAssertEqual(calls, ["unreg dddd"])
    }
}
