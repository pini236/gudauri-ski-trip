import SwiftUI
import GudiDomain

/// Fixed states for the screenshots only (`game:yaniv_table` and the others in `qa/shots/games-review.txt`): a seeded deal, hands
/// written by hand, the clock of the wheels frozen. No sound, no haptics, nothing saved, no measurement event.
extension YanivModel {
    func applyQA(_ state: String) {
        guard !qaApplied else { return }
        qaApplied = true
        samples.muted = true // screenshots: no sound
        setup = Setup(); setup.seats = 4
        game = Yaniv.Game(players: 4)
        var rnd = Yaniv.Mulberry(seed: 7)
        game.starter = 0
        try? game.deal(Yaniv.shuffle(Yaniv.fullDeck()) { rnd.next() })
        let totals = [64, 112, 35, 150]
        for i in 0..<4 { game.players[i].total = totals[i] }
        settled = totals.map(Double.init)
        turning = [:]; selected = []; reveal = nil; scoreDone = false
        let now = Date(); qaNow = now
        switch state {
        case "wheels", "reveal":
            // seat 0 calls on 3 and seat 2 holds 3: an Assaf, so the caller takes 33 and seat 2 none
            game.players[0].hand = ["AS", "2H"]
            game.players[1].hand = ["KD", "7C", "3S"]
            game.players[2].hand = ["AD", "2C"]
            game.players[3].hand = ["TC", "4D"]
            let r = game.scoreRound(caller: 0)
            reveal = r; stage = .reveal
            if state == "reveal" {
                scoreDone = true
                for (p, a) in r.after { settled[p] = Double(a) }
            } else {
                for (p, b) in r.before { settled[p] = Double(b) }
                for p in r.order {
                    guard let b = r.before[p], let g = r.gains[p], g > 0 else { continue }
                    let run = YanivWheels.Run(from: Double(b), to: Double(b + g), style: (p == r.caller && r.assaf) ? .assaf : .up)
                    turning[p] = Turning(run: run, start: now.addingTimeInterval(-0.55 * run.total))
                }
            }
        case "end":
            let end = [210, 120, 35, 160]
            for i in 0..<4 { game.players[i].total = end[i] }
            game.players[0].out = true
            game.phase = .gameover; game.winner = 2
            settled = end.map(Double.init)
            stage = .over
        case "flight":
            // a bot's throw in the air (I-60): seat 1 threw its first card, held 90 ms after it left the fan
            stage = .playing
            let c = game.players[1].hand.removeFirst()
            game.cur = Yaniv.Group(kind: .single, cards: [c], by: 1)
            game.turn = 1; game.phase = .take
            line = S.yanivTurnOf(name: name(1))
            flights = [Flight(seat: 1, kind: .botThrow, cards: [c], start: now.addingTimeInterval(-0.09))]
        case "take":
            // a bot's take from the pile held face up on its seat (I-64): seat 1 threw, then took the open card
            stage = .playing
            let c = game.players[1].hand.removeFirst()
            let thrown = Yaniv.Group(kind: .single, cards: [c], by: 1)
            let before = game.prev?.cards ?? []
            if let t = before.first {
                game.players[1].hand.append(t)
                game.prev = thrown; game.cur = nil; game.turn = 2; game.phase = .throwing
                line = S.yanivTurnOf(name: name(2))
                flights = [Flight(seat: 1, kind: .takePile, cards: [t], start: now.addingTimeInterval(-0.42), prevBefore: before, curBefore: [c])]
            }
        default: // "table": mid-hand, my turn, one card chosen
            stage = .playing
            line = S.yanivYourTurn
            if let c = game.players[0].hand.first { selected = [c] }
        }
    }
}
