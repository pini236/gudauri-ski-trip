import Foundation
import GudiDomain

/// What the explaining game keeps on the phone: the last settings and the word decks (so a word does not repeat until
/// its pack is used up, across restarts). **App-private and excluded from backup** (architect condition 2): a file in
/// Application Support, never in Documents, never synced. Team names and words played are never stored or measured.
struct ExplainSettings: Codable, Equatable {
    var mode = "pass" // pass | forehead
    var teams = ["orange", "blue"]
    var target = 15
    var rule = "three"
    var seconds = 45
    var packs = ["general", "ski", "georgia"]
    var flipped = false
}

struct ExplainSaved: Codable {
    var settings = ExplainSettings()
    var decks: [String: ExplainDeckState] = [:]
}

enum ExplainStore {
    nonisolated private static func fileURL(create: Bool) -> URL? {
        guard var dir = try? FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: create) else { return nil }
        dir.appendPathComponent("explain", isDirectory: true)
        if create {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            var v = URLResourceValues(); v.isExcludedFromBackup = true
            try? dir.setResourceValues(v)
        }
        return dir.appendingPathComponent("state.json")
    }

    nonisolated static func load() -> ExplainSaved {
        guard let u = fileURL(create: false), let d = try? Data(contentsOf: u), let s = try? JSONDecoder().decode(ExplainSaved.self, from: d) else { return ExplainSaved() }
        return s
    }

    nonisolated static func save(_ s: ExplainSaved) {
        guard let u = fileURL(create: true), let d = try? JSONEncoder().encode(s) else { return }
        try? d.write(to: u, options: .atomic)
        var f = u; var v = URLResourceValues(); v.isExcludedFromBackup = true
        try? f.setResourceValues(v)
    }

    /// The settings' reset of game data: the saved state goes (settings and decks start fresh).
    nonisolated static func discardGame() {
        if let u = fileURL(create: false) { try? FileManager.default.removeItem(at: u) }
    }

    /// The packs, copied into the app by `tools/build-games-data.py` (the one source `content/games/explain/packs.he.json`).
    nonisolated static func loadPacks() -> ExplainPackFile? {
        guard let u = Bundle.main.url(forResource: "packs.he", withExtension: "json", subdirectory: "Data/games/explain"),
              let d = try? Data(contentsOf: u) else { return nil }
        return try? ExplainPackFile.decode(d)
    }

    /// The game is offered in Hebrew only (the words and rules are Hebrew).
    static func available(_ lang: Lang) -> Bool { lang == .he }
}
