import XCTest
import GudiDomain
@testable import Gudi

/// The app never deletes a recording (Pini, 24.12.2026): the end-of-day path keeps a day with no descent on the phone.
final class DayKeptTests: XCTestCase {
    @MainActor private func check(points: Int) async throws {
        let store = try DayStore(dir: DayRecorder.folder)
        let now = Int64(Date().timeIntervalSince1970 * 1000)
        let start = now - 60_000
        let w = try store.begin(DayJournal.Header(tz: "Asia/Tbilisi", resort: "gudauri", device: "test", start: start, mode: "day"))
        for i in 0..<points {
            w.append(.point(DayJournal.Point(t: start + Int64(i) * 1000, lat: 42.4770, lon: 44.4760, alt: 2000, spd: 0, sacc: 1,
                                             hacc: 5, vacc: 5, crs: nil)))
        }
        try w.close(now, reason: "user")
        let journal = DayRecorder.folder.appendingPathComponent("\(start).jsonl")
        let result = DayRecorder.folder.appendingPathComponent("\(start).json")
        defer {
            try? FileManager.default.removeItem(at: journal)
            try? FileManager.default.removeItem(at: result)
        }
        XCTAssertEqual(DayStore.latest()?.start, start, "a newer recording was left by another test: it is the one that would be judged")
        let end = await ShellDayEnd.settle()
        guard case .noDescent(let d)? = end else { return XCTFail("expected the no-descent end, got \(String(describing: end))") }
        XCTAssertEqual(d.start, start, "the end is of this recording")
        XCTAssertEqual(d.located, points > 0); XCTAssertEqual(d.inResort, points > 0); XCTAssertNil(d.away)
        XCTAssertTrue(FileManager.default.fileExists(atPath: journal.path), "the journal of a day with no descent is kept")
        XCTAssertTrue(store.days().contains { $0.start == start }, "and it stays in the days store")
    }

    @MainActor func testAStillDayStays() async throws { try await check(points: 30) }

    @MainActor func testADayWithNoLocationStays() async throws { try await check(points: 0) }
}
