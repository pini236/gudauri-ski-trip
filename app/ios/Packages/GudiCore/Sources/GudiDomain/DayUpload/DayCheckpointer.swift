import Foundation

/// One checkpoint of the recording going on: the summary of the day so far with `health.end` `running`, so a day lost with
/// the phone still leaves what was skied (docs/ARCHITECTURE.md, dayrec follow-ups 8, 10 and 13). A try that fails is
/// dropped until the next tick, and nothing here changes the final summary's mark; they share only the recording's id
/// (`DayCheckpointBook`).
///
/// It never touches the recorder: the day's file is opened to read, everything it writes is in the book's folder, and the
/// reading and the analysis run on a queue of its own. Readings the recorder still holds in memory (up to 30 seconds) wait
/// for the next checkpoint; it is never asked to write them sooner.
public actor DayCheckpointer {
    public typealias Analyse = @Sendable (DayJournal.Day) -> DayRec.Analysis

    public struct Env: Sendable {
        public var client: any DayUploadClient
        /// The acceptance of the recording card, or nil: then nothing is asked, made or sent (`DayUploader.Env.accepted`).
        public var accepted: @Sendable () -> Disclosure.Accepted?
        /// The start of the day being recorded now, or nil (the recorder's own state, only read).
        public var current: @Sendable () async -> Int64?
        /// The upload's one identity seam (`DayUploader.Env.identity`). Asked only when a summary is ready to go, so the
        /// first due checkpoint makes the anonymous identity: never the start of a recording, never the app's opening.
        public var identity: @Sendable () async throws -> String?
        public var network: @Sendable () async -> DayUploadRules.Network
        /// The analysis, to run here; nil while its data is not there (this tick is skipped).
        public var analyser: @Sendable () async -> Analyse?
        public var event: @Sendable ([String: DayUploader.Value]) async -> Void
        public var report: @Sendable (String) async -> Void
        public var now: @Sendable () -> Int64
        public var appVersion: String
        /// As the uploader's: recordings that began before are never sent.
        public var since: Int64

        public init(client: any DayUploadClient, accepted: @escaping @Sendable () -> Disclosure.Accepted?,
                    current: @escaping @Sendable () async -> Int64?,
                    identity: @escaping @Sendable () async throws -> String?,
                    network: @escaping @Sendable () async -> DayUploadRules.Network,
                    analyser: @escaping @Sendable () async -> Analyse?,
                    event: @escaping @Sendable ([String: DayUploader.Value]) async -> Void,
                    report: @escaping @Sendable (String) async -> Void, now: @escaping @Sendable () -> Int64,
                    appVersion: String, since: Int64) {
            self.client = client; self.accepted = accepted; self.current = current; self.identity = identity; self.network = network
            self.analyser = analyser; self.event = event; self.report = report; self.now = now
            self.appVersion = appVersion; self.since = since
        }
    }

    /// The day's file is there and cannot be read.
    struct Unreadable: Error {}

    private let dir: URL
    private let book: DayCheckpointBook
    private let turn: DayUploadTurn
    private let env: Env
    private let queue = DispatchQueue(label: "daycheckpoint.work", qos: .utility)

    /// `dir` is the recorder's folder, only read.
    public init(dir: URL, book: DayCheckpointBook, turn: DayUploadTurn, env: Env) {
        self.dir = dir; self.book = book; self.turn = turn; self.env = env
    }

    public func tick() async {
        await turn.take()
        await one()
        await turn.give()
    }

    private func one() async {
        guard let start = await env.current(), start >= env.since,
              let accepted = env.accepted(), Disclosure.sends(accepted, start: start) else { return }
        let now = env.now(), today = now / 86_400_000
        let finals = DayUploadStore(dir: dir)
        var state = book.state()
        guard DayCheckpointRules.due(start: start, lastTry: state.lastTry, now: now),
              state.rateDay != today, ![state.offDay, finals.closedDay(), finals.offDay()].contains(today),
              finals.mark(start) == nil, // its final summary is on its way, or sent
              await env.network() != .offline else { return }
        var page = book.page(start) ?? DayCheckpointBook.Page()
        guard !page.stopped else { return }
        state.lastTry = now
        book.save(state)
        do {
            guard try await env.client.summaryAllowed() else {
                state.offDay = today
                book.save(state)
                return
            }
            guard let made = try await summary(start), made.summary.text != page.taken, await !gone(start) else { return }
            do {
                guard try await env.identity() != nil else { return await failed(&page, start, "not_signed_in", now) }
            } catch let e as ServerError {
                // the sign-in's own answer, not the summary's: only this checkpoint is skipped
                return await failed(&page, start, e.status == 429 ? "rate" : "server", now)
            }
            guard await !gone(start) else { return }
            // before the request: whatever happens next, the final summary and a delete have the id
            page.begun = true
            guard book.save(page, start) else { return }
            let began = env.now()
            try await env.client.put(recId: page.recId, day: made.day, appVersion: env.appVersion, summary: made.summary,
                                     disclosure: accepted.version)
            let first = !page.told
            page.taken = made.summary.text
            page.told = true
            book.save(page, start)
            if first { await env.event(["result": .string("ok"), "phase": .string("running"), "ms": .int(Int(env.now() - began))]) }
        } catch let e as ServerError {
            switch DayCheckpointRules.after(e) {
            case .off:
                state.offDay = today
                book.save(state)
            case .stopRecording:
                page.stopped = true
                await failed(&page, start, "bad_shape", now)
            case .stopToday:
                state.rateDay = today
                book.save(state)
                await failed(&page, start, "rate", now)
            case .newId:
                page.recId = DayCheckpointBook.Page().recId
                page.begun = false
                page.taken = nil
                await failed(&page, start, "not_yours", now)
            case .nextTick(let reason):
                await failed(&page, start, reason, now)
            }
        } catch let e as Offline {
            // URLError -1001: timed out
            await failed(&page, start, e.reason.contains("-1001") ? "timeout" : "network", now)
        } catch is Unreadable {
            await failed(&page, start, "file", now)
        } catch {
            await failed(&page, start, "unknown", now)
        }
    }

    /// Ended, or deleted.
    private func gone(_ start: Int64) async -> Bool {
        await env.current() != start || !FileManager.default.fileExists(atPath: journal(start).path)
    }

    private nonisolated func journal(_ start: Int64) -> URL { dir.appendingPathComponent("\(start).jsonl") }

    /// Dropped until the next tick; reported once per recording and reason.
    private func failed(_ page: inout DayCheckpointBook.Page, _ start: Int64, _ reason: String, _ began: Int64) async {
        let first = !page.reasons.contains(reason)
        if first { page.reasons.append(reason) }
        book.save(page, start)
        guard first else { return }
        await env.event(["result": .string("failed"), "phase": .string("running"), "reason": .string(reason),
                         "ms": .int(Int(env.now() - began))])
        await env.report(reason)
    }

    /// The day so far; nil when there is nothing to send now.
    private func summary(_ start: Int64) async throws -> (day: String, summary: JSON)? {
        let file = journal(start)
        guard let day = try await onQueue({ try Self.snapshot(file) }), !day.closed else { return nil }
        var result: DayRec.Analysis?
        if !day.points.isEmpty {
            // not asked before the first reading: the recorder's own live view loads the network then
            guard let analyse = await env.analyser() else { return nil }
            result = try await onQueue { analyse(day) }
        }
        guard let summary = DayUploadSummary.make(running: day, result: result) else { return nil }
        return (DayUploadSummary.day(start: day.header.start, tz: day.header.tz), summary)
    }

    private func onQueue<T: Sendable>(_ work: @escaping @Sendable () throws -> T) async throws -> T {
        try await withCheckedThrowingContinuation { k in queue.async { k.resume(with: Result { try work() }) } }
    }

    /// A file that is still being written, read once and never locked; a last line without its end is dropped, even one
    /// that would parse. Nil when the file is gone.
    static func snapshot(_ file: URL) throws -> DayJournal.Day? {
        guard let data = try? Data(contentsOf: file) else {
            if FileManager.default.fileExists(atPath: file.path) { throw Unreadable() }
            return nil
        }
        guard let end = data.lastIndex(of: 0x0A), let day = DayJournal.read(Data(data[...end])) else { throw Unreadable() }
        return day
    }
}
