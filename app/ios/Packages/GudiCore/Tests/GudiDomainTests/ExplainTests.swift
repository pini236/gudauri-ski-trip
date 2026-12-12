import XCTest
@testable import GudiDomain

/// The explaining game (Games/Explain) against the shared fixture `tools/fixtures/explain-rules.json`, the file the
/// reference engine (tools/explain/test.js) writes and Android's test reads too.
final class ExplainTests: XCTestCase {
    private func fixture() throws -> [String: Any] { try RulesFixture.load("explain-rules.json") }

    /// "ok skip last:0 last:n": `last:<team>` is who took the last word, `n` nobody.
    private func words(_ s: String) -> [ExplainWord] {
        s.split(separator: " ").map { tok in
            let m = tok.split(separator: ":").map(String.init)
            let res = ExplainRes(rawValue: m[0])!
            return ExplainWord(res, by: m.count > 1 && m[1] != "n" ? Int(m[1]) : nil)
        }
    }

    func testRoundTotals() throws {
        for c in RulesFixture.objs(try fixture()["roundTotals"]) {
            let name = c["name"] as! String
            let rule = SkipRule(rawValue: c["rule"] as! String)!, kind = ExplainKind(rawValue: c["kind"] as! String)!
            let team = RulesFixture.int(c["team"])
            let w = words(c["words"] as! String)
            let r = ExplainGame.roundTotal(ExplainRound(team: team, kind: kind, words: w), rule: rule)
            XCTAssertEqual(r.total, RulesFixture.int(c["total"]), name)
            XCTAssertEqual(ExplainGame.skipCosts(w, rule: rule, kind: kind), (c["costs"] as! [Any]).map { RulesFixture.int($0) }, name)
            if let o = c["otherBonus"] as? [String: Any] {
                XCTAssertEqual(r.otherTeam, RulesFixture.int(o["team"]), name); XCTAssertEqual(r.otherPoints, RulesFixture.int(o["points"]), name)
            } else { XCTAssertNil(r.otherTeam, name) }
            // a review change: a row turned to the given result gives the recorded total
            if let rv = c["review"] as? [String: Any] {
                var w2 = w; w2[RulesFixture.int(rv["row"])].res = ExplainRes(rawValue: rv["to"] as! String)!
                XCTAssertEqual(ExplainGame.roundTotal(ExplainRound(team: team, kind: kind, words: w2), rule: rule).total, RulesFixture.int(rv["total"]), name)
            }
        }
    }

    func testStations() throws {
        for c in RulesFixture.objs(try fixture()["stations"]) {
            XCTAssertEqual(ExplainGame.stations(RulesFixture.int(c["target"])), (c["stations"] as! [Any]).map { RulesFixture.int($0) })
        }
    }

    func testScriptedGames() throws {
        for c in RulesFixture.objs(try fixture()["games"]) {
            let name = c["name"] as! String
            var g = ExplainGame(teams: RulesFixture.int(c["teams"]), target: RulesFixture.int(c["target"]))
            let rule = SkipRule(rawValue: c["rule"] as! String)!
            for (i, s) in RulesFixture.objs(c["steps"]).enumerated() {
                let n = "\(name) step \(i)"
                let rd = s["round"] as! [String: Any]
                let kind = ExplainKind(rawValue: rd["kind"] as! String)!
                let picked = RulesFixture.optInt(s["picked"])
                let round = (kind == .open || kind == .tie) ? ExplainRound(team: 0, kind: kind, words: [])
                    : ExplainRound(team: RulesFixture.int(rd["team"]), kind: kind, words: words(rd["words"] as! String))
                let ev = g.applyRound(round, rule: rule, picked: picked)
                XCTAssertEqual(g.teams.map(\.score), (s["scores"] as! [Any]).map { RulesFixture.int($0) }, n + " scores")
                if let st = s["st"] as? [Any] { XCTAssertEqual(g.teams.map(\.st), st.map { RulesFixture.int($0) }, n + " st") }
                if let e = s["events"] as? [String] { XCTAssertEqual(ev.map(\.rawValue), e, n + " events") }
                if !RulesFixture.isNull(s["turn"]) { XCTAssertEqual(g.turn, RulesFixture.int(s["turn"]), n + " turn") }
                if let f = RulesFixture.optBool(s["final"]) { XCTAssertEqual(g.isFinal, f, n + " final") }
                if let o = RulesFixture.optBool(s["over"]) { XCTAssertEqual(g.over, o, n + " over") }
                if !RulesFixture.isNull(s["winner"]) { XCTAssertEqual(g.winner, RulesFixture.int(s["winner"]), n + " winner") }
                if let t = s["tied"] as? [Any] { XCTAssertEqual(g.tied, t.map { RulesFixture.int($0) }, n + " tied") }
                if let nx = s["next"] as? [String: Any] {
                    let got = g.nextRound()
                    XCTAssertEqual(got?.kind.rawValue, nx["kind"] as? String, n + " next kind")
                    XCTAssertEqual(got?.team, RulesFixture.optInt(nx["team"]), n + " next team")
                    XCTAssertEqual(got?.teams, (nx["teams"] as? [Any])?.map { RulesFixture.int($0) }, n + " next teams")
                    XCTAssertEqual(got?.seconds, RulesFixture.optInt(nx["T"]), n + " next T")
                    XCTAssertEqual(got?.pack, nx["pack"] as? String, n + " next pack")
                } else if RulesFixture.optBool(s["over"]) == true { XCTAssertNil(g.nextRound(), n + " no next after the end") }
                if RulesFixture.optBool(s["ignoreQueue"]) == true { g.dropQueue() }
            }
        }
    }

