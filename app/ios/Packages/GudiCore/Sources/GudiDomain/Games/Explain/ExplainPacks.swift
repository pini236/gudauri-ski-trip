import Foundation

/// The word packs of the explaining game: the file `content/games/explain/packs.he.json`, the one source, copied into the app
/// by `tools/build-games-data.py` (never fetched). The deck draws from `words` and `maybe`.
public struct ExplainPack: Codable, Equatable, Sendable, Identifiable {
    public let id: String
    public let name: String
    public let taste: [String]
    public let words: [String]
    public let maybe: [String]?
    /// Every word of the pack, in file order (the order the saved deck's indexes refer to).
    public var all: [String] { words + (maybe ?? []) }
}

public struct ExplainPackFile: Codable, Equatable, Sendable {
    public let schema: Int
    public let packs: [ExplainPack]

    public static func decode(_ data: Data) throws -> ExplainPackFile { try JSONDecoder().decode(ExplainPackFile.self, from: data) }

    /// The packs a player can switch on: every pack but the two that serve the rules (verbs for the mime round, hard for the
    /// second station's open word) stay selectable too, as in the prototype, so this is simply all of them in file order.
    public var byId: [String: [String]] { Dictionary(uniqueKeysWithValues: packs.map { ($0.id, $0.all) }) }
}
