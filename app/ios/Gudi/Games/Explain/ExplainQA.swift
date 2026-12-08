import SwiftUI
import GudiDomain

/// Fixed states for the screenshots only (`game:explain_clock` and the others in `qa/shots/games-review.txt`): the settings and
/// the game live in memory only, the clock is held at one position. No sound, no haptics, nothing saved, no measurement event.
extension ExplainModel {
    func applyQA(_ state: String) {
        guard !qaApplied else { return }
        qaApplied = true
        let word = "קרקס"
        settings.teams = ["orange", "blue", "green"]
        settings.target = 30
        game = ExplainGame(teams: 3, target: 30)
        shown = [0, 0, 0]
        next = game?.nextRound()
        self.word = word
        paused = false
        switch state {
        case "setupf":
            // board E5: the setup on the forehead (mode, packs, clock and the game's picture)
            settings.mode = "forehead"
            game = nil
            phase = .setup
        case "forehead":
            settings.mode = "forehead"
            qaProgress = 0.4
            phase = .round
        case "review", "ready", "end", "pick":
            // three rounds counted: the stamp cards with their wheels, the first team past its first station (`review` is the
            // old name of the ready screen's shot); `end`: the first team at the summit
            let words = state == "end" ? [30, 17, 9] : [12, 7, 3]
            for (t, n) in words.enumerated() {
                lastEvents = game?.applyRound(ExplainRound(team: t, kind: .normal, words: Array(repeating: ExplainWord(.ok), count: n)), rule: rule) ?? []
            }
            shown = game?.teams.map(\.score) ?? [0, 0, 0]
            next = game?.nextRound()
            // `pick`: the first station queued a word for all (an open round), shown as the round with the teams to pick
            phase = state == "end" ? .end : state == "pick" ? .round : .hand
        case "words":
            // the round's review: right, skipped (one costs) and the last word taken by the blue team
            settings.rule = "minus"
            played = [ExplainPlayed(text: "מגלשה", word: ExplainWord(.ok)), ExplainPlayed(text: "חצ'אפורי", word: ExplainWord(.ok)),
                      ExplainPlayed(text: "רכבל", word: ExplainWord(.skip)), ExplainPlayed(text: "שלג טרי", word: ExplainWord(.ok)),
                      ExplainPlayed(text: "קרקס", word: ExplainWord(.last, by: 1))]
            phase = .review
        default: // "clock"
            settings.mode = "pass"
            settings.seconds = 60
            qaProgress = 0.62
            played = [ExplainPlayed(text: "x", word: ExplainWord(.ok)), ExplainPlayed(text: "y", word: ExplainWord(.ok)), ExplainPlayed(text: "z", word: ExplainWord(.skip))]
            phase = .round
        }
    }
}
