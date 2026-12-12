import XCTest
@testable import GudiDomain

/// Yaniv's rules against the shared fixtures `tools/fixtures/yaniv-rules.json` (hand-written cases, the scripted game) and
/// `yaniv-games.json` (six recorded whole games): the same files the reference engine writes and Android reads. A different
/// answer here means two phones would show different scores for the same hand. The bots are not part of the contract.
final class YanivFixtureTests: XCTestCase {
    private func opts(_ d: Any?) -> Yaniv.Options { Yaniv.Options(json: d as? [String: Any] ?? [:]) }
    private func strs(_ v: Any?) -> [String] { (v as? [Any] ?? []).map { $0 as! String } }
    /// A fixture array with nulls (seats that are out) as optional ints.
    private func ints(_ v: Any?) -> [Int?] { (v as? [Any] ?? []).map { ($0 as? NSNumber)?.intValue } }
    private func arr(_ d: [Int: Int], _ n: Int) -> [Int?] { (0..<n).map { d[$0] } }
    private func lands(_ v: Any?) -> [[Int]] { (v as? [[String: Any]] ?? []).map { [RulesFixture.int($0["p"]), RulesFixture.int($0["from"]), RulesFixture.int($0["to"])] } }
    private func landsOf(_ l: [Yaniv.Landing]) -> [[Int]] { l.map { [$0.p, $0.from, $0.to] } }

    func testTheDefaultsAreTheFixturesDefaults() throws {
        let d = try RulesFixture.load("yaniv-rules.json")
        XCTAssertEqual(d["schema"] as? Int, 1)
        let o = opts(d["defaults"]), z = Yaniv.Options()
        XCTAssertEqual(o, z)
        XCTAssertEqual([z.handSize, z.yanivAt, z.penalty, z.limit], [5, 7, 30, 200])
        XCTAssertEqual(z.landings, .exact)
        XCTAssertTrue(z.lowestZero && z.slapdown && z.openCard && !z.jokerInSets)
    }

    func testWhatAGroupOfCardsIs() throws {
        let d = try RulesFixture.load("yaniv-rules.json")
        for c in RulesFixture.objs(d["classify"]) {
            let cards = strs(c["cards"]), why = "classify \(cards) \(c["why"] as? String ?? "")"
            let r = Yaniv.classify(cards, opts(c["opts"]))
            if RulesFixture.isNull(c["kind"]) { XCTAssertNil(r, why); continue }
            XCTAssertEqual(r?.kind.rawValue, c["kind"] as? String, why)
            XCTAssertEqual(r?.cards, strs(c["order"]), why)
        }
    }

    func testWhichCardsOfAThrowMayBeTaken() throws {
        let d = try RulesFixture.load("yaniv-rules.json")
        for c in RulesFixture.objs(d["takeable"]) {
            let g = Yaniv.Group(kind: Yaniv.Kind(rawValue: c["kind"] as! String)!, cards: strs(c["cards"]), by: 0)
            XCTAssertEqual(Yaniv.takeable(g), strs(c["take"]), "takeable \(c["cards"] ?? "")")
        }
    }

    func testWhereATotalLands() throws {
        let d = try RulesFixture.load("yaniv-rules.json")
        for c in RulesFixture.objs(d["landing"]) {
            XCTAssertEqual(Yaniv.landing(RulesFixture.int(c["total"]), RulesFixture.int(c["gain"]), opts(c["opts"])), RulesFixture.int(c["to"]), "landing \(c)")
        }
    }

