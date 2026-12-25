import XCTest
import GudiData
@testable import GudiDomain

/// The checkpoints of a running recording against a fake server, with the final summary that follows them (the real
/// `DayUploader`). Android's CheckpointerTest. The readings are made up; the analysis is the real one.
final class DayCheckpointTests: XCTestCase {
    private static let every = DayCheckpointRules.everyMs, dayMs: Int64 = 86_400_000
    /// Noon UTC, so a few ticks stay in one day.
    private static let start: Int64 = 1_800_014_400_000

    private static let analyzer: DayRec.Analyzer = {
        func data(_ p: String) -> Data { try! Data(contentsOf: Repo.root.appendingPathComponent(p)) }
        let params = try! DayRec.Params(data("tools/fixtures/dayrec-params.json"))
        let net = try! DayRec.Net(runsAndLifts: data("site/data/runs-and-lifts.json"),
                                  terrain: Terrain.parse(data("site/data/terrain.json")), params: params)
        return DayRec.Analyzer(net: net, params: params)
    }()

    // MARK: the fake phone and server

    private final class Phone: DayUploadClient, @unchecked Sendable {
        private let lock = NSLock()
        private var _calls: [String] = [], _ids: [String] = [], _sent: [JSON] = [], _events: [[String: DayUploader.Value]] = []
        private var _current: Int64?, _now = DayCheckpointTests.start, _configAsked = 0, _identityAsked = 0, _made = 0

        // set only between ticks
        var allowed: Bool? = true
        var accepted: Disclosure.Accepted? = .init(version: 1, at: 0)
        var putError: Error?
        var session = true
        /// An anonymous identity may still be made, and what the sign-in answers.
        var mayMake = false
        var signIn: Error?
        var network = DayUploadRules.Network.wifi
        var ready = true
        var analyse: DayCheckpointer.Analyse = { DayCheckpointTests.analyzer.final($0, holes: true) }
        var onSignIn: (@Sendable () -> Void)?
        var onPut: (@Sendable () async -> Void)?
        /// The app's own identity path, in place of the fake one.
        var realIdentity: (@Sendable () async throws -> String?)?

        var current: Int64? { get { lock.withLock { _current } } set { lock.withLock { _current = newValue } } }
        var now: Int64 { get { lock.withLock { _now } } set { lock.withLock { _now = newValue } } }
        var calls: [String] { lock.withLock { _calls } }
        var ids: [String] { lock.withLock { _ids } }
        var sent: [JSON] { lock.withLock { _sent } }
        var events: [[String: DayUploader.Value]] { lock.withLock { _events } }
        var configAsked: Int { lock.withLock { _configAsked } }
        var identityAsked: Int { lock.withLock { _identityAsked } }
        var made: Int { lock.withLock { _made } }
        var reasons: [DayUploader.Value] { events.compactMap { $0["reason"] } }
        func add(_ e: [String: DayUploader.Value]) { lock.withLock { _events.append(e) } }

        func summaryAllowed() async throws -> Bool {
            lock.withLock { _configAsked += 1 }
            guard let allowed else { throw Offline("no config") }
            return allowed
        }
        func put(recId: String, day: String, appVersion: String, summary: JSON, disclosure: Int) async throws {
            let end = summary["health"]?.string("end") ?? ""
            lock.withLock { _calls.append(end); _ids.append(recId) }
            await onPut?()
            if let putError { throw putError }
            lock.withLock { _sent.append(summary) }
        }
        func delete(recId: String) async throws { lock.withLock { _calls.append("delete \(recId)") } }
        func deleteAll() async throws { lock.withLock { _calls.append("delete_all") } }

        func identity() async throws -> String? {
            if let realIdentity { return try await realIdentity() }
            if session { return "user" }
            guard mayMake else { return nil }
            lock.withLock { _identityAsked += 1 }
            onSignIn?()
            if let signIn { throw signIn }
            lock.withLock { _made += 1 }
            mayMake = false
            session = true
            return "user"
        }
    }

    /// One phone: the recorder's folder, the book beside it, and both workers on one turn.
    private struct Rig {
        let days: URL, book: DayCheckpointBook, phone: Phone, checkpoints: DayCheckpointer, finals: DayUploader

        func tick() async { phone.now += DayCheckpointTests.every; await checkpoints.tick() }
        var marks: DayUploadStore { DayUploadStore(dir: days) }
    }

