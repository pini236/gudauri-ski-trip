import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// The actions of the contract (server/CONTRACT.md, "Ski-day day summaries").
public protocol DayUploadClient: Sendable {
    /// `dayrec_config`: whether the server takes day summaries. No session needed; asked before an identity is made.
    /// Throws when there is no readable answer.
    func summaryAllowed() async throws -> Bool
    /// `dayrec_day_put`: insert or replace by `recId`. `disclosure`: the version of the recording card that was accepted.
    /// Throws [Offline] when there is no answer.
    func put(recId: String, day: String, appVersion: String, summary: JSON, disclosure: Int) async throws
    func delete(recId: String) async throws
    /// Every recording of mine on the server.
    func deleteAll() async throws
}

public struct ServerDayUploadClient: DayUploadClient {
    private let server: ServerClient
    public init(_ server: ServerClient) { self.server = server }

    public func summaryAllowed() async throws -> Bool {
        let r = try await URLSessionTransport().send(HTTPRequest("GET", "\(server.url)/functions/v1/api/dayrec_config",
                                                                ["apikey": server.key, "Accept": "application/json", "x-region": ServerClient.region]))
        return try Self.configAnswer(r)
    }

    /// Only `{"summary": true}` opens the door (`upload` is the old builds' field and stays false); no such field is a
    /// no, and an answer that is not the config is no answer.
    static func configAnswer(_ r: HTTPResponse) throws -> Bool {
        guard r.ok, let o = JSON.parse(r.body)?.object else { throw ServerError(ServerClient.badResponse, r.status) }
        return o["summary"] == .bool(true)
    }

    public func put(recId: String, day: String, appVersion: String, summary: JSON, disclosure: Int) async throws {
        _ = try await server.call("dayrec_day_put", Self.body(recId: recId, day: day, appVersion: appVersion, summary: summary, disclosure: disclosure))
    }

    static func body(recId: String, day: String, appVersion: String, summary: JSON, disclosure: Int) -> JSON {
        .obj(["rec_id": .string(recId), "day": .string(day), "platform": "ios", "app_version": .string(appVersion),
              "disclosure": .number(Double(disclosure)), "summary": summary])
    }

    public func delete(recId: String) async throws { _ = try await server.call("dayrec_day_delete", .obj(["rec_id": .string(recId)])) }

    public func deleteAll() async throws { _ = try await server.call("dayrec_delete_all") }
}
