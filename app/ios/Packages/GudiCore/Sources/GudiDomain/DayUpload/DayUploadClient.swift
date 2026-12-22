import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// The three actions of the contract, and the plain PUT of a file to its signed URL.
public protocol DayUploadClient: Sendable {
    /// The signed URLs by key (`samples`, `analysis`, `moments`).
    func begin(recId: String, appVersion: String, startedAt: Int64, kb: Int) async throws -> [String: String]
    func done(recId: String) async throws
    func delete(recId: String) async throws
    /// The HTTP status; throws [Offline] when there is no answer.
    func put(url: String, body: Data, contentType: String, wifiOnly: Bool) async throws -> Int
}

public struct ServerDayUploadClient: DayUploadClient {
    private let server: ServerClient
    /// Whether a phone that never needed the server gets an anonymous identity for this. Off: nothing is sent
    /// (`not_signed_in`). The product's call, the same on Android.
    public static let createsGuest = false

    public init(_ server: ServerClient) { self.server = server }

    public func begin(recId: String, appVersion: String, startedAt: Int64, kb: Int) async throws -> [String: String] {
        if Self.createsGuest { _ = try await server.currentOrGuest() }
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

    public func put(url: String, body: Data, contentType: String, wifiOnly: Bool) async throws -> Int {
        guard let u = URL(string: url), u.scheme == "https" else { throw Offline("bad url") }
        var r = URLRequest(url: u)
        r.httpMethod = "PUT"
        r.timeoutInterval = 60
        r.setValue(contentType, forHTTPHeaderField: "Content-Type")
        r.setValue("true", forHTTPHeaderField: "x-upsert")
        #if canImport(Darwin)
        r.allowsExpensiveNetworkAccess = !wifiOnly
        #endif
        do {
            let (_, resp) = try await URLSession.shared.upload(for: r, from: body)
            return (resp as? HTTPURLResponse)?.statusCode ?? 0
        } catch {
            throw Offline(String(describing: error))
        }
    }
}