    private func rig(since: Int64 = 0) throws -> Rig {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("daycheckpoint-\(UUID().uuidString)")
        addTeardownBlock { try? FileManager.default.removeItem(at: root) }
        let days = root.appendingPathComponent("days"), book = DayCheckpointBook(dir: root.appendingPathComponent("checkpoints"))
        _ = try DayStore(dir: days)
        let phone = Phone(), turn = DayUploadTurn()
        let c = DayCheckpointer(dir: days, book: book, turn: turn, env: .init(
            client: phone, accepted: { phone.accepted }, current: { phone.current }, identity: { try await phone.identity() }, network: { phone.network },
            analyser: { phone.ready ? phone.analyse : nil }, event: { phone.add($0) }, report: { _ in },
            now: { phone.now }, appVersion: "1.4.0", since: since))
        var env = DayUploader.Env(
            client: phone, accepted: { phone.accepted }, isRecording: { phone.current != nil }, identity: { try await phone.identity() },
            network: { phone.network }, summarize: { DayUploadSummary.make($0, analysis: $1) }, event: { phone.add($0) },
            report: { _ in }, now: { phone.now }, appVersion: "1.4.0", since: since)
        env.watchEvery = 2_000_000
        return Rig(days: days, book: book, phone: phone, checkpoints: c, finals: DayUploader(dir: days, env: env, book: book, turn: turn))
    }

    /// The recorder: the app's own writer, one reading a second.
    private final class Recording: @unchecked Sendable {
        let start: Int64, dir: URL
        private let writer: DayWriter
        private(set) var points = 0

        init(_ dir: URL, start: Int64) throws {
            self.start = start; self.dir = dir
            writer = try DayStore(dir: dir).begin(.init(tz: "Asia/Tbilisi", resort: "gudauri", device: "test", start: start))
        }
        init(resuming dir: URL, start: Int64) throws {
            self.start = start; self.dir = dir
            let store = try DayStore(dir: dir)
            writer = try store.resume(store.days().first { $0.start == start }!, at: start + 1_000_000)
            points = 2000
        }
        func ski(_ n: Int = 5, sync: Bool = true) {
            for _ in 0..<n {
                let t = start + Int64(points + 1) * 1000
                writer.append(.point(.init(t: t, lat: 42.47 + Double(points) * 0.00005, lon: 44.48, alt: 2400 - Double(points), hacc: 5)), now: t)
                points += 1
            }
            if sync { try? writer.sync() }
        }
        /// The stop, and the analysis file beside the journal, as the app writes it.
        func end(_ reason: String = "user") throws {
            try writer.close(start + Int64(points + 1) * 1000, reason: reason)
            let day = DayJournal.read(try Data(contentsOf: file))!
            try JSONEncoder().encode(DayCheckpointTests.analyzer.final(day, holes: true)).write(to: dir.appendingPathComponent("\(start).json"), options: .atomic)
        }
        var file: URL { dir.appendingPathComponent("\(start).jsonl") }
    }

    private func record(_ r: Rig, start: Int64 = DayCheckpointTests.start, points: Int = 5) throws -> Recording {
        let rec = try Recording(r.days, start: start)
        r.phone.current = start
        if points > 0 { rec.ski(points) }
        return rec
    }

    private func delete(_ r: Rig, _ start: Int64) throws {
        r.marks.deleting(start)
        let store = try DayStore(dir: r.days)
        for e in store.days() where e.start == start { store.delete(e) }
    }

    private func until(_ what: String, _ done: () -> Bool) async throws {
        for _ in 0..<3000 {
            if done() { return }
            try await Task.sleep(nanoseconds: 10_000_000)
        }
        XCTFail("waited 30 s for: \(what)")
    }

    // MARK: the shared fixture and the switch

    /// Every difference from tools/fixtures/dayrec-summary.json, finished days and checkpoints both.
    private func fixtureProblems() throws -> [String] {
        let fx = try XCTUnwrap(JSON.parse(Data(contentsOf: Repo.root.appendingPathComponent("tools/fixtures/dayrec-summary.json"))))
        var out: [String] = []
        for list in ["cases", "running"] {
            if fx.objects(list).isEmpty { out.append("no \(list)") }
            for c in fx.objects(list) {
                let result: JSON? = c["result"]?.isNull == false ? c["result"] : Optional<JSON>.none
                let got = DayUploadSummary.make(result: result, end: c.str("end"), points: c.int("points"), mode: c.str("mode"))
                if got != c["summary"] { out.append("\(list): \(c.string("name"))") }
            }
        }
        return out
    }