    func testTheCallAndTheScore() throws {
        let d = try RulesFixture.load("yaniv-rules.json")
        for c in RulesFixture.objs(d["score"]) {
            let name = c["name"] as? String ?? "", totals = ints(c["totals"]).map { $0 ?? 0 }, n = totals.count
            let hands = (c["hands"] as! [Any]).map { strs($0) }, out = (c["out"] as? [Any] ?? []).map { ($0 as! NSNumber).intValue }
            let caller = RulesFixture.int(c["caller"]), e = c["expect"] as! [String: Any]
            var g = Yaniv.Game(players: n, opts: opts(c["opts"]))
            for i in 0..<n { g.players[i].total = totals[i]; g.players[i].hand = hands[i]; g.players[i].out = out.contains(i) }
            g.phase = .throwing; g.turn = caller
            let r = try g.apply(.yaniv).compactMap { ev -> Yaniv.Reveal? in if case .reveal(let r) = ev { return r }; return nil }.first
            let rv = try XCTUnwrap(r, name)
            XCTAssertEqual(rv.assaf, e["assaf"] as? Bool, name)
            XCTAssertEqual(rv.catchers, strsInt(e["catchers"]), name)
            XCTAssertEqual(arr(rv.gains, n), ints(e["gains"]), name)
            XCTAssertEqual(arr(rv.after, n), ints(e["after"]), name)
            XCTAssertEqual(landsOf(rv.landings), lands(e["landings"]), name)
            XCTAssertEqual(rv.out, strsInt(e["out"]), name)
            XCTAssertEqual(rv.roundWinner, RulesFixture.int(e["roundWinner"]), name)
            XCTAssertEqual(rv.nextStarter, RulesFixture.optInt(e["nextStarter"]), name)
            XCTAssertEqual(rv.winner, RulesFixture.optInt(e["winner"]), name)
            if let low = e["lowest"] { XCTAssertEqual(rv.lowest, strsInt(low), name) }

            // the same case through the real-cards scoreboard's door: the hand totals alone
            var g2 = Yaniv.Game(players: n, opts: opts(c["opts"])), sums: [Int: Int] = [:]
            for i in 0..<n { g2.players[i].total = totals[i]; g2.players[i].out = out.contains(i); if !out.contains(i) { sums[i] = Yaniv.sum(hands[i]) } }
            let r2 = g2.scoreFromSums(caller: caller, sums: sums)
            XCTAssertEqual(arr(r2.gains, n), ints(e["gains"]), "sums: \(name)")
            XCTAssertEqual(arr(r2.after, n), ints(e["after"]), "sums: \(name)")
            XCTAssertEqual(r2.assaf, e["assaf"] as? Bool, "sums: \(name)")
            XCTAssertEqual(r2.out, strsInt(e["out"]), "sums: \(name)")
            XCTAssertEqual(r2.winner, RulesFixture.optInt(e["winner"]), "sums: \(name)")
        }
    }
    private func strsInt(_ v: Any?) -> [Int] { (v as? [Any] ?? []).map { ($0 as! NSNumber).intValue } }

    // MARK: the scripted game

    static func action(_ code: String) -> Yaniv.Action {
        switch code.first! {
        case "Y": return .yaniv
        case "D": return .takeDeck
        case "S": return .slap
        case "N": return .noSlap
        case "T": return .throwCards(code.dropFirst(2).split(separator: ",").map(String.init))
        default: return .takeTable(String(code.dropFirst(2)))
        }
    }
    static func restOfDeck(_ top: [String]) -> [String] { top + Yaniv.fullDeck().filter { !top.contains($0) } }

