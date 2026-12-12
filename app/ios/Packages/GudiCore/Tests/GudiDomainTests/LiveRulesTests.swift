import XCTest
@testable import GudiDomain

/// The live stage's pure rules against `tools/fixtures/live-rules.json` (Android reads the same file): light by sun altitude (A-032),
/// camera limits and the Kobi side (A-035, A-043 to A-045), the swap and the texture budget (A-037, A-097).
final class LiveRulesTests: XCTestCase {
    typealias V3 = LiveLight.V3
    func fx() throws -> [String: Any] { try RulesFixture.load("live-rules.json") }
    func v3(_ a: Any?) -> V3 { let n = RulesFixture.floats(a); return V3(n[0], n[1], n[2]) }
    func keys() throws -> [LiveLight.Key] {
        try LiveLight.keys(json: Data(contentsOf: Repo.root.appendingPathComponent("app/android/app/src/main/assets/redesign/live/peak-live.json")))
    }

    func testSevenKeysAreRead() throws {
        let k = try keys()
        XCTAssertEqual(k.count, 7)
        XCTAssertEqual(Set(k.map { $0.name }), ["dawn", "morning", "noon", "after", "sunset", "blue", "night"])
    }

    func testLightFollowsTheSunAltitudeContinuously() throws {
        let f = try fx(), tol = Float(RulesFixture.num(f["tol"])), ks = try keys()
        let sun = v3(f["sun_dir"]), night = v3(f["night_dir"])
        let cases = RulesFixture.objs(f["light"])
        XCTAssertGreaterThanOrEqual(cases.count, 30)
        for c in cases {
            let m = LiveLight.at(ks, altDeg: RulesFixture.f(c["alt"]), am: c["am"] as! Bool, sunDir: sun, nightDir: night, moonUp: c["moon"] as! Bool)
            let why = "alt \(c["alt"]!) am \(c["am"]!) moon \(c["moon"]!)"
            for (name, got) in [("lit", m.lit), ("shade", m.shade), ("zen", m.zen), ("hor", m.hor), ("dir", m.dir)] {
                let want = v3(c[name])
                for j in 0..<3 { XCTAssertEqual(got[j], want[j], accuracy: tol, "\(name)\(j) \(why)") }
            }
            XCTAssertEqual(m.bandOn, RulesFixture.f(c["band_on"]), accuracy: tol, why)
            XCTAssertEqual(m.direct, RulesFixture.f(c["direct"]), accuracy: tol, why)
            XCTAssertEqual(m.stars, RulesFixture.f(c["stars"]), accuracy: tol, why)
            XCTAssertEqual(m.glow, RulesFixture.f(c["glow"]), accuracy: tol, why)
            XCTAssertEqual(m.sunUp, RulesFixture.f(c["sun_up"]), accuracy: tol, why)
        }
    }

    func testEachKeyIsItselfAtItsOwnHeight() throws {
        let ks = try keys()
        for k in ks where k.name != "night" {
            let m = LiveLight.at(ks, altDeg: k.alt, am: k.side != "pm", sunDir: V3(0.3, 0.2, -0.9), nightDir: V3(0, 1, 0), moonUp: true)
            for j in 0..<3 { XCTAssertEqual(m.zen[j], k.zen[j], accuracy: 1e-4, k.name) }
        }
    }

    func testSoftenKeepsALevelAndLosesSteps() {
        XCTAssertTrue(LiveLight.soften([Float](repeating: 0.6, count: 25), nx: 5, ny: 5).allSatisfy { abs($0 - 0.6) < 1e-6 })
        var step = [Float](repeating: 0, count: 25); for r in 0..<5 { for c in 2..<5 { step[r * 5 + c] = 1 } }
        let s = LiveLight.soften(step, nx: 5, ny: 5)
        XCTAssertEqual(s[2 * 5 + 2], 0.75, accuracy: 1e-6)
    }

