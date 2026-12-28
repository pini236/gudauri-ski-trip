import XCTest
import CoreLocation
import SwiftUI
import GudiData
import GudiDomain
@testable import Gudi

/// The real recorder in the app, fed as the system feeds it (27.12.2026, docs/handoff/2026-12-27-ios-recording-check/REPORT.md):
/// a kill and a reopen, trips to the background, and the stop by itself. A name with `Today` pins a finding of the report, not a
/// wish: it changes with the fix. The fixes of 28.12.2026 (docs/handoff/2026-12-27-ios-recording-cut/NOTES.md) are here too.
final class RecordingCheckTests: XCTestCase {
    private var before: Set<Int64> = []

    @MainActor override func setUp() async throws {
        before = Set(try DayStore(dir: DayRecorder.folder).days().map(\.start))
    }

    @MainActor override func tearDown() async throws {
        let store = try DayStore(dir: DayRecorder.folder)
        for e in store.days() where !before.contains(e.start) { RecordingDelete.delete(e.start, dir: DayRecorder.folder) }
    }

    /// A recording begins without the location question (the simulator's answer to it cannot be given from here).
    @MainActor private func begun() async throws -> DayRecorder {
        let rec = DayRecorder()
        if rec.isCut { rec.dismissInterrupted() }
        DayRecorder.accuracyDone(rec)(nil)
        for _ in 0..<100 where !rec.recording { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertTrue(rec.recording)
        return rec
    }

    private func place(_ at: Date, dx: Double = 0, hacc: Double = 5) -> CLLocation {
        CLLocation(coordinate: .init(latitude: 42.4770 + dx / 111_320, longitude: 44.4760), altitude: 2200, horizontalAccuracy: hacc,
                   verticalAccuracy: 4, course: 0, courseAccuracy: 1, speed: 1, speedAccuracy: 0.5, timestamp: at)
    }

    @MainActor private func feed(_ rec: DayRecorder, _ l: [CLLocation]) async throws {
        rec.locationManager(CLLocationManager(), didUpdateLocations: l)
        try await Task.sleep(for: .milliseconds(30))
    }

    @MainActor private func newest() throws -> (DayStore.Entry, DayJournal.Day) {
        let e = try XCTUnwrap(DayStore.latest())
        return (e, try XCTUnwrap(DayJournal.read(Data(contentsOf: e.url))))
    }

    /// The app is gone with no stop and is opened again soon: the same day goes on with no question, three times on one date.
    @MainActor func testARecentCutDayGoesOnByItself() async throws {
        let kept = UserDefaults.standard.string(forKey: DayRecorder.autosKey)
        UserDefaults.standard.removeObject(forKey: DayRecorder.autosKey)
        defer { UserDefaults.standard.set(kept, forKey: DayRecorder.autosKey) }
        var rec = try await begun(), n = 0
        let start = try newest().0.start
        for round in 0...3 {
            for _ in 0..<5 {
                n += 1
                try await feed(rec, [place(Date(), dx: Double(n) * 5)])
            }
            rec.flush()
            let again = DayRecorder()
            XCTAssertTrue(again.isCut); XCTAssertTrue(again.deciding)
            again.launched(allowed: true)
            XCTAssertFalse(again.deciding)
            // the date in Gudauri could change between two rounds: then the count begins again, and this says nothing
            if round == 3 { XCTAssertTrue(again.isCut, "a fourth time the person is asked"); again.dismissInterrupted(); break }
            guard case .recording(_, let points) = again.state else { return XCTFail("it did not go on: \(again.state)") }
            XCTAssertEqual(points, n)
            rec = again
        }
        let (e, day) = try newest()
        XCTAssertEqual(e.start, start); XCTAssertEqual(day.points.count, n)
        XCTAssertEqual(day.events.filter { $0.ev == .resume }.count, 4) // three times by itself, and the closing line of the sheet
    }

    /// Without the location permission it is offered, not started and not touched.
    @MainActor func testACutDayIsOfferedWithoutThePermission() async throws {
        let rec = try await begun()
        try await feed(rec, [place(Date())])
        rec.flush()
        let bytes = try newest().0.bytes, again = DayRecorder()
        again.launched(allowed: false)
        XCTAssertTrue(again.isCut); XCTAssertFalse(again.deciding)
        XCTAssertEqual(try newest().0.bytes, bytes)
        again.dismissInterrupted()
    }

    /// What the next launch is told of the run before it: the permission went away and came back, and the system said that the app
    /// is closing. It outlives a launch that goes on with the day, and is gone with the stop.
    @MainActor func testTheMarkOfTheLastRun() async throws {
        let rec = try await begun()
        try await feed(rec, [place(Date())])
        XCTAssertEqual(DayRecorder.kept()?.permLost, false); XCTAssertEqual(DayRecorder.kept()?.terminated, false)
        // the simulator's own answer may be "not asked": first as on a phone that records
        rec.permission(.init(.whenInUse, precise: true))
        XCTAssertEqual(DayRecorder.kept()?.permLost, false)
        rec.permission(.init(.denied, precise: true))
        XCTAssertTrue(rec.noPermission); XCTAssertTrue(rec.recording)
        rec.permission(.init(.whenInUse, precise: true))
        XCTAssertFalse(rec.noPermission)
        DayRecorder.terminating(rec)(Notification(name: UIApplication.willTerminateNotification))
        let m = try XCTUnwrap(DayRecorder.kept())
        XCTAssertTrue(m.permLost); XCTAssertTrue(m.terminated); XCTAssertEqual(m.start, try newest().0.start)

        let again = DayRecorder(), autos = UserDefaults.standard.string(forKey: DayRecorder.autosKey)
        UserDefaults.standard.removeObject(forKey: DayRecorder.autosKey)
        defer { UserDefaults.standard.set(autos, forKey: DayRecorder.autosKey) }
        again.launched(allowed: true)
        XCTAssertTrue(again.recording)
        XCTAssertEqual(DayRecorder.kept()?.permLost, true); XCTAssertEqual(DayRecorder.kept()?.terminated, false)
        again.stop()
        XCTAssertNil(DayRecorder.kept())
    }

    /// The app is gone with no stop; the next launch offers the day, and closing it keeps every reading.
    @MainActor func testAKillAndAReopenThatClosesTheDay() async throws {
        let rec = try await begun(), t = Date()
        for i in 0..<120 { rec.locationManager(CLLocationManager(), didUpdateLocations: [place(t + Double(i), dx: Double(i) * 5)]) }
        try await Task.sleep(for: .milliseconds(300))
        rec.flush()
        let again = DayRecorder() // what the next launch makes
        guard case .interrupted(_, let n) = again.state else { return XCTFail("the cut day is not offered: \(again.state)") }
        XCTAssertEqual(n, 120)
        again.dismissInterrupted()
        XCTAssertEqual(again.state, .idle)
        let (_, day) = try newest()
        XCTAssertTrue(day.closed); XCTAssertEqual(day.points.count, 120); XCTAssertEqual(day.events.last?.reason, "crash_recovery")
        XCTAssertFalse(DayRecorder().isCut)
    }

    /// 500 trips to the background with readings between them: a flush each time, one file, nothing lost.
    @MainActor func testFiveHundredTripsToTheBackground() async throws {
        let rec = try await begun(), t = Date() // a millisecond apart: a day whose last reading is after its stop is not closed
        for i in 0..<500 {
            rec.locationManager(CLLocationManager(), didUpdateLocations: [place(t + Double(i) / 1000, dx: Double(i) * 5)])
            await Task.yield()
            rec.flush()
        }
        try await Task.sleep(for: .milliseconds(700))
        rec.stop()
        let (_, day) = try newest()
        XCTAssertEqual(day.points.count, 500); XCTAssertEqual(day.dropped, 0); XCTAssertTrue(day.closed)
    }

    /// FINDING: a GPS that repeats one place stops the day after an hour, whatever the skier does.
    @MainActor func testTodayAStuckGpsStopsTheDay() async throws {
        let rec = try await begun(), t = Date()
        for m in 0...59 { try await feed(rec, [place(t + Double(m) * 60)]) }
        XCTAssertTrue(rec.recording); XCTAssertNotNil(rec.idleWarnMin, "the notice of the last two minutes")
        try await feed(rec, [place(t + 3600)])
        XCTAssertFalse(rec.recording)
        XCTAssertEqual(try newest().1.events.last?.reason, "idle")
    }

    /// A first reading that the system kept from an hour ago is not written, and the day goes on.
    @MainActor func testAnOldFirstReadingIsIgnored() async throws {
        let rec = try await begun()
        try await feed(rec, [place(Date().addingTimeInterval(-3700))])
        XCTAssertNil(rec.last)
        try await feed(rec, [place(Date())])
        XCTAssertTrue(rec.recording)
        rec.stop()
        XCTAssertEqual(try newest().1.points.count, 1)
    }

    /// "Keep recording" on the notice really starts the hour again.
    @MainActor func testKeepRecordingStartsTheHourAgain() async throws {
        let rec = try await begun(), t = Date()
        for m in 0...59 { try await feed(rec, [place(t + Double(m) * 60)]) }
        XCTAssertNotNil(rec.idleWarnMin)
        rec.keepRecording()
        XCTAssertNil(rec.idleWarnMin)
        for m in 60...117 { try await feed(rec, [place(t + Double(m) * 60)]) }
        XCTAssertTrue(rec.recording); XCTAssertNil(rec.idleWarnMin)
        try await feed(rec, [place(t + 118 * 60)])
        XCTAssertNotNil(rec.idleWarnMin, "the notice again, before the end of the second hour")
    }

    /// "Go on" without the location permission: the cut day is not closed, no second one begins, and it is offered again.
    @MainActor func testGoingOnWithoutThePermissionKeepsTheDay() async throws {
        let status = CLLocationManager().authorizationStatus
        try XCTSkipIf(status == .authorizedWhenInUse || status == .authorizedAlways, "this simulator already allows location")
        let rec = try await begun()
        try await feed(rec, [place(Date())]); rec.flush()
        let count = try DayStore(dir: DayRecorder.folder).days().count
        let again = DayRecorder()
        XCTAssertTrue(again.isCut)
        again.resume()
        XCTAssertFalse(again.recording); XCTAssertFalse(again.isCut)
        XCTAssertFalse(try newest().1.closed)
        again.dismissState()
        try await Task.sleep(for: .milliseconds(900))
        XCTAssertTrue(again.isCut, "offered again")
        // allowed: the same file goes on
        again.resume()
        DayRecorder.accuracyDone(again)(nil)
        for _ in 0..<100 where !again.recording { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertTrue(again.recording)
        again.stop()
        XCTAssertEqual(try DayStore(dir: DayRecorder.folder).days().count, count)
        XCTAssertEqual(try newest().1.events.map(\.ev), [.start, .resume, .stop])
    }

    /// The day being recorded, read by its new part only: the engine's numbers are those of the whole file.
    @MainActor func testTheEngineReadsTheNewPart() async throws {
        let rec = try await begun(), t = Date()
        for part in 0..<3 {
            for i in 0..<40 { let k = Double(part * 40 + i); rec.locationManager(CLLocationManager(), didUpdateLocations: [place(t + k, dx: k * 5)]) }
            try await Task.sleep(for: .milliseconds(200)); rec.flush()
            let (e, day) = try newest()
            let read = await DayEngine.shared.journal(e)
            XCTAssertEqual(read, day); XCTAssertEqual(day.points.count, (part + 1) * 40)
        }
    }

    /// Readings with a poor accuracy are written; one that is not valid is not.
    @MainActor func testPoorReadings() async throws {
        let rec = try await begun(), t = Date()
        try await feed(rec, [place(t, hacc: 1500), place(t + 1, hacc: -1), place(t + 2, hacc: 90)])
        rec.stop()
        XCTAssertEqual(try newest().1.points.compactMap(\.hacc), [1500, 90])
    }

    /// Stopped with no reading at all: the recording stays, closed.
    @MainActor func testNoReception() async throws {
        let rec = try await begun()
        try await Task.sleep(for: .seconds(1))
        XCTAssertNil(rec.last)
        rec.stop()
        let (_, day) = try newest()
        XCTAssertEqual(day.points.count, 0); XCTAssertNotNil(day.events.last { $0.ev == .stop })
    }

    /// What an eight hour day costs while the recording page is up: the time of one refresh (every 5 s), the memory after 40 of
    /// them, and one frame of the painted day on the main thread (20 a second). Measured, not judged: written next to the shots.
    @MainActor func testCostOfALongDay() async throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        guard let one = DayJournal.read(try Data(contentsOf: root.appendingPathComponent("tools/fixtures/dayrec-logs/full_day.jsonl"))) else { return XCTFail("no fixture") }
        let span = one.points.last!.t - one.points.first!.t + 1000
        let rec = DayRecorder()
        if rec.isCut { rec.dismissInterrupted() }
        var lines = ["app test, one process (debug build, simulator)"]
        for hours in [1, 3, 5, 8] {
            let now = Int64(Date().timeIntervalSince1970 * 1000), shift = now - one.points.first!.t
            var out = DayJournal.encode(.header(.init(tz: "Asia/Tbilisi", resort: "gudauri", device: "test", start: now)))
            var n = 0, k: Int64 = 0
            while n < hours * 3600 { for p in one.points where n < hours * 3600 { var q = p; q.t += shift + k * span; out.append(DayJournal.encode(.point(q))); n += 1 }; k += 1 }
            try out.write(to: DayRecorder.folder.appendingPathComponent("\(now).jsonl"))
            let paint = LivePaint()
            let m0 = Self.footprint(); var peak = m0, c = Date()
            for _ in 0..<10 { await paint.refresh(recorder: rec, skiing: false); peak = max(peak, Self.footprint()) }
            let refresh = Date().timeIntervalSince(c) / 10
            // the same work the canvas does for one frame, with a stage whose projection is only arithmetic
            let segs = paint.day?.lines.reduce(0) { $0 + max($1.xy.count / 2 - 1, 0) } ?? 0
            let view = PaintFrame(day: paint.day)
            c = Date(); var frames = 0
            for _ in 0..<5 { let r = ImageRenderer(content: view.frame(width: 393, height: 852)); r.scale = 3; if r.cgImage != nil { frames += 1 } }
            let frame = Date().timeIntervalSince(c) / 5
            lines.append(String(format: "%d h: %.1f MB file, one refresh %.2f s, memory %.0f MB to a peak of %.0f, %d painted pieces, one frame of the painted day %.0f ms (%d drawn)",
                                hours, Double(out.count) / 1e6, refresh, Double(m0) / 1e6, Double(peak) / 1e6, segs, frame * 1000, frames))
            RecordingDelete.delete(now, dir: DayRecorder.folder)
            try await Task.sleep(for: .milliseconds(5))
        }
        let dir = root.appendingPathComponent("shots")
        if FileManager.default.fileExists(atPath: dir.path) {
            try (lines.joined(separator: "\n") + "\n").write(to: dir.appendingPathComponent("recording-app-tests.txt"), atomically: true, encoding: .utf8)
        }
        for l in lines { print("RECCHECK (a measurement, not an error: the workflow prints lines with this word) " + l) }
    }

    /// The painted day's strokes as `DayPaintLayer` draws them, over a flat projection.
    private struct PaintFrame: View {
        let day: DayPaint.Day?
        var body: some View {
            Canvas { ctx, size in
                for l in day?.lines ?? [] where l.xy.count >= 4 {
                    let pts = (0..<(l.xy.count / 2)).map { CGPoint(x: size.width / 2 + CGFloat(l.xy[$0 * 2]) / 25, y: size.height / 2 + CGFloat(l.xy[$0 * 2 + 1]) / 25) }
                    for pass in 0..<2 {
                        for i in 0..<(pts.count - 1) {
                            var p = Path(); p.move(to: pts[i]); p.addLine(to: pts[i + 1])
                            ctx.stroke(p, with: .color(pass == 0 ? .white : Color(rgb: DayPaint.day[min(max(l.band[min(i, l.band.count - 1)], 0), DayPaint.day.count - 1)])),
                                       style: StrokeStyle(lineWidth: pass == 0 ? 5 : 3, lineCap: .round))
                        }
                    }
                }
            }
        }
    }

    private static func footprint() -> UInt64 {
        var info = task_vm_info_data_t(), n = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let r = withUnsafeMutablePointer(to: &info) { $0.withMemoryRebound(to: integer_t.self, capacity: Int(n)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &n) } }
        return r == KERN_SUCCESS ? info.phys_footprint : 0
    }
}
