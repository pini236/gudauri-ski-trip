import Foundation

/// The status line of a tile on the games page, one rule for the seven games and both apps, held by
/// `tools/fixtures/games-status.json`: a saved game in progress (Yaniv and אליאס only), then the game's result line, then
/// "not played". The results are counters kept on the phone only: never sent, never in a measurement event.
public enum GamesStatus {
    /// Yaniv on this phone: games finished, those of them against the phone, and those of them the player won.
    public struct Yaniv: Codable, Equatable, Sendable {
        public var played: Int, phonePlayed: Int, phoneWins: Int
        public init(played: Int = 0, phonePlayed: Int = 0, phoneWins: Int = 0) {
            self.played = played; self.phonePlayed = phonePlayed; self.phoneWins = phoneWins
        }
        /// A finished game. `humanWon` is the engine's own winner being the human seat (ties included, as the engine rules
        /// them); a game the player left is not finished and never comes here.
        public mutating func finished(againstPhone: Bool, humanWon: Bool) {
            played += 1
            guard againstPhone else { return }
            phonePlayed += 1
            if humanWon { phoneWins += 1 }
        }
    }

    /// אליאס on this phone: games finished, and the words guessed right in the last finished round (zero is a result).
    public struct Alias: Codable, Equatable, Sendable {
        public var played: Int
        public var lastRoundWords: Int?
        public init(played: Int = 0, lastRoundWords: Int? = nil) { self.played = played; self.lastRoundWords = lastRoundWords }
        /// A finished timed round: the words guessed right in it. A round the player quit never comes here.
        public mutating func roundFinished(words: Int) { lastRoundWords = max(0, words) }
        /// A finished game (rounds are not games).
        public mutating func gameFinished() { played += 1 }
    }

    public enum Record: Equatable, Sendable { case none, yaniv(Yaniv), alias(Alias) }

    /// The key of the line and its numbers, in the order the text names them. `best` stands for the older games' own best line.
    public struct Line: Equatable, Sendable {
        public let key: String
        public let args: [Int]
        public init(_ key: String, _ args: [Int] = []) { self.key = key; self.args = args }
    }

    public static let midgame = "app.games_midgame"
    public static let yanivWon = "app.games_yaniv_won"
    public static let yanivPlayed = "app.games_yaniv_played"
    public static let aliasWords = "app.games_alias_words"
    public static let fresh = "app.games_fresh_meta"
    public static let best = "best"

    public static func line(game: String, inProgress: Bool, record: Record, hasBest: Bool) -> Line {
        if inProgress, GamesPage.newGames.contains(game) { return Line(midgame) }
        switch game {
        case "yaniv":
            guard case .yaniv(let r) = record else { return Line(fresh) }
            if r.phonePlayed > 0 { return Line(yanivWon, [r.phoneWins, r.phonePlayed]) }
            return r.played > 0 ? Line(yanivPlayed, [r.played]) : Line(fresh)
        case "alias":
            guard case .alias(let r) = record, let words = r.lastRoundWords else { return Line(fresh) }
            return Line(aliasWords, [words])
        default:
            return Line(hasBest ? best : fresh)
        }
    }

    /// The `חדש` stamp: on the two new games until the first `game_start` of that game.
    public static func stamp(game: String, started: Bool) -> Bool { GamesPage.newGames.contains(game) && !started }
}
