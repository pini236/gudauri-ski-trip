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
        next = ExplainNext(kind: .normal, team: 0)
        self.word = word
        paused = false
        switch state {
        case "forehead":
            settings.mode = "forehead"
            qaProgress = 0.4
            phase = .round
        case "review":
            // three rounds counted: the stamp cards with their wheels, the first team past its first station
            let words = [12, 7, 3]
            for (t, n) in words.enumerated() {
                lastEvents = game?.applyRound(ExplainRound(team: t, kind: .normal, words: Array(repeating: ExplainWord(.ok), count: n)), rule: rule) ?? []
            }
            shown = game?.teams.map(\.score) ?? [0, 0, 0]
            next = ExplainNext(kind: .normal, team: 1)
            phase = .between
        default: // "clock"
            settings.mode = "pass"
            settings.seconds = 60
            qaProgress = 0.62
            played = [ExplainPlayed(text: "x", word: ExplainWord(.ok)), ExplainPlayed(text: "y", word: ExplainWord(.ok)), ExplainPlayed(text: "z", word: ExplainWord(.skip))]
            phase = .round
        }
    }
}
