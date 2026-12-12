import XCTest
@testable import GudiDomain

/// The tile status rule against the shared fixture `tools/fixtures/games-status.json`, the results it reads, and the cloth rise.
final class GamesStatusTests: XCTestCase {
    func testStatusRule() throws {
        let f = try RulesFixture.load("games-status.json")
        let cases = RulesFixture.objs(f["cases"])
        XCTAssertFalse(cases.isEmpty)
        for c in cases {
            let game = c["game"] as! String
            let rec = c["record"] as! [String: Any]
            let record: GamesStatus.Record
            switch game {
            case "yaniv":
                record = .yaniv(.init(played: RulesFixture.int(rec["played"]), phonePlayed: RulesFixture.int(rec["phonePlayed"]),
                                      phoneWins: RulesFixture.int(rec["phoneWins"])))
            case "alias":
                record = .alias(.init(played: RulesFixture.int(rec["played"]), lastRoundWords: RulesFixture.optInt(rec["lastRoundWords"])))
            default:
                record = .none
            }
            let e = c["expect"] as! [String: Any]
            let l = GamesStatus.line(game: game, inProgress: c["inProgress"] as! Bool, record: record, hasBest: c["hasBest"] as! Bool)
            let name = "\(game) \(c["note"] ?? "")"
            XCTAssertEqual(l.key, e["key"] as! String, name)
            XCTAssertEqual(l.args, (e["args"] as! [Any]).map { RulesFixture.int($0) }, name)
        }
    }

    func testStamp() throws {
        let f = try RulesFixture.load("games-status.json")
        for s in RulesFixture.objs(f["stamp"]) {
            let game = s["game"] as! String, started = s["started"] as! Bool
            XCTAssertEqual(GamesStatus.stamp(game: game, started: started), s["stamp"] as! Bool, "\(game) \(started)")
            // the page's layout stamps the same games: `played` there is the list of games that had a game_start
            let l = GamesPage.layout(lang: "he", last: nil, played: started ? [game] : [], fontScale: 1)
            XCTAssertEqual(l.newStamp.contains(game), s["stamp"] as! Bool, "\(game) \(started)")
        }
    }

    /// Every key the rule can give is a text of the app (`best` is the older games' own line).
    func testKeysExist() throws {
        let f = try RulesFixture.load("games-status.json")
        let strings = try RulesFixture.loadAt("i18n/strings.json")["strings"] as! [String: Any]
        let mine = [GamesStatus.midgame, GamesStatus.yanivWon, GamesStatus.yanivPlayed, GamesStatus.aliasWords, GamesStatus.fresh]
        for key in (f["keys"] as! [String: Any]).keys.sorted() where key != "app.games_new" {
            XCTAssertTrue(mine.contains(key), key)
        }
        for key in mine + ["app.games_new"] { XCTAssertNotNil(strings[key], key) }
    }

    /// The architect's points: the win is the engine's winner, real cards count only as played, a tie the engine gave to
    /// another seat is a loss, and a game the player left counts nowhere (nothing is called).
    func testYanivRecord() {
        var r = GamesStatus.Yaniv()
        r.finished(againstPhone: true, humanWon: true)
        r.finished(againstPhone: true, humanWon: false)
        r.finished(againstPhone: false, humanWon: false)
        XCTAssertEqual(r, GamesStatus.Yaniv(played: 3, phonePlayed: 2, phoneWins: 1))
        XCTAssertEqual(GamesStatus.line(game: "yaniv", inProgress: false, record: .yaniv(r), hasBest: false), GamesStatus.Line(GamesStatus.yanivWon, [1, 2]))
        let left = GamesStatus.Yaniv()
        XCTAssertEqual(GamesStatus.line(game: "yaniv", inProgress: false, record: .yaniv(left), hasBest: false), GamesStatus.Line(GamesStatus.fresh))
        // a result of another game never leaks into a tile
        XCTAssertEqual(GamesStatus.line(game: "alias", inProgress: false, record: .yaniv(r), hasBest: false), GamesStatus.Line(GamesStatus.fresh))
        XCTAssertEqual(GamesStatus.line(game: "merge", inProgress: true, record: .none, hasBest: true), GamesStatus.Line(GamesStatus.best))
    }

