import Foundation
import GudiData

/// The worker that sends finished ski days (docs/ARCHITECTURE.md, "Ski-day recordings stored on the server"). It only
/// reads the day files, never while a recording is active, and the file on the phone stays the master.
public actor DayUploader {
    public struct Env: Sendable {
        public var client: any DayUploadClient
        public var isRecording: @Sendable () async -> Bool
        /// The one seam for who sends, asked only when a finished day is about to go (never at app start): the session's
        /// user, or an anonymous one made then (docs/ARCHITECTURE.md, dayrec follow-up 2); nil and nothing is sent.
        public var identity: @Sendable () async throws -> String?
        public var network: @Sendable () async -> DayUploadRules.Network
        public var gzip: @Sendable (Data) -> Data?
        /// The `dayrec_upload` event (docs/GROWTH.md).
        public var event: @Sendable ([String: DayUploader.Value]) async -> Void
        /// One grouped crash-report error per reason code.
        public var report: @Sendable (String) async -> Void
        public var now: @Sendable () -> Int64
        public var appVersion: String
        /// The first launch of the first version with the upload: days that began before are never sent.
        public var since: Int64
        /// How often the recorder's flag is read while a request is in the air.
        public var watchEvery: UInt64 = 500_000_000

        public init(client: any DayUploadClient, isRecording: @escaping @Sendable () async -> Bool,
                    identity: @escaping @Sendable () async throws -> String?,
                    network: @escaping @Sendable () async -> DayUploadRules.Network, gzip: @escaping @Sendable (Data) -> Data?,
                    event: @escaping @Sendable ([String: DayUploader.Value]) async -> Void,
                    report: @escaping @Sendable (String) async -> Void, now: @escaping @Sendable () -> Int64,
                    appVersion: String, since: Int64) {
            self.client = client; self.isRecording = isRecording; self.identity = identity; self.network = network; self.gzip = gzip
            self.event = event; self.report = report; self.now = now; self.appVersion = appVersion; self.since = since
        }
    }

    public enum Value: Sendable, Equatable { case int(Int), string(String) }

    private struct Files { var parts: [(key: String, data: Data, type: String)] = []
        var kb: Int { (parts.reduce(0) { $0 + $1.data.count } + 1023) / 1024 } }

    /// What ends the whole pass: a recording began, or the next day would get the same answer.
    private enum Stop: Error { case recording, pass }

    private let dir: URL
    private let marks: DayUploadStore
    private let env: Env
    private var running = false

    public init(dir: URL, env: Env) {
        self.dir = dir; marks = DayUploadStore(dir: dir); self.env = env
    }

    /// One pass, on app open or a connection change: the deletions owed, then one try for each day that is due.
    public func pass() async {
        guard !running else { return }
        running = true
        defer { running = false }
        guard !(await env.isRecording()) else { return }
        await sendDeletes()
        // a "delete all" still owed would also take what is sent now: send it first
        guard !marks.pendingDeletes().contains(DayUploadStore.all) else { return }
        guard let store = try? DayStore(dir: dir) else { return }
        for e in store.days() {
            do { try await one(e) } catch { return }
        }
    }

    private func sendDeletes() async {
        for id in marks.pendingDeletes() {
            guard !(await env.isRecording()), await env.network() != .offline else { return }
            let client = env.client
            do {
                if id == DayUploadStore.all { try await unlessRecording { try await client.deleteAll() }; marks.allDeleted() }
                else { try await unlessRecording { try await client.delete(recId: id) }; marks.deleted(id) }
            } catch { return }
        }
    }

    private func stopIfRecording() async throws { if await env.isRecording() { throw Stop.recording } }

    /// One request that lives only while nothing records: a recording that begins cancels it (docs: the upload never
    /// affects a recording). The day stays for the next pass.
    private func unlessRecording<T: Sendable>(_ request: @escaping @Sendable () async throws -> T) async throws -> T {
        try await stopIfRecording()
        guard let value = try await Self.race(request, against: env.isRecording, every: env.watchEvery) else { throw Stop.recording }
        return value
    }

    /// nil: the recording began first, and the request was cancelled.
    private nonisolated static func race<T: Sendable>(_ request: @escaping @Sendable () async throws -> T,
                                                      against isRecording: @escaping @Sendable () async -> Bool,
                                                      every: UInt64) async throws -> T? {
        try await withThrowingTaskGroup(of: T?.self) { group in
            group.addTask { try await request() }
            group.addTask {
                while !(await isRecording()) { try await Task.sleep(nanoseconds: every) }
                return nil
            }
            defer { group.cancelAll() }
            let first = try await group.next()
            return first ?? nil
        }
    }

    private func one(_ e: DayStore.Entry) async throws {
        var mark = marks.mark(e.start) ?? DayUploadStore.Mark()
        let old = e.start < env.since
        if mark.sent || old || env.now() < mark.nextAt { return }
        try await stopIfRecording()
        // finished: the journal has its stop, and the app has worked out the analysis of exactly these readings
        guard let journal = try? Data(contentsOf: e.url), let day = DayJournal.read(journal), day.closed,
              let analysis = try? Data(contentsOf: dir.appendingPathComponent("\(e.start).json")),
              JSON.parse(analysis)?.int("points") == day.points.count else { return }
        guard let samples = env.gzip(journal) else {
            await failed(&mark, e.start, reason: "file", kb: e.bytes / 1024, ms: 0)
            return
        }
        var files = Files()
        files.parts = [("samples", samples, "application/gzip"), ("analysis", analysis, "application/json")]
        if let m = try? Data(contentsOf: dir.appendingPathComponent("\(e.start).moments.json")) {
            files.parts.append(("moments", m, "application/json"))
        }
        // a recording that began while we were reading: drop what we read
        try await stopIfRecording()

        let network = await env.network()
        switch DayUploadRules.decide(sent: false, finished: true, beforeVersion: false, flag: .on, kb: files.kb, network: network) {
        case .waitConn:
            await waiting(&mark, e.start, "no_conn", kb: files.kb)
            throw Stop.pass
        case .waitWifi: await waiting(&mark, e.start, "wait_wifi", kb: files.kb)
        case .upload: try await send(&mark, e.start, files, wifiOnly: files.kb > DayUploadRules.mobileMaxKb)
        case .done, .skipActive, .skipOld, .skipOff: return
        }
    }

    private func send(_ mark: inout DayUploadStore.Mark, _ start: Int64, _ files: Files, wifiOnly: Bool) async throws {
        // the server's switch first: closed or unknown means no identity and nothing sent
        try await askSwitch(mark, kb: files.kb)
        try await stopIfRecording()
        let began = env.now()
        mark.attempts += 1
        // who sends, before anything is marked as possibly on the server
        do {
            guard try await env.identity() != nil else {
                await failed(&mark, start, reason: "not_signed_in", kb: files.kb, ms: 0)
                throw Stop.pass
            }
        } catch let e as ServerError {
            await failed(&mark, start, reason: e.status == 429 ? "rate" : "server", kb: files.kb, ms: Int(env.now() - began))
            throw Stop.pass
        } catch is Offline {
            await failed(&mark, start, reason: "network", kb: files.kb, ms: Int(env.now() - began))
            throw Stop.pass
        }
        try await stopIfRecording()
        mark.begun = true
        guard marks.save(mark, start) else { return }
        let client = env.client, recId = mark.recId, appVersion = env.appVersion, kb = files.kb
        do {
            let urls = try await unlessRecording { try await client.begin(recId: recId, appVersion: appVersion, startedAt: start, kb: kb) }
            for p in files.parts {
                guard let url = urls[p.key] else { throw ServerError(ServerClient.badResponse, 200) }
                let body = p.data, type = p.type
                let status = try await unlessRecording { try await client.put(url: url, body: body, contentType: type, wifiOnly: wifiOnly) }
                guard (200...299).contains(status) else { throw ServerError("put", status) }
            }
            try await unlessRecording { try await client.done(recId: recId) }
            mark.sent = true
            marks.save(mark, start)
            await env.event(props("ok", mark, kb: files.kb, ms: Int(env.now() - began)))
        } catch Stop.recording {
            // not a failure: the next pass after the recording starts again from `begin`
            mark.attempts -= 1
            marks.save(mark, start)
            throw Stop.recording
        } catch let e as ServerError {
            let ms = Int(env.now() - began)
            switch e.code {
            case "off":
                // nothing was wrong with the recording: the try does not count
                mark.attempts -= 1
                marks.save(mark, start)
                await off(mark, kb: files.kb)
                throw Stop.pass
            case "too_big":
                mark.sent = true
                marks.save(mark, start)
                await env.event(props("too_big", mark, kb: files.kb))
            case "not_yours":
                await failed(&mark, start, reason: "not_yours", kb: files.kb, ms: ms, newId: true)
            case "rate_limited":
                await failed(&mark, start, reason: "rate", kb: files.kb, ms: ms, wait: 24 * 3_600_000)
                throw Stop.pass
            case "no_session":
                await failed(&mark, start, reason: "not_signed_in", kb: files.kb, ms: ms)
                throw Stop.pass
            case "incomplete", "not_found":
                await failed(&mark, start, reason: "incomplete", kb: files.kb, ms: ms)
            case "put":
                await failed(&mark, start, reason: "put", kb: files.kb, ms: ms)
            default:
                await failed(&mark, start, reason: "server", kb: files.kb, ms: ms)
            }
        } catch let e as Offline {
            // URLError -1001: timed out
            let reason = e.reason.contains("-1001") ? "timeout" : "network"
            await failed(&mark, start, reason: reason, kb: files.kb, ms: Int(env.now() - began))
            // no answer: the other days would get none either
            throw Stop.pass
        } catch {
            await failed(&mark, start, reason: "unknown", kb: files.kb, ms: Int(env.now() - began))
        }
    }

    /// While the answer is no, it is asked at most once a day.
    private func askSwitch(_ mark: DayUploadStore.Mark, kb: Int) async throws {
        let today = env.now() / 86_400_000
        guard marks.closedDay() != today else { throw Stop.pass }
        let client = env.client
        let on: Bool
        do { on = try await unlessRecording { try await client.uploadAllowed() } }
        catch Stop.recording { throw Stop.recording }
        catch { throw Stop.pass }
        if on { return }
        marks.setClosedDay(today)
        await off(mark, kb: kb)
        throw Stop.pass
    }

    private func props(_ result: String, _ mark: DayUploadStore.Mark, kb: Int, ms: Int? = nil) -> [String: Value] {
        // no recording id, and the size only to the nearest 100 KB: the analytics stay unlinked (architect follow-up 4)
        var p: [String: Value] = ["result": .string(result), "attempts": .int(mark.attempts), "kb": .int((kb + 50) / 100 * 100)]
        if let ms { p["ms"] = .int(ms) }
        return p
    }

    private func failed(_ mark: inout DayUploadStore.Mark, _ start: Int64, reason: String, kb: Int, ms: Int,
                        wait: Int64? = nil, newId: Bool = false) async {
        mark.nextAt = env.now() + (wait ?? DayUploadRules.backoffMs(attempts: mark.attempts))
        var p = props("failed", mark, kb: kb, ms: ms)
        p["reason"] = .string(reason)
        if newId { mark.recId = UUID().uuidString.lowercased(); mark.begun = false }
        marks.save(mark, start)
        await env.event(p)
        await env.report(reason)
    }

    /// `no_conn` and `wait_wifi`: at most once a day per recording.
    private func waiting(_ mark: inout DayUploadStore.Mark, _ start: Int64, _ result: String, kb: Int) async {
        let today = env.now() / 86_400_000
        guard mark.waitDay != today else { return }
        mark.waitDay = today
        guard marks.save(mark, start) else { return }
        await env.event(props(result, mark, kb: kb))
    }

    /// `off`: at most once a day per phone.
    private func off(_ mark: DayUploadStore.Mark, kb: Int) async {
        let today = env.now() / 86_400_000
        guard marks.offDay() != today else { return }
        marks.setOffDay(today)
        await env.event(props("off", mark, kb: kb))
    }
}
