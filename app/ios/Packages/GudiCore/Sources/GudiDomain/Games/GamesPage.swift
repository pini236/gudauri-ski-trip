import Foundation

/// The games page tile rule (seven games, six outside Hebrew), the same on both apps and held by
/// `tools/fixtures/games-page-tiles.json`: the card is the game played last (merge with no history), the grid is the rest in
/// the default order, an odd grid makes the last tile a full-width row, and above text scale 1.3 every tile is a row.
public enum GamesPage {
    public static let defaultOrder = ["merge", "yaniv", "alias", "descent", "school", "snowball", "fresh"]
    /// The games that carry the `חדש` stamp until their first play.
    public static let newGames = ["yaniv", "alias"]

    public struct Layout: Equatable, Sendable {
        public let count: Int
        public let card: String
        public let grid: [String]
        public let columns: Int
        public let wideTail: String?
        public let newStamp: [String]
    }

    /// The games offered in a language: `alias` (the explaining game) in Hebrew only.
    public static func available(lang: String) -> [String] {
        defaultOrder.filter { $0 != "alias" || lang == "he" }
    }

    public static func layout(lang: String, last: String?, played: [String], fontScale: Double) -> Layout {
        let all = available(lang: lang)
        let card = last.flatMap { all.contains($0) ? $0 : nil } ?? "merge"
        let grid = all.filter { $0 != card }
        let columns = fontScale > 1.3 ? 1 : 2
        let wide = columns == 2 && grid.count % 2 == 1 ? grid.last : nil
        return Layout(count: all.count, card: card, grid: grid, columns: columns, wideTail: wide,
                      newStamp: newGames.filter { all.contains($0) && !played.contains($0) })
    }
}