    /// The answers table of APP-RULES.md.
    private func ruleProblems() -> [String] {
        let table: [(ServerError, DayCheckpointRules.After)] = [
            (ServerError("off", 409), .off), (ServerError("bad_shape", 400), .stopRecording),
            (ServerError("invalid_input", 400), .stopRecording), (ServerError("rate_limited", 400), .stopToday),
            (ServerError("not_yours", 403), .newId), (ServerError("no_session", 401), .nextTick(reason: "not_signed_in")),
            (ServerError("http_500", 500), .nextTick(reason: "server")), (ServerError("http_429", 429), .nextTick(reason: "rate")),
        ]
        var out = table.filter { DayCheckpointRules.after($0.0) != $0.1 }.map { "answer \($0.0.code)" }
        if DayCheckpointRules.everyMs != 900_000 { out.append("not every 15 minutes") }
        return out
    }

    func testBothFixtureLists() throws { XCTAssertEqual(try fixtureProblems(), []) }
    func testTheAnswersTable() { XCTAssertEqual(ruleProblems(), []) }

    /// The constant stays off until the shared cases and the rules are green and the contract no longer says "no app sends them".
    func testTheSwitchIsOnOnlyWhenEverythingIsGreen() throws {
        var problems = try fixtureProblems() + ruleProblems()
        let contract = try String(contentsOf: Repo.root.appendingPathComponent("server/CONTRACT.md"), encoding: .utf8)
        if contract.contains("no app sends them before they are live") { problems.append("the server step is not live (server/CONTRACT.md)") }
        XCTAssertTrue(!DayCheckpointRules.live || problems.isEmpty, "DayCheckpointRules.live is on, but: \(problems)")
    }

    // MARK: sending

    func testARunningDayIsSentAndTheFinalSummaryReplacesIt() async throws {
        let r = try rig(), rec = try record(r)
        await r.tick()
        XCTAssertEqual(r.phone.sent.last?["health"]?["end"], "running")
        XCTAssertEqual(r.phone.sent.last?["health"]?["analysis"], "ok")
        XCTAssertEqual(r.phone.sent.last?["health"]?["points"], 5)
        rec.ski()
        await r.tick()
        try rec.end()
        r.phone.current = nil
        await r.finals.pass(); await r.finals.pass()
        XCTAssertEqual(r.phone.calls, ["running", "running", "user"])
        XCTAssertEqual(Set(r.phone.ids).count, 1, "one row")
        XCTAssertEqual(r.book.starts(), [], "the mark has the id now")
        XCTAssertEqual(r.phone.events.map { Set($0.keys) }, [["result", "phase", "ms"], ["result", "attempts", "ms"]])
    }

    func testAnUnchangedSummaryIsNotSent() async throws {
        let r = try rig(), rec = try record(r)
        await r.tick(); await r.tick()
        XCTAssertEqual(r.phone.calls.count, 1)
        rec.ski(1)
        await r.tick()
        XCTAssertEqual(r.phone.calls.count, 2)
    }

    func testNeverTwoWithinTheQuarterOfAnHourAndNotBeforeTheFirst() async throws {
        let r = try rig(), rec = try record(r)
        r.phone.now += Self.every - 1
        await r.checkpoints.tick()
        XCTAssertEqual(r.phone.configAsked, 0, "nothing at the start of a recording")
        r.phone.now += 1
        await r.checkpoints.tick()
        rec.ski()
        r.phone.now += Self.every - 1
        await r.checkpoints.tick()
        XCTAssertEqual(r.phone.calls.count, 1)
        r.phone.now += 1
        await r.checkpoints.tick()
        XCTAssertEqual(r.phone.calls.count, 2)
    }

    func testBeforeAnyReadingAndBeforeTheAnalysisIsReady() async throws {
        let r = try rig(), rec = try record(r, points: 0)
        await r.tick()
        XCTAssertEqual(r.phone.sent.last?["health"]?["analysis"], "no_points")
        rec.ski()
        r.phone.ready = false
        await r.tick()
        XCTAssertEqual(r.phone.calls.count, 1, "a poorer summary is never sent")
        r.phone.ready = true
        await r.tick()
        XCTAssertEqual(r.phone.sent.last?["health"]?["analysis"], "ok")
    }

