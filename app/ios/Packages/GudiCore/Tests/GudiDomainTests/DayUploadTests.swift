import XCTest
@testable import GudiDomain

/// The ski-day summary: the shared rule (tools/fixtures/dayrec-summary.json) and the worker against a fake server, with the
/// four cases of the brief (offline, a failure half way, a second recording, a cut recording).
final class DayUploadTests: XCTestCase {
    // MARK: the fake phone and server

    private final class Fake: DayUploadClient, @unchecked Sendable {
        private let lock = NSLock()
        private var _calls: [String] = []
        private var _events: [[String: DayUploader.Value]] = []
        var recording = false
        var signedIn = true
        var identityAsked = 0
        var allowed: Bool? = true
        var configAsked = 0
        var network = DayUploadRules.Network.wifi
        var time: Int64 = 1_000_000
        /// The next put throws this, once.
        var putError: Error?
        /// A recording begins while the put is in the air, and the put would take long.
        var recordDuringPut = false
        var cancelled = false
        var sent: [(day: String, summary: JSON)] = []
        var accepted: Disclosure.Accepted? = .init(version: 1, at: 0)
        var disclosures: [Int] = []

        var calls: [String] { lock.withLock { _calls } }
        var events: [[String: DayUploader.Value]] { lock.withLock { _events } }
        var results: [DayUploader.Value] { events.compactMap { $0["result"] } }
        func log(_ s: String) { lock.withLock { _calls.append(s) } }
        func add(_ e: [String: DayUploader.Value]) { lock.withLock { _events.append(e) } }

        func summaryAllowed() async throws -> Bool {
            configAsked += 1
            guard let allowed else { throw Offline("no config") }
            return allowed
        }
        func put(recId: String, day: String, appVersion: String, summary: JSON, disclosure: Int) async throws {
            log("put \(recId)")
            if let e = putError { putError = nil; throw e }
            if recordDuringPut {
                recordDuringPut = false
                recording = true
                do { try await Task.sleep(nanoseconds: 20_000_000_000) } catch { cancelled = true; throw Offline("cancelled") }
            }
            lock.withLock { sent.append((day, summary)); disclosures.append(disclosure) }
        }
        func delete(recId: String) async throws { log("delete \(recId)") }
        func deleteAll() async throws { log("delete_all") }
    }

    private func tempDir() -> URL {
        let d = FileManager.default.temporaryDirectory.appendingPathComponent("dayupload-\(UUID().uuidString)")
        addTeardownBlock { try? FileManager.default.removeItem(at: d) }
        return d
    }

    private func uploader(_ dir: URL, _ fake: Fake, since: Int64 = 0) -> DayUploader {
        var env = DayUploader.Env(client: fake, accepted: { fake.accepted }, isRecording: { fake.recording }, identity: { fake.identityAsked += 1; return fake.signedIn ? "user" : nil }, network: { fake.network },
                                         summarize: { _, _ in .obj(["v": 1]) }, event: { fake.add($0) }, report: { fake.log("report \($0)") },
                                         now: { fake.time }, appVersion: "1.3.2", since: since)
        env.watchEvery = 2_000_000
        return DayUploader(dir: dir, env: env)
    }

    /// A day of three readings; closed with its analysis beside it unless `open`.
    @discardableResult
    private func day(_ dir: URL, start: Int64, open: Bool = false) throws -> DayStore.Entry {
        let store = try DayStore(dir: dir)
        let w = try store.begin(.init(tz: "Asia/Tbilisi", resort: "gudauri", device: "iPhone", start: start))
        for i in 1...3 { w.append(.point(.init(t: start + Int64(i) * 1000, lat: 42.47, lon: 44.48, hacc: 5))) }
        if open { try w.sync() } else { try finish(dir, start: start, writer: w) }
        return store.days().first { $0.start == start }!
    }

