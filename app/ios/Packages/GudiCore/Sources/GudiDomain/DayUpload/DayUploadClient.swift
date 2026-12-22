import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// The actions of the contract, and the plain PUT of a file to its signed URL.
public protocol DayUploadClient: Sendable {
    /// The signed URLs by key (`samples`, `analysis`, `moments`).
    func begin(recId: String, appVersion: String, startedAt: Int64, kb: Int) async throws -> [String: String]
    func done(recId: String) async throws
    func delete(recId: String) async throws
    /// Every recording of mine on the server.
    func deleteAll() async throws
    /// The HTTP status; throws [Offline] when there is no answer.
    func put(url: String, body: Data, contentType: String, wifiOnly: Bool) async throws -> Int
}

public struct ServerDayUploadClient: DayUploadClient {
    private let server: ServerClient
    public init(_ server: ServerClient) { self.server = server }

    public func begin(recId: String, appVersion: String, startedAt: Int64, kb: Int) async throws -> [String: String] {
        let a = try await server.call("dayrec_upload_begin", .obj([
            "rec_id": .string(recId), "platform": "ios", "app_version": .string(appVersion),
            "started_at": .string(ISO8601DateFormatter().string(from: Date(timeIntervalSince1970: Double(startedAt) / 1000))),
            "kb": .int(kb),
        ]))
        guard let urls = a["urls"]?.object else { throw ServerError(ServerClient.badResponse, 200) }
        return urls.compactMapValues { v -> String? in
            if case .string(let s) = v { return s }
            return nil
        }
    }

    public func done(recId: String) async throws { _ = try await server.call("dayrec_upload_done", .obj(["rec_id": .string(recId)])) }

    public func delete(recId: String) async throws { _ = try await server.call("dayrec_delete", .obj(["rec_id": .string(recId)])) }

    public func deleteAll() async throws { _ = try await server.call("dayrec_delete_all") }

    public func put(url: String, body: Data, contentType: String, wifiOnly: Bool) async throws -> Int {
        guard let u = URL(string: url), u.scheme == "https" else { throw Offline("bad url") }
        var r = URLRequest(url: u)
        r.httpMethod = "PUT"
        r.timeoutInterval = 60
        r.setValue(contentType, forHTTPHeaderField: "Content-Type")
        #if canImport(Darwin)
        r.allowsExpensiveNetworkAccess = !wifiOnly
        #endif
        do {
            let (data, resp) = try await URLSession.shared.upload(for: r, from: body)
            return Self.putStatus((resp as? HTTPURLResponse)?.statusCode ?? 0, String(decoding: data, as: UTF8.self))
        } catch {
            throw Offline(String(describing: error))
        }
    }

    /// The URLs never overwrite: a refusal because the file is already there means it arrived.
    static func putStatus(_ status: Int, _ body: String) -> Int {
        if status == 409 || (status == 400 && (body.contains("Duplicate") || body.contains("already exists"))) { return 200 }
        return status
    }
}