    func testAHalfWrittenLastLineIsDropped() throws {
        let r = try rig(), rec = try record(r, points: 3)
        let text = try Data(contentsOf: rec.file), copy = r.days.appendingPathComponent("copy.jsonl")
        let t = Self.start + 9000
        // the second would parse, but its end is not written yet
        for half in [#"{"t":\#(t),"la":42.4"#, #"{"t":\#(t),"la":42.4,"lo":44.4,"ha":5}"#] {
            try (text + Data(half.utf8)).write(to: copy)
            let day = try XCTUnwrap(DayCheckpointer.snapshot(copy))
            XCTAssertEqual(day.points.count, 3)
            XCTAssertEqual(day.dropped, 0)
        }
        try text.write(to: copy)
        XCTAssertEqual(try DayCheckpointer.snapshot(copy), DayJournal.read(text))
        XCTAssertNil(try DayCheckpointer.snapshot(r.days.appendingPathComponent("none.jsonl")))
    }

    // MARK: the answers

    func testAFailedCheckpointWaitsForTheNextTickAndIsReportedOnce() async throws {
        let r = try rig(), rec = try record(r)
        r.phone.putError = Offline("no answer")
        await r.tick(); await r.tick()
        XCTAssertEqual(r.phone.calls.count, 2, "one try a tick")
        r.phone.putError = ServerError("http_500", 500)
        await r.tick()
        r.phone.putError = Offline("Code=-1001")
        await r.tick()
        XCTAssertEqual(r.phone.reasons, [.string("network"), .string("server"), .string("timeout")])
        XCTAssertTrue(r.phone.events.allSatisfy { $0["phase"] == .string("running") && $0["attempts"] == nil })
        XCTAssertNil(r.marks.mark(rec.start), "never the final summary's mark")
        r.phone.putError = nil
        try rec.end()
        r.phone.current = nil
        await r.finals.pass()
        XCTAssertEqual(r.phone.events.last?["attempts"], .int(1), "the final summary starts with a clean count")
        XCTAssertEqual(r.phone.events.last?["result"], .string("ok"))
        XCTAssertEqual(Set(r.phone.ids).count, 1)
    }

    func testBadShapeStopsThisRecordingOnlyAndTheFinalStillGoes() async throws {
        let r = try rig(), rec = try record(r)
        r.phone.putError = ServerError("bad_shape", 400)
        await r.tick()
        r.phone.putError = nil
        rec.ski()
        await r.tick()
        XCTAssertEqual(r.phone.calls, ["running"])
        try rec.end()
        r.phone.current = nil
        await r.finals.pass(); await r.finals.pass()
        XCTAssertEqual(r.phone.calls, ["running", "user"])
        XCTAssertEqual(r.marks.mark(rec.start)?.sent, true)
        _ = try record(r, start: r.phone.now)
        await r.tick()
        XCTAssertEqual(r.phone.calls, ["running", "user", "running"])
    }

    func testRateLimitedStopsUntilTomorrowAndTheFinalStillGoes() async throws {
        let r = try rig(), rec = try record(r)
        r.phone.putError = ServerError("rate_limited", 400)
        await r.tick()
        r.phone.putError = nil
        rec.ski()
        await r.tick()
        XCTAssertEqual(r.phone.calls, ["running"])
        XCTAssertEqual(r.phone.reasons, [.string("rate")])
        try rec.end()
        r.phone.current = nil
        await r.finals.pass()
        XCTAssertEqual(r.phone.calls, ["running", "user"])
        _ = try record(r, start: r.phone.now)
        await r.tick()
        XCTAssertEqual(r.phone.calls.count, 2, "another recording of the same day")
        r.phone.now += Self.dayMs
        await r.tick()
        XCTAssertEqual(r.phone.calls.count, 3)
    }