    private func finish(_ dir: URL, start: Int64, writer: DayWriter, reason: String = "user") throws {
        try writer.close(start + 4000, reason: reason)
        try Data(#"{"points":3}"#.utf8).write(to: dir.appendingPathComponent("\(start).json"))
    }

    // MARK: the four cases

    func testRecordedOfflineSentWhenConnected() async throws {
        let dir = tempDir(), fake = Fake()
        try day(dir, start: 5000)
        fake.network = .offline
        let up = uploader(dir, fake)
        await up.pass(); await up.pass()
        XCTAssertEqual(fake.calls, [])
        XCTAssertEqual(fake.results, [.string("no_conn")]) // once a day
        fake.network = .wifi
        await up.pass(); await up.pass()
        XCTAssertEqual(fake.calls.map { $0.split(separator: " ")[0] }, ["put"])
        XCTAssertEqual(fake.sent.first?.day, "1970-01-01")
        XCTAssertEqual(fake.sent.first?.summary, .obj(["v": 1]))
        XCTAssertEqual(fake.results.last, .string("ok"))
        XCTAssertEqual(DayUploadStore(dir: dir).mark(5000)?.sent, true)
    }

    func testFailureHalfWayRetriesTheSameRecording() async throws {
        let dir = tempDir(), fake = Fake()
        try day(dir, start: 5000)
        fake.putError = Offline("cut")
        let up = uploader(dir, fake)
        await up.pass()
        let id = DayUploadStore(dir: dir).mark(5000)!.recId
        XCTAssertEqual(DayUploadStore(dir: dir).mark(5000)?.sent, false)
        XCTAssertEqual(fake.events.last?["reason"], .string("network"))
        XCTAssertTrue(fake.sent.isEmpty)
        await up.pass() // still backing off
        XCTAssertEqual(fake.calls.filter { $0.hasPrefix("put") }.count, 1)
        fake.time += 61_000
        await up.pass()
        XCTAssertEqual(fake.calls.filter { $0 == "put \(id)" }.count, 2)
        XCTAssertEqual(fake.sent.count, 1)
        XCTAssertEqual(fake.events.last?["attempts"], .int(2))
    }

    func testSecondRecordingStopsTheUpload() async throws {
        let dir = tempDir(), fake = Fake()
        try day(dir, start: 5000)
        try day(dir, start: 90_000, open: true)
        fake.recording = true
        let up = uploader(dir, fake)
        await up.pass()
        XCTAssertEqual(fake.calls, [])
        XCTAssertNil(DayUploadStore(dir: dir).mark(5000))
        fake.recording = false
        await up.pass()
        // the finished day goes; the open one does not
        XCTAssertEqual(fake.calls.filter { $0.hasPrefix("put") }.count, 1)
        XCTAssertNil(DayUploadStore(dir: dir).mark(90_000))
    }

    func testRecordingThatBeginsCancelsTheRequestInTheAir() async throws {
        let dir = tempDir(), fake = Fake()
        try day(dir, start: 5000)
        fake.recordDuringPut = true
        let up = uploader(dir, fake)
        let began = Date()
        await up.pass()
        XCTAssertLessThan(Date().timeIntervalSince(began), 10)
        XCTAssertTrue(fake.cancelled)
        XCTAssertEqual(fake.calls.count, 1) // the put in the air, nothing after it and no error report
        XCTAssertEqual(fake.events.count, 0)
        XCTAssertEqual(DayUploadStore(dir: dir).mark(5000)?.sent, false)
        XCTAssertEqual(DayUploadStore(dir: dir).mark(5000)?.attempts, 0)
        fake.recording = false
        await up.pass()
        XCTAssertEqual(fake.results, [.string("ok")])
    }

    func testCutRecordingSentOnceFinished() async throws {
        let dir = tempDir(), fake = Fake()
        let e = try day(dir, start: 5000, open: true)
        let up = uploader(dir, fake)
        await up.pass()
        XCTAssertEqual(fake.calls, [])
        let w = try DayStore(dir: dir).resume(e, at: 9000)
        try finish(dir, start: 5000, writer: w, reason: "crash_recovery")
        await up.pass()
        XCTAssertEqual(fake.results, [.string("ok")])
    }

    // MARK: the rest

    func testOldDaysNeverSent() async throws {
        let dir = tempDir(), fake = Fake()
        try day(dir, start: 5000)
        await uploader(dir, fake, since: 6000).pass()
        XCTAssertEqual(fake.calls, [])
        XCTAssertEqual(fake.events.count, 0)
    }

    func testOffReportedOnceADayAndNothingSent() async throws {
        let dir = tempDir(), fake = Fake()
        try day(dir, start: 5000)
        fake.putError = ServerError("off", 409)
        let up = uploader(dir, fake)
        await up.pass()
        fake.putError = ServerError("off", 409) // still off on the next pass
        await up.pass()
        XCTAssertEqual(fake.results, [.string("off")])
        XCTAssertEqual(fake.events.first?["attempts"], .int(0))
        XCTAssertTrue(fake.sent.isEmpty)
    }

    func testIdentityAskedOnlyWhenAFinishedDayIsReady() async throws {
        let dir = tempDir(), fake = Fake()
        let up = uploader(dir, fake)
        await up.pass() // no days
        try day(dir, start: 5000, open: true)
        await up.pass()
        try day(dir, start: 90_000)
        fake.network = .offline
        await up.pass()
        XCTAssertEqual(fake.identityAsked, 0)
        fake.network = .wifi
        await up.pass()
        XCTAssertEqual(fake.identityAsked, 1)
    }

    func testNoIdentityNothingSent() async throws {
        let dir = tempDir(), fake = Fake()
        try day(dir, start: 5000)
        fake.signedIn = false
        await uploader(dir, fake).pass()
        XCTAssertEqual(fake.calls, ["report not_signed_in"])
        XCTAssertEqual(DayUploadStore(dir: dir).mark(5000)?.begun, false)
    }

    func testBadShapeNeverAgain() async throws {
        let dir = tempDir(), fake = Fake()
        try day(dir, start: 5000)
        fake.putError = ServerError("bad_shape", 400)
        let up = uploader(dir, fake)
        await up.pass()
        fake.time += 86_400_000
        await up.pass()
        XCTAssertEqual(fake.results, [.string("failed")])
        XCTAssertEqual(fake.events.first?["reason"], .string("bad_shape"))
        XCTAssertEqual(fake.calls.filter { $0.hasPrefix("put") }.count, 1)
        XCTAssertEqual(DayUploadStore(dir: dir).mark(5000)?.sent, true)
    }

    func testNotYoursPicksANewId() async throws {
        let dir = tempDir(), fake = Fake()
        try day(dir, start: 5000)
        fake.putError = ServerError("not_yours", 403)
        let up = uploader(dir, fake)
        await up.pass()
        fake.time += 61_000
        await up.pass()
        let puts = fake.calls.filter { $0.hasPrefix("put") }
        XCTAssertEqual(puts.count, 2)
        XCTAssertNotEqual(puts[0], puts[1])
        XCTAssertEqual(fake.results.last, .string("ok"))
    }

    func testRateLimitedWaitsADay() async throws {
        let dir = tempDir(), fake = Fake()
        try day(dir, start: 5000)
        fake.putError = ServerError("rate_limited", 400)
        let up = uploader(dir, fake)
        await up.pass()
        XCTAssertEqual(fake.events.first?["reason"], .string("rate"))
        fake.time += 3_600_000
        await up.pass()
        XCTAssertEqual(fake.calls.filter { $0.hasPrefix("put") }.count, 1)
        fake.time += 86_400_000
        await up.pass()
        XCTAssertEqual(fake.results.last, .string("ok"))
    }

    /// The config's `summary` field only; `upload` belongs to the old builds.
    func testConfigReadsSummaryOnly() throws {
        func answer(_ s: String) throws -> Bool {
            try ServerDayUploadClient.configAnswer(HTTPResponse(200, s))
        }
        XCTAssertTrue(try answer(#"{"upload":false,"summary":true}"#))
        XCTAssertFalse(try answer(#"{"upload":true}"#))
        XCTAssertFalse(try answer(#"{"upload":false,"summary":false}"#))
        XCTAssertThrowsError(try answer("<html>"))
    }

    /// What may leave the phone at all, the same cases as on Android.
    func testSharedDisclosureCases() throws {
        let fx = try XCTUnwrap(JSON.parse(Data(contentsOf: Repo.root.appendingPathComponent("tools/fixtures/dayrec-summary.json"))))
        XCTAssertFalse(fx.objects("disclosure").isEmpty)
        for c in fx.objects("disclosure") {
            guard case .number(let start)? = c["start"], let version = c.int("version") else { return XCTFail("no start") }
            var accepted: Disclosure.Accepted?
            if let a = c["accepted"], let v = a.int("version"), case .number(let at)? = a["at"] { accepted = .init(version: v, at: Int64(at)) }
            let sent = Disclosure.sends(accepted, start: Int64(start), version: version) ? accepted?.version : nil
            XCTAssertEqual(sent, c.int("disclosure"), c.string("name"))
        }
    }

    /// Not accepted, or accepted after the day began: no question, no identity, no request, no event and no mark; the day waits.
    func testNothingLeavesBeforeTheAcceptance() async throws {
        let dir = tempDir(), fake = Fake()
        try day(dir, start: 5000)
        let up = uploader(dir, fake)
        for a in [nil, Disclosure.Accepted(version: 1, at: 5001), Disclosure.Accepted(version: Disclosure.version - 1, at: 0)] {
            fake.accepted = a
            await up.pass()
        }
        XCTAssertEqual(fake.calls, [])
        XCTAssertEqual(fake.configAsked + fake.identityAsked, 0)
        XCTAssertTrue(fake.events.isEmpty)
        XCTAssertNil(DayUploadStore(dir: dir).mark(5000))
        // a day that begins at the acceptance goes, with the version; the one before it stays
        try day(dir, start: 9000)
        fake.accepted = .init(version: 1, at: 9000)
        await up.pass()
        XCTAssertEqual(fake.disclosures, [1])
        XCTAssertEqual(DayUploadStore(dir: dir).mark(9000)?.sent, true)
        XCTAssertNil(DayUploadStore(dir: dir).mark(5000))
    }

    func testThePutCarriesTheAcceptedVersion() {
        let b = ServerDayUploadClient.body(recId: "r", day: "2027-01-11", appVersion: "1.4.0", summary: .obj([:]), disclosure: 1)
        XCTAssertTrue(b.text.contains(#""disclosure":1"#), b.text)
        XCTAssertFalse(b.text.contains("1.0"), b.text)
    }

    /// The shared rule of the summary (tools/fixtures/dayrec-summary.json): the same result gives the same summary as
    /// on Android, and the row's date is the one on the mountain.
    func testSharedSummaryCases() throws {
        let fx = try XCTUnwrap(JSON.parse(Data(contentsOf: Repo.root.appendingPathComponent("tools/fixtures/dayrec-summary.json"))))
        XCTAssertFalse(fx.objects("cases").isEmpty)
        for c in fx.objects("cases") {
            let result: JSON? = c["result"]?.isNull == false ? c["result"] : Optional<JSON>.none
            let got = DayUploadSummary.make(result: result, end: c.str("end"), points: c.int("points"), mode: c.str("mode"))
            XCTAssertEqual(got, c["summary"], c.string("name"))
        }
        for d in fx.objects("days") {
            guard case .number(let start)? = d["start"] else { return XCTFail("no start") }
            XCTAssertEqual(DayUploadSummary.day(start: Int64(start), tz: d.str("tz")), d.string("day"))
        }
    }

    /// The path the app takes: the analysis file as the app writes it (a plain encoder, Swift's key names) and the
    /// journal's stop reason give the shared case's summary.
    func testSummaryFromTheAppsOwnAnalysisFile() throws {
        let fx = try XCTUnwrap(JSON.parse(Data(contentsOf: Repo.root.appendingPathComponent("tools/fixtures/dayrec-summary.json"))))
        let reference = JSONDecoder()
        reference.keyDecodingStrategy = .convertFromSnakeCase
        var checked = 0
        for c in fx.objects("cases") where c.string("name").hasPrefix("analyzer: ") {
            let saved = try reference.decode(DayRec.Analysis.self, from: XCTUnwrap(c["result"]).data)
            let day = DayJournal.Day(header: .init(tz: "Asia/Tbilisi", resort: "gudauri", device: "iPhone", start: 0),
                                     points: [], events: [.init(.stop, t: 1, reason: c.str("end"))], cut: false)
            let got = DayUploadSummary.make(day, analysis: try JSONEncoder().encode(saved))
            XCTAssertEqual(got, c["summary"], c.string("name"))
            checked += 1
        }
        XCTAssertGreaterThan(checked, 0)
    }

    /// A day the app has no analysis of still arrives (how it ended), and the analysis replaces it when it appears.
    func testNoAnalysisIsSentAndReplacedLater() async throws {
        let dir = tempDir(), fake = Fake()
        try day(dir, start: 5000)
        let file = dir.appendingPathComponent("5000.json")
        try FileManager.default.removeItem(at: file)
        let up = uploader(dir, fake)
        await up.pass(); await up.pass()
        XCTAssertEqual(fake.sent.count, 1)
        XCTAssertEqual(fake.sent.first?.summary["health"]?["analysis"], .string("failed"))
        try Data(#"{"points":3}"#.utf8).write(to: file)
        await up.pass(); await up.pass()
        XCTAssertEqual(fake.sent.count, 2)
        XCTAssertEqual(fake.sent.last?.summary, .obj(["v": 1]))
        let puts = fake.calls.filter { $0.hasPrefix("put") }
        XCTAssertEqual(puts.first, puts.last) // the same rec_id
    }

    func testDeleteAllIsOneServerCall() async throws {
        let dir = tempDir(), fake = Fake()
        try day(dir, start: 5000)
        let up = uploader(dir, fake)
        await up.pass()
        let marks = DayUploadStore(dir: dir)
        marks.deletingAll([5000], hasSession: true)
        try DayStore(dir: dir).deleteAll()
        XCTAssertNil(marks.mark(5000))
        await up.pass()
        XCTAssertEqual(fake.calls.last, "delete_all")
        XCTAssertEqual(marks.pendingDeletes(), [])
    }

    // MARK: "Delete everything" of the list by date (`RecordingDelete.everything`)

    /// Two recordings with everything the phone keeps of them, and the history that counts them.
    private func full(_ dir: URL) throws {
        for s in [Int64(5000), 9000] {
            try day(dir, start: s)
            try Data("{}".utf8).write(to: MomentsBook.momentsURL(dir, s))
        }
        try JSONEncoder().encode(DayRec.History()).write(to: dir.appendingPathComponent(MomentsBook.historyFile))
        try JSONEncoder().encode([Int64(5000), 9000]).write(to: dir.appendingPathComponent(MomentsBook.appliedFile))
    }

    private func files(_ dir: URL) throws -> [String: Data] {
        try Dictionary(uniqueKeysWithValues: FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)
            .map { ($0.lastPathComponent, try Data(contentsOf: $0)) })
    }

    func testEverythingGoesWithOneServerCall() async throws {
        let dir = tempDir(), fake = Fake()
        try full(dir)
        let up = uploader(dir, fake)
        await up.pass()
        XCTAssertEqual(fake.calls.filter { $0.hasPrefix("put") }.count, 2)
        XCTAssertTrue(RecordingDelete.everything(dir: dir, recording: false, hasSession: false), "sent once: owed also with no session")
        XCTAssertEqual(DayUploadStore(dir: dir).pendingDeletes(), [DayUploadStore.all], "one deletion of everything, none per recording")
        XCTAssertEqual(try files(dir).keys.sorted(), ["upload-deletes.json"], "journals, results, moments, marks and the history")
        await up.pass(); await up.pass()
        XCTAssertEqual(fake.calls.filter { $0.hasPrefix("delete") }, ["delete_all"])
        XCTAssertEqual(try files(dir).keys.sorted(), [])
        XCTAssertTrue(RecordingDelete.everything(dir: dir, recording: false, hasSession: false), "twice is harmless")
        XCTAssertEqual(try files(dir).keys.sorted(), [])
    }

    func testNothingIsTouchedWhileRecording() throws {
        let dir = tempDir()
        try full(dir)
        try day(dir, start: 12_000, open: true)
        let before = try files(dir)
        XCTAssertFalse(RecordingDelete.everything(dir: dir, recording: true, hasSession: true))
        XCTAssertEqual(try files(dir), before)
        // a cut one, with nothing recording, goes with the rest
        XCTAssertTrue(RecordingDelete.everything(dir: dir, recording: false, hasSession: false))
        XCTAssertNil(try DayStore(dir: dir).interrupted())
        XCTAssertEqual(try files(dir).keys.sorted(), [])
    }

    /// With no network the phone is empty at once; the server's deletion waits, and goes before a new recording's summary.
    func testOfflineItWaitsAndGoesFirst() async throws {
        let dir = tempDir(), fake = Fake()
        try full(dir)
        let up = uploader(dir, fake)
        await up.pass()
        fake.network = .offline
        XCTAssertTrue(RecordingDelete.everything(dir: dir, recording: false, hasSession: true))
        try day(dir, start: 20_000)
        await up.pass()
        XCTAssertEqual(fake.calls.count, 2, "only the two puts from before")
        XCTAssertEqual(DayUploadStore(dir: dir).pendingDeletes(), [DayUploadStore.all])
        fake.network = .wifi
        await up.pass()
        XCTAssertEqual(fake.calls.count, 4)
        XCTAssertEqual(fake.calls[2], "delete_all")
        XCTAssertTrue(fake.calls[3].hasPrefix("put"))
        XCTAssertEqual(DayUploadStore(dir: dir).pendingDeletes(), [])
    }

    func testNeverSentMakesNoCallAndNoIdentity() async throws {
        let dir = tempDir(), fake = Fake()
        try full(dir)
        XCTAssertTrue(RecordingDelete.everything(dir: dir, recording: false, hasSession: false))
        XCTAssertEqual(try files(dir).keys.sorted(), [], "nothing is owed")
        await uploader(dir, fake).pass()
        XCTAssertEqual(fake.calls, []); XCTAssertEqual(fake.identityAsked, 0)
    }

    /// Work that was going on while everything was deleted may write after it.
    func testWhatWasWrittenLateGoesToo() throws {
        let dir = tempDir(), history = dir.appendingPathComponent(MomentsBook.historyFile), applied = dir.appendingPathComponent(MomentsBook.appliedFile)
        try full(dir)
        XCTAssertTrue(RecordingDelete.everything(dir: dir, recording: false, hasSession: false))
        try Data("{}".utf8).write(to: dir.appendingPathComponent("5000.json"))
        try JSONEncoder().encode(DayRec.History()).write(to: history)
        try JSONEncoder().encode([Int64(5000)]).write(to: applied)
        RecordingDelete.everythingAgain([5000, 9000], dir: dir)
        XCTAssertEqual(try files(dir).keys.sorted(), [])
        // a new recording and its own history stay
        try day(dir, start: 20_000)
        try JSONEncoder().encode(DayRec.History()).write(to: history)
        try JSONEncoder().encode([Int64(20_000)]).write(to: applied)
        let before = try files(dir)
        RecordingDelete.everythingAgain([5000, 9000], dir: dir)
        XCTAssertEqual(try files(dir), before)
    }

    func testEventsCarryNoRecordingIdAndNoSize() async throws {
        let dir = tempDir(), fake = Fake()
        try day(dir, start: 5000)
        await uploader(dir, fake).pass()
        XCTAssertNil(fake.events.last?["rec_id"])
        XCTAssertNil(fake.events.last?["kb"])
    }

    func testSwitchOffOrUnknownMakesNoIdentity() async throws {
        let dir = tempDir(), fake = Fake()
        try day(dir, start: 5000)
        let up = uploader(dir, fake)
        fake.allowed = nil
        await up.pass()
        XCTAssertEqual(fake.events.count, 0)
        fake.allowed = false
        await up.pass(); await up.pass()
        XCTAssertEqual(fake.configAsked, 2) // once the answer is no, once a day
        XCTAssertEqual(fake.results, [.string("off")])
        XCTAssertEqual(fake.identityAsked, 0)
        XCTAssertEqual(fake.calls, [])
        fake.allowed = true
        fake.time += 86_400_000
        await up.pass()
        XCTAssertEqual(fake.results.last, .string("ok"))
    }

    func testDeletingASentDayQueuesTheServerDelete() async throws {
        let dir = tempDir(), fake = Fake()
        let e = try day(dir, start: 5000)
        let up = uploader(dir, fake)
        await up.pass()
        let marks = DayUploadStore(dir: dir)
        let id = marks.mark(5000)!.recId
        marks.deleting(e.start)
        try DayStore(dir: dir).delete(e)
        XCTAssertEqual(marks.pendingDeletes(), [id])
        fake.network = .offline
        await up.pass()
        XCTAssertEqual(marks.pendingDeletes(), [id])
        fake.network = .wifi
        await up.pass()
        XCTAssertEqual(fake.calls.last, "delete \(id)")
        XCTAssertEqual(marks.pendingDeletes(), [])
    }
}