    func testCameraConstants() throws {
        let c = try fx()["camera"] as! [String: Any], kobi = c["kobi"] as! [String: Any]
        XCTAssertEqual(LiveCamera.openYaw, RulesFixture.f(c["open_yaw"])); XCTAssertEqual(LiveCamera.openDist, RulesFixture.f(c["open_dist_k"]))
        XCTAssertEqual(LiveCamera.openPitchDeg, RulesFixture.f(c["open_pitch_deg"]))
        XCTAssertEqual(LiveCamera.kobiTx, RulesFixture.f(kobi["tx"])); XCTAssertEqual(LiveCamera.kobiTz, RulesFixture.f(kobi["tz"]))
        XCTAssertEqual(LiveCamera.kobiDist, RulesFixture.f(kobi["dist"])); XCTAssertEqual(LiveCamera.kobiPitchDeg, RulesFixture.f(kobi["pitch_deg"]))
        XCTAssertEqual(LiveCamera.minDist, RulesFixture.f(c["min_dist"])); XCTAssertEqual(LiveCamera.maxDist, RulesFixture.f(c["max_dist"]))
        XCTAssertEqual(LiveCamera.chosenFree, RulesFixture.f(c["chosen_free"])); XCTAssertEqual(LiveCamera.framePitch, RulesFixture.f(c["frame_pitch"]))
        XCTAssertEqual(LiveCamera.turnSeconds, RulesFixture.f(c["turn_s"])); XCTAssertEqual(LiveCamera.turnPitchLiftDeg, RulesFixture.f(c["turn_pitch_lift_deg"]))
        XCTAssertEqual(LiveCamera.kobiSignWithinDeg, RulesFixture.f(c["kobi_sign_deg"])); XCTAssertEqual(LiveCamera.seenEnough, RulesFixture.f(c["seen_enough"]))
        // the architect's ceiling: never under 7.5 km, and the opening and the Kobi side sit inside the bounds
        XCTAssertGreaterThanOrEqual(LiveCamera.maxDist, 7500)
        XCTAssertTrue((LiveCamera.minDist...LiveCamera.maxDist).contains(6617 * LiveCamera.openDist))
        XCTAssertTrue((LiveCamera.minDist...LiveCamera.maxDist).contains(LiveCamera.kobiDist))
    }

    func testStepBoundsAndJump() throws {
        let s = try fx()["step"] as! [String: Any], f = s["from"] as! [String: Any]
        let from = LiveCamera.State(tx: RulesFixture.f(f["tx"]), ty: RulesFixture.f(f["ty"]), tz: RulesFixture.f(f["tz"]), dist: RulesFixture.f(f["dist"]), yaw: RulesFixture.f(f["yaw"]), pitch: RulesFixture.f(f["pitch"]))
        for c in RulesFixture.objs(s["cases"]) {
            let t = c["to"] as! [String: Any]
            var to = from
            if let v = t["tx"] { to.tx = RulesFixture.f(v) }; if let v = t["tz"] { to.tz = RulesFixture.f(v) }
            if let v = t["dist"] { to.dist = RulesFixture.f(v) }; if let v = t["yaw"] { to.yaw = RulesFixture.f(v) }
            let got = LiveCamera.step(from: from, to: to)
            XCTAssertEqual(got.dist, RulesFixture.f(c["dist"]), "\(t)")
            if c["centre_kept"] as! Bool { XCTAssertEqual(got.tx, from.tx); XCTAssertEqual(got.tz, from.tz) } else { XCTAssertEqual(got.tx, to.tx); XCTAssertEqual(got.tz, to.tz) }
            if let y = c["yaw"] { XCTAssertEqual(got.yaw, RulesFixture.f(y)) }
        }
    }

    func testKobiSideSign() throws {
        for c in RulesFixture.objs(try fx()["kobi_side"]) {
            let deg = RulesFixture.f(c["yaw_deg"])
            XCTAssertEqual(LiveCamera.onKobiSide(yaw: deg * .pi / 180), c["on"] as! Bool, "yaw \(deg)")
        }
    }

    func testWhichSideAndTheTurn() throws {
        let f = try fx()
        for c in RulesFixture.objs(f["side"]) {
            XCTAssertEqual(LiveCamera.chooseSide(seenHere: RulesFixture.f(c["here"]), seenFront: RulesFixture.f(c["front"]), seenKobi: RulesFixture.f(c["kobi"])).rawValue, c["side"] as! String)
        }
        for c in RulesFixture.objs(f["turn_end_yaw_deg"]) {
            let end = LiveCamera.turnEndYaw(toKobi: c["to_kobi"] as! Bool, currentYaw: RulesFixture.f(c["from_deg"]) * .pi / 180)
            XCTAssertEqual(end * 180 / .pi, RulesFixture.f(c["end"]), accuracy: 1e-3)
        }
    }

