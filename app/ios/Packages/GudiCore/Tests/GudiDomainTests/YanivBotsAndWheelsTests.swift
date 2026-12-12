import XCTest
@testable import GudiDomain

final class YanivBotsAndWheelsTests: XCTestCase {
    /// Plays whole games with the bots, as the app does, and checks what must always hold: the 54 cards are all there, no illegal
    /// state, and every game ends (the reference runs 1,200; the phone's suite plays 120).
    func testRandomGamesKeepTheDeckWholeAndEnd() throws {
        let setups: [(seats: Int, o: (inout Yaniv.Options) -> Void)] = [
            (2, { $0.limit = 100 }), (3, { _ in }), (4, { $0.yanivAt = 5; $0.limit = 100 }),
            (6, { $0.handSize = 7; $0.limit = 100 }), (3, { $0.jokerInSets = true; $0.landings = .fifties; $0.limit = 100 }),
            (3, { $0.lowestZero = false; $0.penalty = 25; $0.slapdown = false; $0.landings = .off; $0.limit = 100; $0.openCard = false }),
        ]
        var assafs = 0, rounds = 0
        for seed in 1...120 {
            let su = setups[seed % setups.count]
            var o = Yaniv.Options(); su.o(&o)
            var rng = Yaniv.Mulberry(seed: UInt32(seed))
            var g = Yaniv.Game(players: su.seats, opts: o)
            var mem = Array(repeating: YanivBots.Mem(), count: su.seats)
            g.starter = Int(rng.next() * Double(su.seats))
            var guardCount = 0
            while g.winner == nil {
                try g.deal(Yaniv.shuffle(Yaniv.fullDeck()) { rng.next() })
                XCTAssertTrue(whole(g), "seed \(seed) after the deal")
                var done = false
                while !done {
                    guardCount += 1
                    guard guardCount < 40_000 else { return XCTFail("seed \(seed) does not end") }
                    let a = YanivBots.move(g, g.turn, YanivBots.persona(g.turn), { rng.next() }, &mem[g.turn])
                    let ev = try g.apply(a, reshuffle: { Yaniv.shuffle($0) { rng.next() } })
                    XCTAssertTrue(whole(g), "seed \(seed) card count")
                    if case .reveal(let r)? = ev.first { done = true; rounds += 1; if r.assaf { assafs += 1 } }
                }
            }
            XCTAssertNotNil(g.winner)
        }
        XCTAssertGreaterThan(assafs, 0); XCTAssertGreaterThan(rounds, 120)
    }
    private func whole(_ g: Yaniv.Game) -> Bool {
        if g.phase == .reveal || g.phase == .gameover { return true }   // after a call the hands of seats that just went out are not dealt again
        var all = g.deck + g.buried
        if let p = g.prev { all += p.cards }
        if let c = g.cur { all += c.cards }
        for p in g.active() { all += g.players[p].hand }
        return all.sorted() == Yaniv.fullDeck().sorted()
    }

    func testTheShuffleKeepsEveryCard() {
        var rng = Yaniv.Mulberry(seed: 7)
        let d = Yaniv.shuffle(Yaniv.fullDeck()) { rng.next() }
        XCTAssertEqual(d.sorted(), Yaniv.fullDeck().sorted())
        XCTAssertNotEqual(d, Yaniv.fullDeck())
    }

    func testAnIllegalThrowChangesNothing() throws {
        var g = Yaniv.Game(players: 2)
        var rng = Yaniv.Mulberry(seed: 3)
        try g.deal(Yaniv.shuffle(Yaniv.fullDeck()) { rng.next() })
        let snap = g
        XCTAssertThrowsError(try g.apply(.throwCards(["X1", "X2", "AS"])))
        XCTAssertThrowsError(try g.apply(.takeDeck))
        XCTAssertEqual(g, snap)
    }

    // MARK: the number wheels

    func testWheelsShowTheNumberAndCarryOnlyAtTheNine() {
        XCTAssertEqual(YanivWheels.positions(47, wheels: 3).map { Int($0) % 10 }, [7, 4, 0])
        XCTAssertEqual(YanivWheels.positions(168, wheels: 3).map { Int($0) % 10 }, [8, 6, 1])
        // 39.5: the units sit between 9 and 0, the tens wheel moves with it; 38.5 leaves the tens alone
        let a = YanivWheels.positions(38.5), b = YanivWheels.positions(39.5)
        XCTAssertEqual(a[1], 3, accuracy: 1e-9)
        XCTAssertEqual(b[1], 3.5, accuracy: 1e-9)
    }

    func testThePaleZero() {
        XCTAssertTrue(YanivWheels.isPale(wheel: 2, value: 47))
        XCTAssertFalse(YanivWheels.isPale(wheel: 1, value: 47))
        XCTAssertFalse(YanivWheels.isPale(wheel: 0, value: 0))
    }

