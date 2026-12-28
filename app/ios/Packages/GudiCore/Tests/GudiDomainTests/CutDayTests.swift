import XCTest
@testable import GudiDomain

/// Going on by itself, and how the last run ended (docs/ARCHITECTURE.md, follow-up 29): every limit from both sides.
final class CutDayTests: XCTestCase {
    typealias C = DayRec.CutDay
    /// 12.1.2027, 12:00 in Gudauri.
    private let noon: Int64 = 1_799_740_800_000
    private let min: Int64 = 60_000

    private func facts(_ change: (inout C.Facts) -> Void = { _ in }) -> C.Facts {
        var f = C.Facts(start: noon - 120 * min, last: noon - 10 * min, inside: true, mode: "day", allowed: true, autos: 0)
        change(&f); return f
    }

    func testGoesOn() {
        XCTAssertEqual(C.date(noon), "2027-01-12")
        XCTAssertTrue(C.goesOn(facts(), now: noon))
        XCTAssertTrue(C.goesOn(facts { $0.mode = nil }, now: noon))
        XCTAssertTrue(C.goesOn(facts { $0.last = noon }, now: noon))
    }

    func testTheLastReadingIsAtMostAnHourOld() {
        XCTAssertTrue(C.goesOn(facts { $0.last = noon - 60 * min }, now: noon))
        XCTAssertFalse(C.goesOn(facts { $0.last = noon - 60 * min - 1 }, now: noon))
        XCTAssertFalse(C.goesOn(facts { $0.last = nil }, now: noon))
        XCTAssertTrue(C.goesOn(facts { $0.last = noon + min }, now: noon))
        XCTAssertFalse(C.goesOn(facts { $0.last = noon + min + 1 }, now: noon))
    }

    func testOnlyTodayInGudauri() {
        let midnight = noon + 12 * 60 * min // the 13th begins
        var f = facts { $0.start = midnight - 5 * min; $0.last = midnight - min }
        XCTAssertTrue(C.goesOn(f, now: midnight - 1))
        XCTAssertFalse(C.goesOn(f, now: midnight))
        f.start = midnight; f.last = midnight + min
        XCTAssertTrue(C.goesOn(f, now: midnight + 2 * min))
        // and it is Gudauri's date, not the phone's: 23:30 in Israel is already tomorrow there
        XCTAssertTrue(C.today(midnight, now: midnight + 30 * min))
        XCTAssertFalse(C.today(midnight - min, now: midnight + 30 * min))
    }

    func testOnlyInsideWithPreciseLocationAndNotARun() {
        XCTAssertFalse(C.goesOn(facts { $0.inside = false }, now: noon))
        XCTAssertFalse(C.goesOn(facts { $0.allowed = false }, now: noon))
        XCTAssertFalse(C.goesOn(facts { $0.mode = "run" }, now: noon))
    }

    func testThreeTimesADate() {
        var kept: String?
        for n in 0..<3 {
            XCTAssertEqual(C.autos(kept, now: noon), n)
            XCTAssertTrue(C.goesOn(facts { $0.autos = C.autos(kept, now: noon) }, now: noon))
            kept = C.counted(kept, now: noon)
        }
        XCTAssertFalse(C.goesOn(facts { $0.autos = C.autos(kept, now: noon) }, now: noon))
        XCTAssertEqual(C.autos(kept, now: noon + 24 * 60 * min), 0)
        XCTAssertEqual(C.autos("nonsense", now: noon), 0)
    }

    func testFactsOfAJournal() {
        let h = DayJournal.Header(tz: "Asia/Tbilisi", resort: "gudauri", device: "x", start: noon, mode: "day")
        func day(_ lat: Double, _ lon: Double) -> DayJournal.Day { .init(header: h, points: [.init(t: noon + 1, lat: lat, lon: lon, hacc: 5)], events: [], cut: true) }
        XCTAssertTrue(C.Facts(day(42.4770, 44.4760), allowed: true, autos: 0).inside)
        XCTAssertFalse(C.Facts(day(32.08, 34.78), allowed: true, autos: 0).inside)
        let none = C.Facts(.init(header: h, points: [], events: [], cut: true), allowed: true, autos: 0)
        XCTAssertNil(none.last); XCTAssertFalse(none.inside)
    }

    func testTheGap() {
        XCTAssertEqual(C.gapMin(start: noon, last: noon + min, now: noon + 3 * min - 1), 1)
        XCTAssertEqual(C.gapMin(start: noon, last: nil, now: noon + 3 * min), 3)
        XCTAssertEqual(C.gapMin(start: noon, last: noon + min, now: noon), 0)
        XCTAssertEqual(C.gapMin(start: noon, last: noon, now: noon + 3000 * min), 1440)
    }

    func testHowTheLastRunEnded() {
        func cut(_ m: DayRec.RunMark?, crashed: Bool = false, version: String = "1.3.4+108", boot: Int64 = 1000) -> DayRec.CutReport {
            DayRec.RunMark.cut(m, start: noon, last: noon + min, now: noon + 5 * min, crashed: crashed, version: version, boot: boot)
        }
        var m = DayRec.RunMark(start: noon, front: true, version: "1.3.4+108", boot: 1000)
        XCTAssertEqual(cut(m), .init(gapMin: 4, lastState: "foreground", crashed: false, terminated: false, updated: false, rebooted: false))
        m.front = false; m.terminated = true
        XCTAssertEqual(cut(m, crashed: true), .init(gapMin: 4, lastState: "background", crashed: true, terminated: true, updated: false, rebooted: false))
        XCTAssertTrue(cut(m, version: "1.3.5+109").updated)
        XCTAssertFalse(cut(m, boot: 121_000).rebooted)
        XCTAssertTrue(cut(m, boot: 121_001).rebooted)
        // a day from an older version of the app, or a mark of another day: nothing is known, and nothing is claimed
        let unknown = DayRec.CutReport(gapMin: 4, lastState: "unknown", crashed: false, terminated: false, updated: false, rebooted: false)
        XCTAssertEqual(cut(nil), unknown)
        m.start -= 1
        XCTAssertEqual(cut(m, version: "2", boot: 9_999_999), unknown)
        // only the contract's names
        XCTAssertEqual(Set(unknown.props.keys), ["gap_min", "last_state", "crashed", "terminated", "updated", "rebooted"])
    }
}
