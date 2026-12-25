import Foundation
import GudiData

/// The worker that sends one small summary per finished ski day (docs/ARCHITECTURE.md, dayrec follow-ups 6 and 7). It
/// only reads the day files, never while a recording is active; the files themselves never leave the phone. What the
/// checkpoints sent during the recording (`DayCheckpointer`) leave for it is the recording's id, in `book`.
public actor DayUploader {
    public struct Env: Sendable {
        public var client: any DayUploadClient
        /// The acceptance of the recording card, or nil: then nothing is sent and no identity is made; the days wait, nothing fails.
        public var accepted: @Sendable () -> Disclosure.Accepted?
        public var isRecording: @Sendable () async -> Bool
        /// The one seam for who sends, asked only when a finished day is about to go (never at app start): the session's
        /// user, or an anonymous one made then (docs/ARCHITECTURE.md, dayrec follow-up 2); nil and nothing is sent.
        public var identity: @Sendable () async throws -> String?
        public var network: @Sendable () async -> DayUploadRules.Network
        /// Makes the analysis file of a finished day that has none, as opening the day does; never the journal.
        public var analyse: @Sendable (DayStore.Entry) async -> Void = { _ in }
        /// The summary of one finished day from its journal and analysis file; nil when the analysis cannot be read.
        public var summarize: @Sendable (DayJournal.Day, Data) -> JSON?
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

        public init(client: any DayUploadClient, accepted: @escaping @Sendable () -> Disclosure.Accepted?,
                    isRecording: @escaping @Sendable () async -> Bool,
                    identity: @escaping @Sendable () async throws -> String?,
                    network: @escaping @Sendable () async -> DayUploadRules.Network,
                    summarize: @escaping @Sendable (DayJournal.Day, Data) -> JSON?,
                    event: @escaping @Sendable ([String: DayUploader.Value]) async -> Void,
                    report: @escaping @Sendable (String) async -> Void, now: @escaping @Sendable () -> Int64,
                    appVersion: String, since: Int64) {
            self.client = client; self.accepted = accepted; self.isRecording = isRecording; self.identity = identity; self.network = network; self.summarize = summarize
            self.event = event; self.report = report; self.now = now; self.appVersion = appVersion; self.since = since
        }
    }

    public enum Value: Sendable, Equatable { case int(Int), string(String) }

    /// What ends the whole pass: a recording began, or the next day would get the same answer.
    private enum Stop: Error { case recording, pass }

    private let dir: URL
    private let marks: DayUploadStore
    private let env: Env
    private let book: DayCheckpointBook?
    private let turn: DayUploadTurn
    private var running = false

    public init(dir: URL, env: Env, book: DayCheckpointBook? = nil, turn: DayUploadTurn = DayUploadTurn()) {
        self.dir = dir; marks = DayUploadStore(dir: dir); self.env = env; self.book = book; self.turn = turn
    }

    /// One pass, on app open or a connection change: the deletions owed, then one try for each day that is due.
    public func pass() async {
        guard !running else { return }
        running = true
        defer { running = false }
        guard !(await env.isRecording()) else { return }
        // a checkpoint still in the air lands first: never after the delete or the final summary of its recording
        await turn.take()
        await work()
        await turn.give()
    }

    private func work() async {
        await sendDeletes()
        // a "delete all" still owed would also take what is sent now: send it first
        guard !marks.pendingDeletes().contains(DayUploadStore.all) else { return }
        await deleteGone()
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
                if id == DayUploadStore.all { try await unlessRecording { try await client.deleteAll() }; marks.allDeleted(); forgetGone() }
                else { try await unlessRecording { try await client.delete(recId: id) }; marks.deleted(id) }
            } catch { return }
        }
    }

    /// The checkpoints' pages whose day the user deleted.
    private func gonePages() -> [Int64] {
        (book?.starts() ?? []).filter { !FileManager.default.fileExists(atPath: dir.appendingPathComponent("\($0).jsonl").path) }
    }

    private func forgetGone() { for start in gonePages() { book?.forget(start) } }

    /// Deleted before its final summary was tried: only the checkpoints' page knows the id. Asked until the server answers.
    private func deleteGone() async {
        for start in gonePages() {
            guard !(await env.isRecording()), await env.network() != .offline else { return }
            if let page = book?.page(start), page.begun {
                let client = env.client, id = page.recId
                do { try await unlessRecording { try await client.delete(recId: id) } } catch { return }
            }
            book?.forget(start)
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
        // not accepted, or recorded before the acceptance (that day stays on the phone for good): no mark, no event, no request
        guard let accepted = env.accepted(), Disclosure.sends(accepted, start: e.start) else { return }
        let kept = marks.mark(e.start)
        // checkpoints were sent: the same id, so the final summary replaces them
        let page = kept == nil ? book?.page(e.start) : nil
        var mark = kept ?? page.map { DayUploadStore.Mark(recId: $0.recId) } ?? DayUploadStore.Mark()
        if page?.begun == true { mark.begun = true }
        let old = e.start < env.since
        if (mark.sent && mark.partial != true) || old || env.now() < mark.nextAt { return }
        try await stopIfRecording()
        // finished: the journal has its stop (a cut day gets one when the user ends it)
        guard let journal = try? Data(contentsOf: e.url), let day = DayJournal.read(journal), day.closed else { return }
        if page != nil {
            // from here the mark has the id, also for a delete
            marks.save(mark, e.start)
            if marks.mark(e.start) != nil { book?.forget(e.start) }
        }
        let file = dir.appendingPathComponent("\(e.start).json")
        // the analysis of exactly these readings, if the app has it
        func analysis() -> Data? {
            guard let d = try? Data(contentsOf: file), JSON.parse(d)?.int("points") == day.points.count else { return nil }
            return d
        }
        var result = analysis()
        if result == nil {
            await env.analyse(e)
            try await stopIfRecording()
            result = analysis()
        }
        let made = result.flatMap { env.summarize(day, $0) }
        // sent without an analysis once; only an analysis that appears sends it again
        if mark.sent && made == nil { return }
        mark.sent = false
        mark.partial = made == nil
        let summary = made ?? DayUploadSummary.make(withoutAnalysis: day)

        guard await env.network() != .offline else {
            await waiting(&mark, e.start, "no_conn")
            throw Stop.pass
        }
        try await send(&mark, e.start, DayUploadSummary.day(start: day.header.start, tz: day.header.tz), summary, accepted.version)
    }

    private func send(_ mark: inout DayUploadStore.Mark, _ start: Int64, _ date: String, _ summary: JSON, _ disclosure: Int) async throws {
        // the server's switch first: closed or unknown means no identity and nothing sent
        try await askSwitch(mark)
        try await stopIfRecording()
        let began = env.now()
        mark.attempts += 1
        // who sends, before anything is marked as possibly on the server
        do {
            guard try await env.identity() != nil else {
                await failed(&mark, start, reason: "not_signed_in", ms: 0)
                throw Stop.pass
            }
        } catch let e as ServerError {
            await failed(&mark, start, reason: e.status == 429 ? "rate" : "server", ms: Int(env.now() - began))
            throw Stop.pass
        } catch is Offline {
            await failed(&mark, start, reason: "network", ms: Int(env.now() - began))
            throw Stop.pass
        }
        try await stopIfRecording()
        mark.begun = true
        guard marks.save(mark, start) else { return }
        let client = env.client, recId = mark.recId, appVersion = env.appVersion
        do {
            try await unlessRecording { try await client.put(recId: recId, day: date, appVersion: appVersion, summary: summary, disclosure: disclosure) }
            mark.sent = true
            marks.save(mark, start)
            await env.event(props("ok", mark, ms: Int(env.now() - began)))
        } catch Stop.recording {
            // not a failure: the next pass after the recording sends the same `rec_id` again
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
                await off(mark)
                throw Stop.pass
            case "bad_shape", "invalid_input":
                // the same summary would be refused again: never sent
                mark.sent = true
                mark.partial = false
                await failed(&mark, start, reason: "bad_shape", ms: ms)
            case "not_yours":
                await failed(&mark, start, reason: "not_yours", ms: ms, newId: true)
            case "rate_limited":
                await failed(&mark, start, reason: "rate", ms: ms, wait: 24 * 3_600_000)
                throw Stop.pass
            case "no_session", "not_signed_in":
                await failed(&mark, start, reason: "not_signed_in", ms: ms)
                throw Stop.pass
            default:
                await failed(&mark, start, reason: "server", ms: ms)
            }
        } catch let e as Offline {
            // URLError -1001: timed out
            let reason = e.reason.contains("-1001") ? "timeout" : "network"
            await failed(&mark, start, reason: reason, ms: Int(env.now() - began))
            // no answer: the other days would get none either
            throw Stop.pass
        } catch {
            await failed(&mark, start, reason: "unknown", ms: Int(env.now() - began))
        }
    }

    /// While the answer is no, it is asked at most once a day.
    private func askSwitch(_ mark: DayUploadStore.Mark) async throws {
        let today = env.now() / 86_400_000
        guard marks.closedDay() != today else { throw Stop.pass }
        let client = env.client
        let on: Bool
        do { on = try await unlessRecording { try await client.summaryAllowed() } }
        catch Stop.recording { throw Stop.recording }
        catch { throw Stop.pass }
        if on { return }
        marks.setClosedDay(today)
        await off(mark)
        throw Stop.pass
    }

    private func props(_ result: String, _ mark: DayUploadStore.Mark, ms: Int? = nil) -> [String: Value] {
        // no recording id: the analytics stay unlinked (architect follow-up 4)
        var p: [String: Value] = ["result": .string(result), "attempts": .int(mark.attempts)]
        if let ms { p["ms"] = .int(ms) }
        return p
    }

    private func failed(_ mark: inout DayUploadStore.Mark, _ start: Int64, reason: String, ms: Int,
                        wait: Int64? = nil, newId: Bool = false) async {
        mark.nextAt = env.now() + (wait ?? DayUploadRules.backoffMs(attempts: mark.attempts))
        var p = props("failed", mark, ms: ms)
        p["reason"] = .string(reason)
        if newId { mark.recId = UUID().uuidString.lowercased(); mark.begun = false }
        marks.save(mark, start)
        await env.event(p)
        await env.report(reason)
    }

    /// `no_conn` and `wait_wifi`: at most once a day per recording.
    private func waiting(_ mark: inout DayUploadStore.Mark, _ start: Int64, _ result: String) async {
        let today = env.now() / 86_400_000
        guard mark.waitDay != today else { return }
        mark.waitDay = today
        guard marks.save(mark, start) else { return }
        await env.event(props(result, mark))
    }

    /// `off`: at most once a day per phone.
    private func off(_ mark: DayUploadStore.Mark) async {
        let today = env.now() / 86_400_000
        guard marks.offDay() != today else { return }
        marks.setOffDay(today)
        await env.event(props("off", mark))
    }
}
