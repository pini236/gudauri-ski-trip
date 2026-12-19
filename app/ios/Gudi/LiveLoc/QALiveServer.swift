import Foundation
import GudiDomain

/// The screenshots' stand-in for the live location server (`-qa.live <words>` with `-qa.group`): made-up people of the
/// pretend group `g1` standing beside real stations (Kudebi top, Sadzele bottom, New Gudauri top). Never the live server.
/// Words: `card` (no share of mine: the card), `paused`, `stale` (one member 4 minutes old), `over` (my consent ended),
/// `crowd` (two touching), `joined`, `noperm`, `outside` (lines only). Round 3 card (with `+group=two`): `card` (both groups due),
/// `uncheck` (one row unchecked), `zero` (none checked), `press` (the scene presses the button), `fail` (g2's consent fails, GL25),
/// `later` (g1 shared, g2 due: the later card, GL26).
final class QALiveServer: LiveServer, @unchecked Sendable {
    private let seed: String
    private let lock = NSLock()
    private var paused: Bool
    private var consented: Bool
    init(seed: String) {
        self.seed = seed
        paused = seed.contains("paused")
        consented = !seed.contains("card")
    }

    private var over: Bool { seed.contains("over") }

    func consent(_ groupId: String) async throws -> Date? {
        // `fail`: the second group's consent fails (GL25, a partial failure)
        if seed.contains("fail"), groupId == "g2" { throw ServerError("offline", 0) }
        lock.withLock { consented = true; paused = false }
        return Date().addingTimeInterval(30 * 86_400)
    }
    func pause(_ groupId: String?, paused p: Bool) async throws -> Int { lock.withLock { paused = p }; return 1 }
    func withdraw(_ groupId: String) async throws { lock.withLock { consented = false } }
    func block(_ userId: String) async throws {}
    func unblock(_ userId: String) async throws {}
    func write(latE4: Int, lonE4: Int, accM: Int) async throws {}

    func points() async throws -> [LivePoint] {
        let (c, p) = lock.withLock { (consented, paused) }
        guard c, !p, !over else { return [] }
        let now = Date()
        func pt(_ u: String, _ lat: Double, _ lon: Double, _ age: Double) -> LivePoint {
            LivePoint(userId: u, latE4: Int((lat * 1e4).rounded()), lonE4: Int((lon * 1e4).rounded()), accM: 20, updatedAt: now.addingTimeInterval(-age))
        }
        var out = [pt("me", 42.4817, 44.4981, 3),          // New Gudauri top
                   pt("u2", 42.4970, 44.5075, 8),          // Kudebi top
                   pt("u3", 42.4967, 44.4988, seed.contains("stale") ? 240 : 20)]  // Sadzele bottom
        if seed.contains("crowd") { out.append(pt("u4", 42.4971, 44.5077, 12)) }
        return out
    }

    func shares(_ groupIds: [String]) async throws -> [LiveShareRow] {
        let (c, p) = lock.withLock { (consented, paused) }
        let until = over ? Date().addingTimeInterval(-3600) : Date().addingTimeInterval(30 * 86_400)
        var rows: [LiveShareRow] = []
        for g in groupIds where g == "g1" {
            if c { rows.append(LiveShareRow(userId: "me", groupId: g, consentUntil: until, paused: p)) }
            for u in ["u2", "u3", "u4"] { rows.append(LiveShareRow(userId: u, groupId: g, consentUntil: until, paused: false)) }
        }
        return rows
    }

    func blocks() async throws -> [String] { [] }
}