    func testSeenCountsARunBehindARidgeAsHidden() {
        // flat ground at 0 with a wall at z in 100..140 of height 400; eye south of it (z = 900), run points north (z = -500) and near (z = 700)
        let elev: (Float, Float) -> Float = { _, z in (z >= 100 && z <= 140) ? 400 : 0 }
        let box = (x0: Float(-5000), x1: Float(5000), z0: Float(-5000), z1: Float(5000))
        let eye = (x: Float(0), y: Float(300), z: Float(900))
        XCTAssertEqual(LiveCamera.seen(points: [(0, -500), (0, -600)], eye: eye, elev: elev, box: box), 0, accuracy: 1e-6)
        XCTAssertEqual(LiveCamera.seen(points: [(0, 700), (0, -500)], eye: eye, elev: elev, box: box), 0.5, accuracy: 1e-6)
        XCTAssertEqual(LiveCamera.seen(points: [], eye: eye, elev: elev, box: box), 1)
    }

    func testSwapNeverHoldsBothAndFreesBeforeItBuilds() throws {
        let f = try fx()["swap"] as! [String: Any]
        for c in RulesFixture.objs(f["shows"]) {
            XCTAssertEqual(StageSwap.shows(chosenLive: c["chosen"] as! Bool, temp: c["temp"] as! Bool, metal: c["metal"] as! Bool).rawValue, c["shows"] as! String)
        }
        XCTAssertEqual(StageSwap.fadeMs, RulesFixture.int(f["fade_ms"])); XCTAssertEqual(StageSwap.fadeReducedMs, RulesFixture.int(f["fade_reduced_ms"]))
        XCTAssertEqual(StageSwap.liveDrawWaitMs, RulesFixture.int(f["live_wait_ms"])); XCTAssertEqual(StageSwap.pictureDrawWaitMs, RulesFixture.int(f["picture_wait_ms"]))
        let up = StageSwap.plan(from: .picture, to: .live, reducedMotion: false)
        XCTAssertEqual(up, [.snapshotLeaving, .freeLeaving, .buildComing, .awaitDrawn(maxMs: 3000), .fadeSnapshot(ms: 450)])
        XCTAssertEqual(StageSwap.plan(from: .live, to: .picture, reducedMotion: true), [.snapshotLeaving, .freeLeaving, .buildComing, .awaitDrawn(maxMs: 1500), .fadeSnapshot(ms: 1)])
        XCTAssertEqual(StageSwap.plan(from: nil, to: .picture, reducedMotion: false), [.buildComing, .awaitDrawn(maxMs: 1500)])
        XCTAssertEqual(StageSwap.plan(from: .live, to: .live, reducedMotion: false), [])
        for (a, b) in [(StageSwap.Kind.picture, StageSwap.Kind.live), (.live, .picture)] {
            let p = StageSwap.plan(from: a, to: b, reducedMotion: false)
            XCTAssertLessThan(p.firstIndex(of: .freeLeaving)!, p.firstIndex(of: .buildComing)!)
        }
        XCTAssertTrue(StageSwap.holdsOnlyOne(picture: true, live: false)); XCTAssertFalse(StageSwap.holdsOnlyOne(picture: true, live: true))
    }

    func testTheTexturesStayUnderTheCap() throws {
        let b = try fx()["budget"] as! [String: Any]
        XCTAssertEqual(LiveBudget.capBytes, RulesFixture.int(b["cap_bytes"]))
        let t = RulesFixture.objs(b["textures"]).map { (w: RulesFixture.int($0["w"]), h: RulesFixture.int($0["h"]), mips: $0["mips"] as! Bool) }
        XCTAssertTrue(LiveBudget.fits(t))
        XCTAssertFalse(LiveBudget.fits(t + [(w: 4096, h: 2048, mips: true)]))
        XCTAssertEqual(Double(t.reduce(0) { $0 + LiveBudget.bytes(w: $1.w, h: $1.h, mips: $1.mips) }) / 1_048_576, 22, accuracy: 0.1)
    }
}