    func testBoxes() throws {
        for c in RulesFixture.objs(try fixture()["boxes"]) {
            let e = c["expect"] as! [String: Any]
            let b = ExplainGame.boxes(target: RulesFixture.int(c["target"]), width: RulesFixture.num(c["width"]))
            XCTAssertEqual(b, ExplainBoxes(perRow: RulesFixture.int(e["perRow"]), rows: RulesFixture.int(e["rows"]), size: RulesFixture.int(e["size"])))
        }
    }

    func testSnowballClock() throws {
        let tol = RulesFixture.num(try fixture()["tol"])
        for c in RulesFixture.objs((try fixture()["clock"] as! [String: Any])["cases"]) {
            let b = ExplainGame.snowball(seconds: RulesFixture.num(c["T"]), band: RulesFixture.num(c["CH"]), p: RulesFixture.num(c["p"]))
            XCTAssertEqual(b.segment, RulesFixture.int(c["segment"]))
            for (k, v) in [("x", b.x), ("y", b.y), ("cx", b.cx), ("cy", b.cy), ("r", b.r), ("rot", b.rot)] {
                XCTAssertEqual(v, RulesFixture.num(c[k]), accuracy: tol, "\(c["T"]!) \(c["p"]!) \(k)")
            }
        }
    }

    func testDeckWithAFixedSeed() throws {
        let d = try fixture()["deck"] as! [String: Any]
        let packs = (d["packs"] as! [String: [String]])
        for c in RulesFixture.objs(d["cases"]) {
            var rng = Mulberry32(seed: UInt32(RulesFixture.int(c["seed"])))
            var decks: [String: ExplainDeckState] = [:]
            let ids = c["ids"] as! [String]
            var got: [String] = []
            for _ in 0 ..< RulesFixture.int(c["draws"]) { got.append(ExplainDeck.draw(ids: ids, packs: packs, decks: &decks) { rng.next() }.word) }
            XCTAssertEqual(got, c["words"] as! [String], "seed \(c["seed"]!)")
        }
    }

    func testADeckSavedAndRestoredKeepsItsOrder() throws {
        let packs = ["a": (0 ..< 7).map { "a\($0)" }]
        var rng = Mulberry32(seed: 11), decks: [String: ExplainDeckState] = [:]
        var seq: [String] = []
        for i in 0 ..< 20 {
            if i == 8 { decks = try JSONDecoder().decode([String: ExplainDeckState].self, from: JSONEncoder().encode(decks)) }
            seq.append(ExplainDeck.draw(ids: ["a"], packs: packs, decks: &decks) { rng.next() }.word)
        }
        XCTAssertEqual(Set(seq[0 ..< 7]).count, 7, "the first pass uses every word once")
        XCTAssertEqual(Set(seq[7 ..< 14]).count, 7, "and the second")
        // a pack that changed size is reshuffled
        var d2 = ["a": ExplainDeckState(o: [2, 0, 1], i: 1)]
        var r2 = Mulberry32(seed: 1)
        _ = ExplainDeck.draw(ids: ["a"], packs: packs, decks: &d2) { r2.next() }
        XCTAssertEqual(d2["a"]?.o.count, 7)
    }