    func testTheSwitchOffIsAskedOnceADayAndSaysNothing() async throws {
        let r = try rig(), rec = try record(r)
        r.phone.allowed = false
        await r.tick(); await r.tick()
        XCTAssertEqual(r.phone.configAsked, 1)
        XCTAssertEqual(r.phone.calls, [])
        r.phone.now += Self.dayMs
        r.phone.allowed = true
        r.phone.putError = ServerError("off", 409)
        await r.tick(); await r.tick()
        XCTAssertEqual(r.phone.calls, ["running"])
        XCTAssertEqual(r.phone.events.count, 0)
        // the final summary asks for itself
        r.phone.putError = nil
        try rec.end()
        r.phone.current = nil
        await r.finals.pass()
        XCTAssertEqual(r.phone.calls, ["running", "user"])
    }

    func testNothingOfflineOrFromBeforeThisVersion() async throws {
        let r = try rig()
        _ = try record(r)
        r.phone.network = .offline
        await r.tick()
        let old = try rig(since: Self.start + 1)
        _ = try record(old)
        await old.tick()
        XCTAssertEqual(r.phone.configAsked + old.phone.configAsked, 0)
        XCTAssertEqual(r.phone.events.count, 0)
    }

    func testSomeoneElsesIdIsLeft() async throws {
        let r = try rig(), rec = try record(r)
        r.phone.putError = ServerError("not_yours", 403)
        await r.tick()
        r.phone.putError = nil
        await r.tick()
        XCTAssertEqual(Set(r.phone.ids).count, 2)
        try rec.end()
        r.phone.current = nil
        await r.finals.pass()
        XCTAssertEqual(r.phone.ids[1], r.phone.ids[2])
    }

    // MARK: the end and a delete

    func testNothingAfterTheFinalSummaryOrAfterTheEnd() async throws {
        let r = try rig(), rec = try record(r)
        await r.tick()
        try rec.end()
        await r.tick() // as if the tick still saw it recording
        r.phone.current = nil
        await r.finals.pass()
        r.phone.current = rec.start
        await r.tick()
        XCTAssertEqual(r.phone.calls, ["running", "user"])
    }

    func testNothingAfterADeleteAndTheRowIsDeleted() async throws {
        let r = try rig(), rec = try record(r)
        await r.tick()
        let id = r.phone.ids[0]
        try delete(r, rec.start)
        await r.tick()
        r.phone.current = nil
        await r.finals.pass(); await r.finals.pass()
        XCTAssertEqual(r.phone.calls, ["running", "delete \(id)"])
        XCTAssertEqual(r.book.starts(), [])
    }

    func testDeleteAllTakesTheCheckpointsToo() async throws {
        let r = try rig(), rec = try record(r)
        await r.tick()
        r.phone.current = nil
        r.marks.deletingAll([rec.start], hasSession: true)
        try DayStore(dir: r.days).deleteAll()
        await r.finals.pass()
        XCTAssertEqual(r.phone.calls, ["running", "delete_all"])
        XCTAssertEqual(r.book.starts(), [])
    }

    func testADayDeletedWhileTheSummaryIsMadeIsNotSent() async throws {
        let r = try rig(), rec = try record(r), file = rec.file
        r.phone.analyse = { day in
            try? FileManager.default.removeItem(at: file)
            return Self.analyzer.final(day, holes: true)
        }
        await r.tick()
        XCTAssertEqual(r.phone.calls, [])
    }

    /// Deleted while the checkpoint is in the air: the server's delete goes after it, never before.
    func testADeleteWaitsForTheCheckpointInTheAir() async throws {
        let r = try rig(), rec = try record(r), gate = Gate()
        r.phone.onPut = { await gate.wait() }
        let tick = Task { await r.tick() }
        try await until("the put") { r.phone.calls.count == 1 }
        try delete(r, rec.start)
        r.phone.current = nil
        let pass = Task { await r.finals.pass() }
        try await Task.sleep(nanoseconds: 100_000_000)
        XCTAssertEqual(r.phone.calls, ["running"])
        gate.open()
        await tick.value; await pass.value
        XCTAssertEqual(r.phone.calls, ["running", "delete \(r.phone.ids[0])"])
    }

    func testARecordingCutByAKillKeepsItsRow() async throws {
        let r = try rig(), rec = try record(r)
        await r.tick()
        r.phone.current = nil // the app was gone: the day is cut
        await r.finals.pass()
        XCTAssertEqual(r.phone.calls, ["running"])
        let again = try Recording(resuming: r.days, start: rec.start)
        r.phone.current = rec.start
        again.ski()
        await r.tick()
        try again.end("crash_recovery")
        r.phone.current = nil
        await r.finals.pass()
        XCTAssertEqual(r.phone.calls, ["running", "running", "crash_recovery"])
        XCTAssertEqual(Set(r.phone.ids).count, 1)
    }