    func testTheScriptedGame() throws {
        let d = try RulesFixture.load("yaniv-rules.json")
        let s = d["script"] as! [String: Any]
        var g = Yaniv.Game(players: RulesFixture.int(s["players"]), opts: opts(s["opts"]))
        g.starter = RulesFixture.int(s["starter"])
        try g.deal(Self.restOfDeck(strs(s["deckTop"])))
        for (i, st) in RulesFixture.objs(s["steps"]).enumerated() {
            let why = "step \(i) \(st["a"] ?? "")"
            XCTAssertEqual(g.turn, RulesFixture.int(st["p"]), why)
            let snap = g
            if st["error"] as? Bool == true {
                XCTAssertThrowsError(try g.apply(Self.action(st["a"] as! String)), "\(why) should be refused: \(st["why"] ?? "")")
                XCTAssertEqual(g, snap, "\(why): a refused move changed the game")
                continue
            }
            let ev = try g.apply(Self.action(st["a"] as! String))
            guard let e = st["expect"] as? [String: Any] else { continue }
            if let p = e["phase"] as? String { XCTAssertEqual(g.phase.rawValue, p, why) }
            if let c = e["slapCard"] as? String { XCTAssertEqual(g.slapCard, c, why) }
            if let p = e["prev"] { XCTAssertEqual(g.prev?.cards, strs(p), why) }
            if let b = e["buried"] { XCTAssertEqual(g.buried, strs(b), why) }
            if let h = e["hand0"] { XCTAssertEqual(g.players[0].hand, strs(h), why) }
            if let h = e["hand1"] { XCTAssertEqual(g.players[1].hand, strs(h), why) }
            if let rv = e["reveal"] as? [String: Any] {
                guard case .reveal(let r)? = ev.first else { return XCTFail("\(why): no reveal") }
                XCTAssertEqual(r.assaf, rv["assaf"] as? Bool, why)
                XCTAssertEqual(arr(r.gains, 2), ints(rv["gains"]), why)
                XCTAssertEqual(arr(r.after, 2), ints(rv["after"]), why)
                XCTAssertEqual(r.roundWinner, RulesFixture.int(rv["roundWinner"]), why)
            }
        }
    }

    // MARK: the recorded whole games

    func testTheRecordedGamesReplayToTheSameScores() throws {
        let d = try RulesFixture.load("yaniv-games.json")
        let games = RulesFixture.objs(d["games"])
        XCTAssertEqual(games.count, 6)
        for rec in games {
            let n = RulesFixture.int(rec["players"]), seed = RulesFixture.int(rec["seed"])
            var g = Yaniv.Game(players: n, opts: opts(rec["opts"]))
            g.starter = RulesFixture.int(rec["firstStarter"])
            for (ri, R) in RulesFixture.objs(rec["rounds"]).enumerated() {
                let why = "game \(seed) round \(ri)"
                var reshuffles = (R["reshuffles"] as? [Any] ?? []).map { strs($0) }
                XCTAssertEqual(g.starter, RulesFixture.int(R["starter"]), "\(why) starter")
                try g.deal(strs(R["deck"]))
                var last: Yaniv.Reveal?
                for m in strs(R["moves"]) {
                    XCTAssertEqual(g.turn, Int(String(m.first!)), "\(why) turn")
                    let ev: [Yaniv.Event]
                    do { ev = try g.apply(Self.action(String(m.dropFirst())), reshuffle: { _ in reshuffles.isEmpty ? [] : reshuffles.removeFirst() }) }
                    catch { return XCTFail("\(why) move \(m) refused: \(error) phase \(g.phase) deck \(g.deck.count) buried \(g.buried.count)") }
                    if case .reveal(let r)? = ev.first { last = r }
                }
                let x = R["result"] as! [String: Any], r = try XCTUnwrap(last, why)
                XCTAssertEqual(r.caller, RulesFixture.int(x["caller"]), why)
                XCTAssertEqual(arr(r.sums, n), ints(x["sums"]), "\(why) sums")
                XCTAssertEqual(r.assaf, x["assaf"] as? Bool, why)
                XCTAssertEqual(r.catchers, strsInt(x["catchers"]), why)
                XCTAssertEqual(arr(r.gains, n), ints(x["gains"]), "\(why) gains")
                XCTAssertEqual(arr(r.after, n), ints(x["after"]), "\(why) after")
                XCTAssertEqual(landsOf(r.landings), lands(x["landings"]), "\(why) landings")
                XCTAssertEqual(r.out, strsInt(x["out"]), "\(why) out")
                XCTAssertEqual(r.nextStarter, RulesFixture.optInt(x["nextStarter"]), "\(why) next")
            }
            XCTAssertEqual(g.winner, RulesFixture.optInt(rec["winner"]), "game \(seed) winner")
        }
    }
}
