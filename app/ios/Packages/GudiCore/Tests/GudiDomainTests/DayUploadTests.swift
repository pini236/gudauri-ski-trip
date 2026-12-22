import XCTest
@testable import GudiDomain

/// The ski-day upload: the shared rule (tools/fixtures/dayrec-upload.json) and the worker against a fake server, with the
/// four cases of the brief (offline, a failure half way, a second recording, a cut recording).
final class DayUploadTests: XCTestCase {
    func testSharedCases() throws {
        let fx = try RulesFixture.load("dayrec-upload.json")
        XCTAssertEqual(RulesFixture.int(fx["mobile_max_kb"]), DayUploadRules.mobileMaxKb)
        for c in RulesFixture.objs(fx["cases"]) {
            let i = c["input"] as! [String: Any]
            let got = DayUploadRules.decide(sent: i["sent"] as! Bool, finished: i["finished"] as! Bool,
                                            beforeVersion: i["before_version"] as! Bool,
                                            flag: DayUploadRules.Flag(rawValue: i["flag"] as! String)!,
                                            kb: RulesFixture.int(i["kb"]),
                                            network: DayUploadRules.Network(rawValue: i["network"] as! String)!)
            XCTAssertEqual(got.rawValue, c["expect"] as! String, c["name"] as! String)
        }
    }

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
        var beginError: Error?
        /// The key whose PUT fails once.
        var failPut: String?
        /// A recording begins while this key's PUT is in the air, and the PUT would take long.
        var recordDuringPut: String?
        var cancelled = false

        var calls: [String] { lock.withLock { _calls } }
        var events: [[String: DayUploader.Value]] { lock.withLock { _events } }
        var results: [DayUploader.Value] { events.compactMap { $0["result"] } }
        func log(_ s: String) { lock.withLock { _calls.append(s) } }
        func add(_ e: [String: DayUploader.Value]) { lock.withLock { _events.append(e) } }

        func uploadAllowed() async throws -> Bool {
            configAsked += 1
            guard let allowed else { throw Offline("no config") }
            return allowed
        }
        func begin(recId: String, appVersion: String, startedAt: Int64, kb: Int) async throws -> [String: String] {
            log("begin \(recId)")
            if let e = beginError { throw e }
            return ["samples": "samples", "analysis": "analysis", "moments": "moments"]
        }
        func done(recId: String) async throws { log("done \(recId)") }
        func delete(recId: String) async throws { log("delete \(recId)") }
        func deleteAll() async throws { log("delete_all") }
        func put(url: String, body: Data, contentType: String, wifiOnly: Bool) async throws -> Int {
            log("put \(url)")
            if failPut == url { failPut = nil; throw Offline("cut") }
            if recordDuringPut == url {
                recordDuringPut = nil
                recording = true
                do { try await Task.sleep(nanoseconds: 20_000_000_000) } catch { cancelled = true; throw Offline("cancelled") }
            }
            return 200
        }
    }

    private func tempDir() -> URL {
        let d = FileManager.default.temporaryDirectory.appendingPathComponent("dayupload-\(UUID().uuidString)")
        addTeardownBlock { try? FileManager.default.removeItem(at: d) }
        return d
    }

    private func uploader(_ dir: URL, _ fake: Fake, since: Int64 = 0) -> DayUploader {
        var env = DayUploader.Env(client: fake, isRecording: { fake.recording }, identity: { fake.identityAsked += 1; return fake.signedIn ? "user" : nil }, network: { fake.network },
                                         gzip: { $0 }, event: { fake.add($0) }, report: { fake.log("report \($0)") },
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
        XCTAssertEqual(fake.calls.map { $0.split(separator: " ")[0] }, ["begin", "put", "put", "done"])
        XCTAssertEqual(fake.results.last, .string("ok"))
        XCTAssertEqual(DayUploadStore(dir: dir).mark(5000)?.sent, true)
    }

    func testFailureHalfWayRetriesTheSameRecording() async throws {
        let dir = tempDir(), fake = Fake()
        try day(dir, start: 5000)
        fake.failPut = "analysis"
        let up = uploader(dir, fake)
        await up.pass()
        let id = DayUploadStore(dir: dir).mark(5000)!.recId
        XCTAssertEqual(DayUploadStore(dir: dir).mark(5000)?.sent, false)
        XCTAssertEqual(fake.events.last?["reason"], .string("network"))
        XCTAssertFalse(fake.calls.contains("done \(id)"))
        await up.pass() // still backing off
        XCTAssertEqual(fake.calls.filter { $0.hasPrefix("begin") }.count, 1)
        fake.time += 61_000
        await up.pass()
        XCTAssertEqual(fake.calls.filter { $0 == "begin \(id)" }.count, 2)
        XCTAssertEqual(fake.calls.last, "done \(id)")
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
        XCTAssertEqual(fake.calls.filter { $0.hasPrefix("begin") }.count, 1)
        XCTAssertNil(DayUploadStore(dir: dir).mark(90_000))
    }

    func testRecordingThatBeginsCancelsTheRequestInTheAir() async throws {
        let dir = tempDir(), fake = Fake()
        try day(dir, start: 5000)
        fake.recordDuringPut = "samples"
        let up = uploader(dir, fake)
        let began = Date()
        await up.pass()
        XCTAssertLessThan(Date().timeIntervalSince(began), 10)
        XCTAssertTrue(fake.cancelled)
        XCTAssertEqual(fake.calls.last, "put samples") // nothing after it: no second file, no done, no error report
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
        fake.beginError = ServerError("off", 409)
        let up = uploader(dir, fake)
        await up.pass(); await up.pass()
        XCTAssertEqual(fake.results, [.string("off")])
        XCTAssertEqual(fake.events.first?["attempts"], .int(0))
        XCTAssertFalse(fake.calls.contains { $0.hasPrefix("put") })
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

    func testTooBigNeverAgain() async throws {
        let dir = tempDir(), fake = Fake()
        try day(dir, start: 5000)
        fake.beginError = ServerError("too_big", 400)
        let up = uploader(dir, fake)
        await up.pass(); await up.pass()
        XCTAssertEqual(fake.results, [.string("too_big")])
        XCTAssertEqual(fake.calls.count, 1)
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

    func testEventsCarryNoRecordingIdAndARoundedSize() async throws {
        let dir = tempDir(), fake = Fake()
        try day(dir, start: 5000)
        await uploader(dir, fake).pass()
        XCTAssertNil(fake.events.last?["rec_id"])
        XCTAssertEqual(fake.events.last?["kb"], .int(0))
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