    func testTicksFromManySidesSendOnce() async throws {
        let r = try rig()
        _ = try record(r)
        r.phone.now += Self.every
        await withTaskGroup(of: Void.self) { g in
            for _ in 0..<4 { g.addTask { await r.checkpoints.tick(); await r.finals.pass() } }
        }
        XCTAssertEqual(r.phone.calls, ["running"])
    }

    // MARK: the identity (architect follow-up 13)

    func testTheFirstDueCheckpointMakesTheIdentityOnce() async throws {
        let r = try rig()
        r.phone.session = false
        r.phone.mayMake = true
        let rec = try record(r)
        await r.checkpoints.tick() // the start of the recording
        r.phone.ready = false
        await r.tick()
        XCTAssertEqual(r.phone.identityAsked, 0, "nothing to send yet, so no identity")
        r.phone.ready = true
        await r.tick()
        XCTAssertEqual(r.phone.made, 1)
        rec.ski()
        await r.tick()
        try rec.end()
        r.phone.current = nil
        await r.finals.pass()
        XCTAssertEqual(r.phone.calls, ["running", "running", "user"])
        XCTAssertEqual(r.phone.made, 1)
        XCTAssertEqual(r.phone.identityAsked, 1)
    }

    func testNoIdentityWhileOffOfflineOrForAShortRecording() async throws {
        let r = try rig()
        r.phone.session = false
        r.phone.mayMake = true
        let rec = try record(r)
        r.phone.allowed = false
        await r.tick()
        r.phone.allowed = true
        r.phone.now += Self.dayMs
        r.phone.network = .offline
        await r.tick()
        r.phone.network = .wifi
        try rec.end() // before its first checkpoint
        await r.tick()
        XCTAssertEqual(r.phone.identityAsked, 0)
    }

    func testAFailedSignInSkipsThisCheckpointOnly() async throws {
        let r = try rig()
        r.phone.session = false
        r.phone.mayMake = true
        _ = try record(r)
        r.phone.signIn = ServerError("over_request_rate_limit", 429)
        await r.tick()
        XCTAssertEqual(r.phone.identityAsked, 1, "one try, no loop")
        r.phone.signIn = Offline("no answer")
        await r.tick()
        XCTAssertEqual(r.phone.identityAsked, 2)
        XCTAssertEqual(r.phone.calls, [])
        XCTAssertEqual(r.phone.reasons, [.string("rate"), .string("network")])
        r.phone.signIn = nil // the limit is the sign-in's: the next tick is not held back
        await r.tick()
        XCTAssertEqual(r.phone.made, 1)
        XCTAssertEqual(r.phone.calls, ["running"])
    }

    func testWhereNoIdentityMayBeMadeNothingIsSent() async throws {
        let r = try rig()
        r.phone.session = false
        _ = try record(r)
        await r.tick(); await r.tick()
        XCTAssertEqual(r.phone.calls, [])
        XCTAssertEqual(r.phone.reasons, [.string("not_signed_in")])
    }

    func testARecordingDeletedDuringTheSignInIsNotSent() async throws {
        let r = try rig()
        r.phone.session = false
        r.phone.mayMake = true
        let file = try record(r).file
        r.phone.onSignIn = { try? FileManager.default.removeItem(at: file) }
        await r.tick()
        XCTAssertEqual(r.phone.identityAsked, 1)
        XCTAssertEqual(r.phone.calls, [])
    }

    private final class SignUps: Transport, @unchecked Sendable {
        private let lock = NSLock()
        private var answers = [429, 0, 200], _urls: [String] = []
        var urls: [String] { lock.withLock { _urls } }
        func send(_ req: HTTPRequest) async throws -> HTTPResponse {
            let status = lock.withLock { () -> Int in _urls.append(req.url); return answers.isEmpty ? 500 : answers.removeFirst() }
            if status == 0 { throw Offline("no answer") }
            return HTTPResponse(status, status == 200
                ? #"{"access_token":"a","refresh_token":"r","expires_in":999999999,"user":{"id":"guest","is_anonymous":true}}"#
                : #"{"error_code":"over_request_rate_limit"}"#)
        }
    }