    func testTextFitAgainstTheStatedMetric() throws {
        let t = try fixture()["textFit"] as! [String: Any]
        for c in RulesFixture.objs(t["cases"]) {
            let w = RulesFixture.num(c["W"]), h = RulesFixture.num(c["H"]), text = c["text"] as! String
            let size = ExplainFit.size(hi: RulesFixture.int(c["hi"]), lo: RulesFixture.int(c["lo"])) { ExplainFit.fits(metric: text, size: $0, w: w, h: h) }
            XCTAssertEqual(size, RulesFixture.int(c["size"]), text)
        }
    }
}

final class ExplainTiltAndPacksTests: XCTestCase {
    func testReadyAfterNinetyHundredthsOfAFlatSecond() {
        var t = ForeheadTilt()
        XCTAssertEqual(t.feed(n: 0.9, at: 0), .none)
        XCTAssertEqual(t.feed(n: 0.1, at: 1), .none)
        XCTAssertEqual(t.feed(n: 0.1, at: 1.8), .none)
        XCTAssertEqual(t.feed(n: 0.1, at: 1.95), .ready)
        // a wobble past 0.25 restarts the wait
        var u = ForeheadTilt()
        _ = u.feed(n: 0.1, at: 0); _ = u.feed(n: 0.4, at: 0.5)
        XCTAssertEqual(u.feed(n: 0.1, at: 1.0), .none)
        XCTAssertEqual(u.feed(n: 0.1, at: 1.5), .none)
        XCTAssertEqual(u.feed(n: 0.1, at: 1.95), .ready)
    }

    func testResultsNeedAnArmedPhoneAndFourHundredTwentyMilliseconds() {
        var t = ForeheadTilt()
        _ = t.feed(n: 0, at: 0); _ = t.feed(n: 0, at: 1)
        XCTAssertTrue(t.isReady)
        XCTAssertEqual(t.feed(n: -0.6, at: 2), .correct)
        XCTAssertEqual(t.feed(n: -0.9, at: 2.1), .none, "not armed until the phone is back upright")
        XCTAssertEqual(t.feed(n: 0.0, at: 2.2), .none)
        XCTAssertEqual(t.feed(n: 0.6, at: 2.3), .none, "armed again, but 420 ms have not passed")
        XCTAssertEqual(t.feed(n: 0.6, at: 2.5), .skip)
        XCTAssertEqual(t.feed(n: 0.3, at: 3), .none, "between the bands nothing happens")
    }

    func testThePackFileInTheRepoIsWhatTheEngineNeeds() throws {
        let data = try Data(contentsOf: Repo.root.appendingPathComponent("content/games/explain/packs.he.json"))
        let f = try ExplainPackFile.decode(data)
        XCTAssertEqual(f.schema, 1)
        XCTAssertTrue(f.packs.contains { $0.id == "verbs" } && f.packs.contains { $0.id == "hard" })
        for p in f.packs { XCTAssertEqual(p.taste.count, 3, p.id); XCTAssertFalse(p.all.isEmpty, p.id); XCTAssertEqual(Set(p.all).count, p.all.count, p.id) }
    }

    /// The words of a finished timed round for the games page: correct ones, and the last word only when a team took it; none for open and tie rounds.
    func testGuessedWordsOfARound() {
        let w: [ExplainWord] = [ExplainWord(.ok), ExplainWord(.skip), ExplainWord(.ok), ExplainWord(.last, by: 1)]
        XCTAssertEqual(ExplainRound(team: 0, kind: .normal, words: w).guessed, 3)
        XCTAssertEqual(ExplainRound(team: 0, kind: .mime, words: [ExplainWord(.last)]).guessed, 0)
        XCTAssertNil(ExplainRound(team: 0, kind: .open, words: []).guessed)
        XCTAssertNil(ExplainRound(team: 0, kind: .tie, words: []).guessed)
    }
}