    /// How a record changes, against the fixture's `counting` cases (architect, 8.12.2026).
    func testCounting() throws {
        let f = try RulesFixture.load("games-status.json")
        let cases = RulesFixture.objs((f["counting"] as! [String: Any])["cases"])
        XCTAssertFalse(cases.isEmpty)
        for (i, c) in cases.enumerated() {
            let b = c["before"] as! [String: Any], a = c["after"] as! [String: Any], event = c["event"] as! String
            switch c["game"] as! String {
            case "yaniv":
                var r = GamesStatus.Yaniv(played: RulesFixture.int(b["played"]), phonePlayed: RulesFixture.int(b["phonePlayed"]),
                                          phoneWins: RulesFixture.int(b["phoneWins"]))
                if event == "finish" {
                    r.finished(againstPhone: c["vsPhone"] as! Bool, humanWon: (c["engineWinner"] as? String) == "human")
                }
                XCTAssertEqual(r, GamesStatus.Yaniv(played: RulesFixture.int(a["played"]), phonePlayed: RulesFixture.int(a["phonePlayed"]),
                                                    phoneWins: RulesFixture.int(a["phoneWins"])), "case \(i)")
            default:
                var r = GamesStatus.Alias(played: RulesFixture.int(b["played"]), lastRoundWords: RulesFixture.optInt(b["lastRoundWords"]))
                if event == "roundFinished" { r.roundFinished(words: RulesFixture.int(c["words"])) }
                if event == "gameFinished" { r.gameFinished() }
                XCTAssertEqual(r, GamesStatus.Alias(played: RulesFixture.int(a["played"]), lastRoundWords: RulesFixture.optInt(a["lastRoundWords"])), "case \(i)")
            }
        }
    }

    func testClothRise() {
        let tile = ClothRise.Box(x: 196, y: 420, w: 174, h: 152), screen = ClothRise.Box(x: 0, y: 0, w: 390, h: 844)
        XCTAssertEqual(ClothRise.box(from: tile, to: screen, t: 0), tile)
        XCTAssertEqual(ClothRise.box(from: tile, to: screen, t: 1), screen)
        XCTAssertEqual(ClothRise.box(from: tile, to: screen, t: -3), tile)
        XCTAssertEqual(ClothRise.box(from: tile, to: screen, t: .nan), tile)
        var last = tile
        for i in 1...40 {
            let b = ClothRise.box(from: tile, to: screen, t: Double(i) / 40)
            // it only grows, and never leaves the screen
            XCTAssertLessThanOrEqual(b.x, last.x + 1e-9); XCTAssertLessThanOrEqual(b.y, last.y + 1e-9)
            XCTAssertGreaterThanOrEqual(b.x + b.w, last.x + last.w - 1e-9); XCTAssertGreaterThanOrEqual(b.y + b.h, last.y + last.h - 1e-9)
            XCTAssertGreaterThanOrEqual(b.x, -1e-9); XCTAssertGreaterThanOrEqual(b.y, -1e-9)
            XCTAssertLessThanOrEqual(b.x + b.w, 390 + 1e-9); XCTAssertLessThanOrEqual(b.y + b.h, 844 + 1e-9)
            last = b
        }
        // the top leads: half way, the top edge has gone further than the bottom edge
        let half = ClothRise.box(from: tile, to: screen, t: 0.5)
        XCTAssertGreaterThan((tile.y - half.y) / tile.y, (half.y + half.h - tile.y - tile.h) / (844 - tile.y - tile.h))
        // a tile scrolled off the screen never gives a negative size
        let off = ClothRise.Box(x: 16, y: -300, w: 174, h: 152)
        for i in 0...20 { let b = ClothRise.box(from: off, to: screen, t: Double(i) / 20); XCTAssertGreaterThanOrEqual(b.w, 0); XCTAssertGreaterThanOrEqual(b.h, 0) }
        XCTAssertEqual(ClothRise.radius(0), 20); XCTAssertEqual(ClothRise.radius(1), 0)
        XCTAssertEqual(ClothRise.picture(0), 1); XCTAssertEqual(ClothRise.picture(0.45), 0, accuracy: 1e-9); XCTAssertEqual(ClothRise.picture(1), 0)
        XCTAssertEqual(ClothRise.shadow(0), 0); XCTAssertEqual(ClothRise.shadow(1), 0); XCTAssertEqual(ClothRise.shadow(0.5), 1)
    }
}