    /// The same through the app's real guest path (`ServerClient.currentOrGuest`): refused, no answer, made; then reused.
    func testTheRealGuestPathSignsUpOnce() async throws {
        let r = try rig(), rec = try record(r), web = SignUps()
        let server = ServerClient(url: "https://test", key: "k", store: MemorySessionStore(), transport: web)
        r.phone.realIdentity = { try await server.currentOrGuest().userId }
        await r.tick(); await r.tick()
        XCTAssertEqual(r.phone.calls, [])
        await r.tick()
        rec.ski()
        await r.tick()
        try rec.end()
        r.phone.current = nil
        await r.finals.pass()
        XCTAssertEqual(r.phone.calls, ["running", "running", "user"])
        XCTAssertEqual(web.urls, Array(repeating: "https://test/auth/v1/signup", count: 3))
    }

    /// The recording card not accepted, or accepted after this recording began: no checkpoint, no identity, no question.
    func testARecordingFromBeforeTheAcceptanceSendsNoCheckpoint() async throws {
        let r = try rig()
        r.phone.session = false
        r.phone.mayMake = true
        let rec = try record(r)
        for a in [nil, Disclosure.Accepted(version: 1, at: Self.start + 1)] {
            r.phone.accepted = a
            await r.tick()
        }
        try rec.end()
        r.phone.current = nil
        await r.finals.pass()
        XCTAssertEqual(r.phone.calls, [])
        XCTAssertEqual(r.phone.configAsked + r.phone.identityAsked, 0)
        XCTAssertTrue(r.phone.events.isEmpty)
        XCTAssertNil(r.book.page(Self.start))
    }

    /// A guard over the sources: only the upload's own files ask for the anonymous identity, never the recorder.
    func testTheRecorderNeverReachesTheUploadOrAnIdentity() throws {
        let folder = Repo.root.appendingPathComponent("app/ios/Gudi/DayRec")
        let words = ["currentOrGuest", "signInAnonymously", "DayUpload", "DayCheckpoint", "ServerClient", "serverClient"]
        func text(_ p: String) throws -> String { try String(contentsOf: folder.appendingPathComponent(p), encoding: .utf8) }
        for f in ["DayRecorder.swift", "DayLive.swift"] {
            let s = try text(f)
            XCTAssertEqual(words.filter { s.contains($0) }, [], f)
        }
        var makers: [String] = []
        for case let u as URL in try XCTUnwrap(FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil)) where u.pathExtension == "swift" {
            let n = try String(contentsOf: u, encoding: .utf8).components(separatedBy: "currentOrGuest()").count - 1
            makers += Array(repeating: u.lastPathComponent, count: n)
        }
        XCTAssertEqual(makers, ["DayUploadCenter.swift"], "the one create call")
    }

    // MARK: the recorder is untouched

    /// Everything in the recorder's folder: names, bytes and times of the last write, the folder's own too.
    private func all(_ dir: URL) throws -> [String: String] {
        let fm = FileManager.default
        func time(_ u: URL) throws -> String { "\((try fm.attributesOfItem(atPath: u.path)[.modificationDate] as? Date)?.timeIntervalSince1970 ?? -1)" }
        var out = ["": try time(dir)]
        for n in try fm.contentsOfDirectory(atPath: dir.path) {
            let u = dir.appendingPathComponent(n)
            out[n] = try time(u) + " " + (try Data(contentsOf: u).base64EncodedString())
        }
        return out
    }

