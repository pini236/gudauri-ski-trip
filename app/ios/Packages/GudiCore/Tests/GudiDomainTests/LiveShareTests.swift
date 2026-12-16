import XCTest
@testable import GudiDomain

/// Group live location on the phone, held by tools/fixtures/live-share.json (the same file Android's tests and the
/// server's read): what is sent, how a returned point is drawn, my share's state; and the no-go lines a unit test can pin.
final class LiveShareTests: XCTestCase {
    func testFixtureBox() throws {
        let f = try RulesFixture.load("live-share.json")
        let b = f["box"] as! [String: Any]
        XCTAssertEqual(RulesFixture.int(b["lat_min_e4"]), LiveShare.latMinE4)
        XCTAssertEqual(RulesFixture.int(b["lat_max_e4"]), LiveShare.latMaxE4)
        XCTAssertEqual(RulesFixture.int(b["lon_min_e4"]), LiveShare.lonMinE4)
        XCTAssertEqual(RulesFixture.int(b["lon_max_e4"]), LiveShare.lonMaxE4)
        XCTAssertEqual(RulesFixture.num(f["stale_s"]), LiveShare.staleS)
        XCTAssertEqual(RulesFixture.num(f["gone_s"]), LiveShare.goneS)
        XCTAssertEqual(RulesFixture.num(f["acc_max_m"]), LiveShare.accMaxM)
        XCTAssertEqual(RulesFixture.num(f["rate_s"]), LiveShare.rateS)
    }

    func testFixturePoints() throws {
        let f = try RulesFixture.load("live-share.json")
        for c in RulesFixture.objs(f["points"]) {
            let name = c["name"] as! String, e = c["expect"] as! [String: Any]
            let got = LiveShare.point(lat: RulesFixture.num(c["lat"]), lon: RulesFixture.num(c["lon"]), acc: RulesFixture.num(c["acc"]))
            if e["send"] as! Bool {
                XCTAssertEqual(got, .send(latE4: RulesFixture.int(e["lat_e4"]), lonE4: RulesFixture.int(e["lon_e4"]), accM: RulesFixture.int(e["acc_m"])), name)
            } else {
                XCTAssertEqual(got, .skip(LiveShare.Skip(rawValue: e["reason"] as! String)!), name)
            }
        }
    }

    func testFixtureStates() throws {
        let f = try RulesFixture.load("live-share.json")
        for c in RulesFixture.objs(f["states"]) {
            let age = RulesFixture.num(c["age_s"]), e = c["expect"] as! [String: Any]
            let want: LiveShare.Age = (e["state"] as! String) == "live" ? .live : .lastSeen(minutes: RulesFixture.int(e["minutes"]))
            XCTAssertEqual(LiveShare.age(age), want, "age \(age)")
        }
        XCTAssertEqual(LiveShare.age(600), .gone)
    }

    func testFixtureShareStates() throws {
        let f = try RulesFixture.load("live-share.json")
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        for c in RulesFixture.objs(f["share_states"]) {
            let until = now.addingTimeInterval(RulesFixture.num(c["ends_in_s"]))
            let s = LiveShare.shareState(paused: c["paused"] as! Bool, until: until, now: now)
            XCTAssertEqual(s.rawValue, c["expect"] as! String, c["name"] as! String)
            // rule 7: the card again exactly when the consent ended
            let row = LiveShareRow(userId: "me", groupId: "g", consentUntil: until, paused: c["paused"] as! Bool)
            XCTAssertEqual(LiveShare.cardDue(mine: row, now: now), s == .consent_ended)
        }
        XCTAssertTrue(LiveShare.cardDue(mine: nil, now: now))
    }

    func testConsentPreviewMatchesTheServerRule() throws {
        let f = try RulesFixture.load("live-share.json")
        for c in RulesFixture.objs(f["consent"]) {
            let now = ISOTime.parse(c["now"] as! String)!
            let ends = RulesFixture.optStr(c["ends_on"]).map { s -> Day in
                let p = s.split(separator: "-").map { Int($0)! }; return Day(p[0], p[1], p[2])!
            }
            let e = c["expect"] as! [String: Any]
            let got = LiveShare.consentPreview(now: now, endsOn: ends)
            if let u = e["until"] as? String { XCTAssertEqual(got, ISOTime.parse(u), c["name"] as! String) } else { XCTAssertNil(got, c["name"] as! String) }
        }
    }

    func testPacing() {
        let t0 = Date(timeIntervalSince1970: 1_000)
        let last = LiveShare.Sent(latE4: 424_578, lonE4: 444_800, at: t0)
        XCTAssertTrue(LiveShare.due(nil, latE4: 424_578, lonE4: 444_800, now: t0))
        // still: every 60 s
        XCTAssertFalse(LiveShare.due(last, latE4: 424_578, lonE4: 444_800, now: t0.addingTimeInterval(30)))
        XCTAssertTrue(LiveShare.due(last, latE4: 424_578, lonE4: 444_800, now: t0.addingTimeInterval(60)))
        // moved 33 m (3e-4 degrees north): every 15 s
        XCTAssertFalse(LiveShare.due(last, latE4: 424_581, lonE4: 444_800, now: t0.addingTimeInterval(10)))
        XCTAssertTrue(LiveShare.due(last, latE4: 424_581, lonE4: 444_800, now: t0.addingTimeInterval(15)))
        // moved 11 m: not enough
        XCTAssertFalse(LiveShare.due(last, latE4: 424_579, lonE4: 444_800, now: t0.addingTimeInterval(20)))
    }