    func testOneWheelPerDigitAndNoLeadingZeros() {
        XCTAssertEqual(YanivWheels.count(0), 2)
        XCTAssertEqual(YanivWheels.count(47), 2)
        XCTAssertEqual(YanivWheels.count(99), 2)
        XCTAssertEqual(YanivWheels.count(100), 3)
        XCTAssertEqual(YanivWheels.count(133), 3)
        XCTAssertEqual(YanivWheels.count(-5), 2)
        // 7: the tens wheel sits at index 0, blank; the units always print, 0 included
        XCTAssertTrue(YanivWheels.shown(wheel: 0, index: 0))
        XCTAssertFalse(YanivWheels.shown(wheel: 1, index: 0))
        XCTAssertTrue(YanivWheels.shown(wheel: 1, index: 4))
        // 100: the tens wheel's index is 10, a real 0
        let p = YanivWheels.positions(100, wheels: 3)
        XCTAssertTrue(YanivWheels.shown(wheel: 1, index: Int(p[1].rounded(.down))))
        XCTAssertTrue(YanivWheels.shown(wheel: 2, index: Int(p[2].rounded(.down))))
        XCTAssertTrue(YanivWheels.danger(total: 151, limit: 200))
        XCTAssertFalse(YanivWheels.danger(total: 150, limit: 200))
    }

    func testARunStartsEndsAndPassesItsStopByAFifth() {
        let r = YanivWheels.Run(from: 47, to: 54)
        XCTAssertEqual(r.value(at: 0), 47)
        XCTAssertEqual(r.value(at: r.total + 1), 54)
        XCTAssertEqual(r.value(at: r.turnTime - 1e-6), 54.2, accuracy: 0.01)          // over the stop, then it falls back
        XCTAssertEqual(r.turnTime, 0.3 + 0.018 * 7, accuracy: 1e-9)
        XCTAssertEqual(YanivWheels.Run(from: 0, to: 200).turnTime, 1.0, "at most a second")
        let a = YanivWheels.Run(from: 5, to: 35, style: .assaf)
        XCTAssertEqual(a.turnTime, 0.93, accuracy: 1e-9)                                // 31 ms per point, an even pace
        XCTAssertEqual(a.value(at: 0.465), 20, accuracy: 1e-6)
        let b = YanivWheels.Run(from: 200, to: 100, style: .backward)
        XCTAssertEqual(b.turnTime, 1.0, accuracy: 1e-9)
        XCTAssertEqual(b.value(at: 2), 100)
    }

    func testTheMarksOfTheStrip() {
        XCTAssertEqual(YanivWheels.leaders(totals: [47, 133, 12, 168, 48], out: [false, false, false, false, false]), [2])
        XCTAssertEqual(YanivWheels.leaders(totals: [10, 10, 5], out: [false, false, true]), [0, 1])
        XCTAssertEqual(YanivWheels.leaders(totals: [0, 0, 0], out: [false, false, false]), [], "nobody leads at the deal")
        XCTAssertEqual(YanivWheels.places(totals: [47, 12, 47, 5], out: [false, false, false, true]), [2, 1, 2, 4])
        XCTAssertTrue(YanivWheels.inLast50(total: 168, limit: 200))
        XCTAssertFalse(YanivWheels.inLast50(total: 150, limit: 200))
        XCTAssertEqual(YanivWheels.progress(total: 100, limit: 200), 0.5)
        XCTAssertEqual(YanivWheels.stripNumeralSize(seats: 5), 29)
    }

    func testNameSets() {
        for l in Lang.allCases {
            for s in YanivNames.SetId.allCases {
                let ns = YanivNames.names(s, l)
                XCTAssertEqual(ns.count, 5, "\(s) \(l)")
                XCTAssertTrue(ns.allSatisfy { $0.count <= YanivNames.maxLength && !$0.isEmpty })
                // decision 55: nobody from the group or the trip
                for banned in ["Yehuda", "Dubi", "Sharulik", "Moishi", "Pini", "יהודה", "דובי", "פיני", "משה", "דוד"] { XCTAssertFalse(ns.contains(banned), "\(s) \(l)") }
            }
        }
        XCTAssertEqual(YanivNames.names(.language, .he)[0], "נועה")
        XCTAssertEqual(YanivNames.picker(.ka).count, 5)
        XCTAssertEqual(YanivNames.picker(.he).count, 6)
        XCTAssertEqual(YanivNames.shown(typed: "  ", set: .ski, lang: .en, bot: 1, fallback: "Player 3"), "Glacier")
        XCTAssertEqual(YanivNames.shown(typed: nil, set: .ski, lang: .en, bot: nil, fallback: "Player 3"), "Player 3")
        XCTAssertEqual(YanivNames.shown(typed: "0123456789ABCDEFGH", set: .ski, lang: .en, bot: 1, fallback: "x").count, 14)
    }
}