    func testTheRecordersFolderIsNeverWritten() async throws {
        let r = try rig()
        _ = try record(r)
        try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSince1970: 1_000_000)], ofItemAtPath: r.days.path)
        let before = try all(r.days)
        let answers: [Error?] = [nil, Offline("cut"), ServerError("http_500", 500), ServerError("not_yours", 403),
                                 ServerError("rate_limited", 400), ServerError("off", 409), ServerError("bad_shape", 400)]
        for a in answers {
            r.phone.putError = a
            var page = r.book.page(Self.start) ?? .init()
            page.taken = nil // so every answer is reached with the same day
            r.book.save(page, Self.start)
            r.book.save(DayCheckpointBook.State())
            await r.tick()
        }
        XCTAssertEqual(r.phone.calls.count, answers.count)
        XCTAssertEqual(try all(r.days), before, "not even a file that came and went")
    }

    func testTheDayFileIsTheSameWithAndWithoutCheckpoints() async throws {
        func journal(checkpoints: Bool) async throws -> (Data, Int) {
            let r = try rig(), rec = try record(r, points: 0)
            for i in 0..<200 {
                rec.ski(1, sync: false) // the writer's own rhythm: to the disk every 30 seconds
                if checkpoints && i % 20 == 0 { await r.tick() }
            }
            try rec.end()
            XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: r.days.path).sorted(), ["\(rec.start).json", "\(rec.start).jsonl"])
            return (try Data(contentsOf: rec.file), r.phone.calls.count)
        }
        let off = try await journal(checkpoints: false), on = try await journal(checkpoints: true)
        XCTAssertEqual(off.0, on.0)
        XCTAssertEqual(off.1, 0)
        XCTAssertGreaterThan(on.1, 3)
    }

    private final class Gate: @unchecked Sendable {
        private let lock = NSLock()
        private var isOpen = false
        func open() { lock.withLock { isOpen = true } }
        var opened: Bool { lock.withLock { isOpen } }
        func wait() async { while !opened { try? await Task.sleep(nanoseconds: 5_000_000) } }
        func block() { while !opened { Thread.sleep(forTimeInterval: 0.005) } }
    }

    /// While a checkpoint hangs in its analysis, and again while its request hangs, the recorder does all it ever does:
    /// writes readings, closes the day and writes its result.
    func testTheRecorderNeverWaitsForACheckpoint() async throws {
        for inAnalysis in [true, false] {
            let r = try rig(), rec = try record(r, points: 30), gate = Gate(), here = Gate(), done = Gate()
            if inAnalysis {
                r.phone.analyse = { day in here.open(); gate.block(); return Self.analyzer.final(day, holes: true) }
            } else {
                r.phone.onPut = { here.open(); await gate.wait() }
            }
            let tick = Task { await r.tick() }
            try await until("the checkpoint hangs") { here.opened }
            DispatchQueue(label: "recorder").async {
                rec.ski(30)
                try? rec.end()
                done.open()
            }
            try await until("the recorder") { done.opened }
            XCTAssertFalse(gate.opened)
            XCTAssertEqual(DayJournal.read(try Data(contentsOf: rec.file))?.points.count, 60)
            r.phone.current = nil
            gate.open()
            await tick.value
            XCTAssertEqual(r.phone.calls, inAnalysis ? [] : ["running"], "a day that ended meanwhile is the final summary's")
        }
    }

    // MARK: the clock

    private final class Log: @unchecked Sendable {
        private let lock = NSLock()
        private var _ticks = 0, _ended = 0, _recording = true
        var ticks: Int { lock.withLock { _ticks } }
        var ended: Int { lock.withLock { _ended } }
        var recording: Bool { get { lock.withLock { _recording } } set { lock.withLock { _recording = newValue } } }
        func tick() { lock.withLock { _ticks += 1 } }
        func end() { lock.withLock { _ended += 1 } }
    }

    func testTheClockTicksWhileRecordingAndSaysWhenItEnded() async throws {
        let log = Log()
        let clock = DayCheckpointClock(everyMs: 30, recording: { log.recording }, tick: { log.tick() }, ended: { log.end() })
        clock.start(); clock.start()
        XCTAssertEqual(log.ticks, 0, "nothing at the start")
        try await until("three ticks") { log.ticks >= 3 }
        log.recording = false
        try await until("the end") { log.ended == 1 }
        let n = log.ticks
        try await Task.sleep(nanoseconds: 200_000_000)
        XCTAssertEqual(log.ticks, n)
        XCTAssertEqual(log.ended, 1)
        log.recording = true
        clock.start()
        try await until("another recording") { log.ticks > n }
        clock.stop()
    }

    func testAStoppedClockIsSilent() async throws {
        let log = Log()
        let clock = DayCheckpointClock(everyMs: 100, recording: { log.recording }, tick: { log.tick() }, ended: { log.end() })
        clock.start(); clock.stop()
        try await Task.sleep(nanoseconds: 400_000_000)
        XCTAssertEqual(log.ticks + log.ended, 0)
    }
}