    func testRows() {
        let p = LiveRows.point(JSON.parse(#"{"user_id":"u2","lat_e4":424578,"lon_e4":444800,"acc_m":20,"updated_at":"2027-01-11T09:30:00+00:00"}"#)!)
        XCTAssertEqual(p?.latE4, 424_578); XCTAssertEqual(p?.accM, 20); XCTAssertEqual(p?.lat ?? 0, 42.4578, accuracy: 1e-9)
        XCTAssertNil(LiveRows.point(JSON.parse(#"{"user_id":"u2","lat_e4":424578}"#)!))
        let s = LiveRows.share(JSON.parse(#"{"user_id":"u1","group_id":"g1","consent_until":"2027-01-15T00:00:00+00:00","paused":true}"#)!)
        XCTAssertEqual(s?.paused, true); XCTAssertEqual(s?.groupId, "g1")
    }

    // MARK: - The no-go lines

    func client(_ t: FakeTransport) -> LiveServerClient {
        LiveServerClient(ServerClient(url: "https://x.test", key: "K",
                                      store: MemorySessionStore(Session(accessToken: "A1", refreshToken: "R1", expiresAt: 10_000, userId: "u1", anonymous: true)),
                                      transport: t, clock: { 1000 }))
    }

    /// No-go 8 (and 3): with sharing off, or the pill off screen, or the app in the background, no network call at all.
    func testNoNetworkWithSharingOff() async {
        let t = FakeTransport { _ in HTTPResponse(200, "[]") }
        let sender = LiveSender(server: client(t))
        let now = Date()
        for gate in [LiveGate.closed, LiveGate(active: false, pillOnScreen: true, foreground: true),
                     LiveGate(active: true, pillOnScreen: false, foreground: true), LiveGate(active: true, pillOnScreen: true, foreground: false)] {
            let o = await sender.offer(lat: 42.4578, lon: 44.48, acc: 10, now: now, gate: gate)
            XCTAssertEqual(o, .closed)
            let r = await sender.read(gate: gate)
            XCTAssertNil(r)
        }
        XCTAssertEqual(t.sent.count, 0)
    }

    /// No-go 4: what is sent is the rounded point and the accuracy, nothing else; no-go 5: nothing outside the box.
    func testWhatIsSent() async throws {
        let t = FakeTransport { _ in HTTPResponse(201, "") }
        let sender = LiveSender(server: client(t))
        let open = LiveGate(active: true, pillOnScreen: true, foreground: true)
        let now = Date()
        let o = await sender.offer(lat: 42.457849, lon: 44.479951, acc: 12.3, now: now, gate: open)
        XCTAssertEqual(o, .sent)
        XCTAssertEqual(t.sent.count, 1)
        let r = t.sent[0]
        XCTAssertEqual(r.method, "POST")
        XCTAssertEqual(r.url, "https://x.test/rest/v1/live_positions?on_conflict=user_id")
        XCTAssertEqual(r.headers["Prefer"], "resolution=merge-duplicates,return=minimal")
        let body = try XCTUnwrap(JSON.parse(r.body ?? ""))
        XCTAssertEqual(Set(body.object?.keys.map { $0 } ?? []), ["lat_e4", "lon_e4", "acc_m"])
        XCTAssertEqual(body["lat_e4"], 424578); XCTAssertEqual(body["lon_e4"], 444800); XCTAssertEqual(body["acc_m"], 20)
        // not due again within 15 s
        let again = await sender.offer(lat: 42.457849, lon: 44.479951, acc: 12.3, now: now.addingTimeInterval(5), gate: open)
        XCTAssertEqual(again, .notDue)
        // Tbilisi: nothing goes
        let out = await sender.offer(lat: 41.7151, lon: 44.8271, acc: 10, now: now.addingTimeInterval(120), gate: open)
        XCTAssertEqual(out, .skipped(.outside_area))
        XCTAssertEqual(t.sent.count, 1)
    }

    func testServerRefusals() async {
        let t = FakeTransport { _ in HTTPResponse(400, #"{"code":"P0001","message":"not_sharing"}"#) }
        let sender = LiveSender(server: client(t))
        let open = LiveGate(active: true, pillOnScreen: true, foreground: true)
        let o = await sender.offer(lat: 42.4578, lon: 44.48, acc: 10, now: Date(), gate: open)
        XCTAssertEqual(o, .stop)
        let t2 = FakeTransport { _ in HTTPResponse(400, #"{"code":"P0001","message":"outside_area"}"#) }
        let o2 = await LiveSender(server: client(t2)).offer(lat: 42.4578, lon: 44.48, acc: 10, now: Date(), gate: open)
        XCTAssertEqual(o2, .skipped(.outside_area))
    }

    func testActionsCarryNoCoordinates() async throws {
        let t = FakeTransport { r in
            if r.url.hasSuffix("live_share_consent") { return HTTPResponse(200, #"{"consent_until":"2027-01-15T00:00:00+00:00"}"#) }
            if r.url.hasSuffix("live_share_pause") { return HTTPResponse(200, #"{"groups":2}"#) }
            return HTTPResponse(200, "{}")
        }
        let c = client(t)
        let until = try await c.consent("g1")
        XCTAssertEqual(until, ISOTime.parse("2027-01-15T00:00:00Z"))
        let n = try await c.pause(nil, paused: true)
        XCTAssertEqual(n, 2)
        try await c.block("u9")
        for r in t.sent {
            let keys = Set(JSON.parse(r.body ?? "{}")?.object?.keys.map { $0 } ?? [])
            XCTAssertTrue(keys.isDisjoint(with: ["lat", "lon", "lat_e4", "lon_e4", "acc_m"]), r.url)
        }
        // the pill's pause names no group (every group)
        XCTAssertNil(JSON.parse(t.sent[1].body!)?["group_id"])
    }
}
