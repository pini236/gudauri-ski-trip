import Foundation
import GudiDomain

/// The results of Yaniv and אליאס on this phone (round 2 of the games page, `tools/fixtures/games-status.json`): counters
/// only, beside the other game records, read by the tile's status line. **Never sent, never in a measurement event, never in
/// Sentry or `submit_score`** (decision 55, architect condition 6). Cleared with the settings' reset of game data
/// (`Bests.reset`) and with the app. The keys start with "games_page." like the page's other choices.
@MainActor
enum GameRecords {
    private static let yanivKey = "games_page.record.yaniv"
    private static let aliasKey = "games_page.record.alias"
    /// The games that had a `game_start` on this phone: the `חדש` stamp ends there (not when the tile is only opened).
    private static let startedKey = "games_page.started"

    static func yaniv() -> GamesStatus.Yaniv { read(yanivKey) ?? .init() }
    static func alias() -> GamesStatus.Alias { read(aliasKey) ?? .init() }

    static func updateYaniv(_ f: (inout GamesStatus.Yaniv) -> Void) { var r = yaniv(); f(&r); write(r, yanivKey) }
    static func updateAlias(_ f: (inout GamesStatus.Alias) -> Void) { var r = alias(); f(&r); write(r, aliasKey) }

    static func started() -> [String] { UserDefaults.standard.stringArray(forKey: startedKey) ?? [] }
    /// The tile id (`yaniv`, `alias`) at the game's own `game_start`.
    static func markStarted(_ game: String) {
        var s = started()
        guard !s.contains(game) else { return }
        s.append(game); UserDefaults.standard.set(s, forKey: startedKey)
    }

    static func record(_ game: String) -> GamesStatus.Record {
        switch game {
        case "yaniv": .yaniv(yaniv())
        case "alias": .alias(alias())
        default: .none
        }
    }

    static func reset() {
        for k in [yanivKey, aliasKey, startedKey] { UserDefaults.standard.removeObject(forKey: k) }
    }

    private static func read<T: Decodable>(_ key: String) -> T? {
        UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode(T.self, from: $0) }
    }
    private static func write<T: Encodable>(_ v: T, _ key: String) {
        if let d = try? JSONEncoder().encode(v) { UserDefaults.standard.set(d, forKey: key) }
    }
}
