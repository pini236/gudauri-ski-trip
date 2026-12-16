import Foundation

/// The live location door to the server (server/CONTRACT.md, "Live location"). The app talks to it only through this
/// protocol: [LiveServerClient] over the real client, or a stand-in in the tests and the screenshots. No call carries a
/// coordinate except `write`, and nothing here logs anything.
public protocol LiveServer: Sendable {
    /// Yes on the group's card (live_share_consent): when it ends. A second yes renews it and resumes.
    func consent(_ groupId: String) async throws -> Date?
    /// The pill (no group: every group) or one group; how many shares changed.
    func pause(_ groupId: String?, paused: Bool) async throws -> Int
    func withdraw(_ groupId: String) async throws
    func block(_ userId: String) async throws
    func unblock(_ userId: String) async throws
    /// My own point, already rounded on the phone (LiveShare.point).
    func write(latE4: Int, lonE4: Int, accM: Int) async throws
    /// Every point the server lets me see now, my own included (one call for all groups).
    func points() async throws -> [LivePoint]
    /// The shares in these groups (mine and the members'), not of someone blocked either way.
    func shares(_ groupIds: [String]) async throws -> [LiveShareRow]
    /// The users I blocked.
    func blocks() async throws -> [String]
}

public struct LiveServerClient: LiveServer {
    let c: ServerClient
    public init(_ c: ServerClient) { self.c = c }

    public func consent(_ groupId: String) async throws -> Date? {
        let o = try await c.call("live_share_consent", .obj(["group_id": .string(groupId)]))
        return o.str("consent_until").flatMap(ISOTime.parse)
    }

    public func pause(_ groupId: String?, paused: Bool) async throws -> Int {
        var body: [String: JSON?] = ["paused": JSON.bool(paused)]
        if let groupId { body["group_id"] = JSON.string(groupId) }
        return try await c.call("live_share_pause", .obj(body)).int("groups") ?? 0
    }

    public func withdraw(_ groupId: String) async throws { _ = try await c.call("live_share_withdraw", .obj(["group_id": .string(groupId)])) }
    public func block(_ userId: String) async throws { _ = try await c.call("live_block", .obj(["user_id": .string(userId)])) }
    public func unblock(_ userId: String) async throws { _ = try await c.call("live_unblock", .obj(["user_id": .string(userId)])) }

    public func write(latE4: Int, lonE4: Int, accM: Int) async throws {
        try await c.upsertMine("live_positions", onConflict: "user_id",
                               .obj(["lat_e4": .number(Double(latE4)), "lon_e4": .number(Double(lonE4)), "acc_m": .number(Double(accM))]))
    }

    public func points() async throws -> [LivePoint] {
        try await c.select("live_positions", "select=user_id,lat_e4,lon_e4,acc_m,updated_at").compactMap(LiveRows.point)
    }

    public func shares(_ groupIds: [String]) async throws -> [LiveShareRow] {
        guard !groupIds.isEmpty else { return [] }
        let ids = groupIds.map { ServerClient.enc($0) }.joined(separator: ",")
        return try await c.select("live_shares", "group_id=in.(\(ids))&select=user_id,group_id,consent_until,paused").compactMap(LiveRows.share)
    }

    public func blocks() async throws -> [String] {
        try await c.select("live_blocks", "select=blocked").compactMap { $0.str("blocked") }
    }
}

/// The rows as the server sends them; a row with a missing field is dropped, never guessed.
public enum LiveRows {
    public static func point(_ o: JSON) -> LivePoint? {
        guard let u = o.str("user_id"), let la = o.int("lat_e4"), let lo = o.int("lon_e4"),
              let t = o.str("updated_at").flatMap(ISOTime.parse) else { return nil }
        return LivePoint(userId: u, latE4: la, lonE4: lo, accM: o.int("acc_m") ?? 0, updatedAt: t)
    }

    public static func share(_ o: JSON) -> LiveShareRow? {
        guard let u = o.str("user_id"), let g = o.str("group_id") else { return nil }
        return LiveShareRow(userId: u, groupId: g, consentUntil: o.str("consent_until").flatMap(ISOTime.parse), paused: o.bool("paused"))
    }
}

/// When the app may talk about location at all (no-go lines 3 and 8): an active share of mine, the map with the pill on
/// screen, and the app in the foreground. Closed: no reading is sent and no point is read; "where am I" stays on the phone.
public struct LiveGate: Sendable, Equatable {
    public var active: Bool
    public var pillOnScreen: Bool
    public var foreground: Bool
    public init(active: Bool, pillOnScreen: Bool, foreground: Bool) { self.active = active; self.pillOnScreen = pillOnScreen; self.foreground = foreground }
    public var open: Bool { active && pillOnScreen && foreground }
    public static let closed = LiveGate(active: false, pillOnScreen: false, foreground: false)
}

/// The sender: one reading in, at most one write out, paced by `LiveShare.due`. Behind a closed gate it does nothing at
/// all (no network); it keeps only the last point that went out, in memory.
public actor LiveSender {
    public enum Outcome: Sendable, Equatable {
        /// The gate is closed: nothing happened.
        case closed
        /// Not sent: accuracy worse than 200 m, or outside the Gudauri box (one line on the pill).
        case skipped(LiveShare.Skip)
        case notDue
        case sent
        /// The server says I am not sharing (declined, paused, ended): stop until the shares are read again.
        case stop
        /// A second point within 5 s: skipped, the next one goes later.
        case rateLimited
        case offline
        case failed(String)
    }

    private let server: LiveServer
    private var last: LiveShare.Sent?

    public init(server: LiveServer) { self.server = server }

    public func offer(lat: Double, lon: Double, acc: Double, now: Date, gate: LiveGate) async -> Outcome {
        guard gate.open else { return .closed }
        switch LiveShare.point(lat: lat, lon: lon, acc: acc) {
        case .skip(let why): return .skipped(why)
        case let .send(la, lo, a):
            guard LiveShare.due(last, latE4: la, lonE4: lo, now: now) else { return .notDue }
            do {
                try await server.write(latE4: la, lonE4: lo, accM: a)
                last = LiveShare.Sent(latE4: la, lonE4: lo, at: now)
                return .sent
            } catch let e as ServerError {
                switch e.code {
                case "not_sharing": last = nil; return .stop
                case "outside_area": return .skipped(.outside_area)
                case "rate_limited": return .rateLimited
                default: return .failed(e.code)
                }
            } catch is Offline {
                return .offline
            } catch {
                return .failed("error")
            }
        }
    }

    /// The gate closed or the shares changed: the next reading goes out at once when allowed.
    public func reset() { last = nil }

    /// The points to draw, read only behind an open gate (nil: closed or no answer; the caller keeps what it has).
    public func read(gate: LiveGate) async -> [LivePoint]? {
        guard gate.open else { return nil }
        return try? await server.points()
    }
}
