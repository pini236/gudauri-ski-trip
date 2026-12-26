import XCTest
import GudiData
@testable import GudiDomain

/// The mountain picture on the day screen (boards DD98 to DD105): what is drawn, what is counted, and where the pin's label goes.
final class DayPictureTests: XCTestCase {
    private typealias Model = DayRec.DayModel

    private func descent(_ t0: Int64, _ runs: [String], gap: Bool = false) -> Model.Descent {
        Model.Descent(t0: t0, runs: runs, maxKmh: nil, offRuns: false, dropM: 300, distM: 1000, t1: t0 + 100, movingS: 90, avgKmh: nil, maxAt: nil, gap: gap)
    }
    /// A recording with one line in each descent, holes too: the rule may not count on them having none.
    private func part(id: String = "a", _ ds: [Model.Descent], maxAt: Int64? = nil) -> DayPicture.Part {
        let s = Model.Summary(start: 0, end: 10_000, descents: ds.count, lifts: 0, dropM: 0, distM: 0, maxKmh: maxAt == nil ? nil : 61.6, maxAt: maxAt,
                              maxLat: maxAt == nil ? nil : 42.47, maxLon: maxAt == nil ? nil : 44.48)
        let lines = ds.map { DayPaint.Line(xy: [0, 0, 1, 1], band: [0, 0], t: [$0.t0, $0.t1]) }
        return .init(id: id, day: Model.Day(summary: s, chapters: [Model.Chapter(afternoon: false, items: ds.map { .descent($0) })]), paint: DayPaint.Day(lines: lines, lifts: []))
    }
    private func starts(_ p: DayPicture?) -> [Int64]? { p?.lines.compactMap(\.t.first) }

    func testTheKobiSideHasNoLineAndIsCounted() {
        let ds = [descent(1000, ["Sadzele 1"]), descent(2000, ["Kobi"]), descent(3000, ["Kudebi 1 \u{00B7} Kobi", "Soliko"]), descent(4000, ["x"])]
        let p = DayPicture([part(ds, maxAt: 1050)], topId: "a", name: { _ in nil })
        XCTAssertEqual(p?.kobi, 2)
        XCTAssertEqual(starts(p), [1000, 4000])
        XCTAssertEqual(p?.bare, false)
        XCTAssertEqual(p?.top?.kmh, 61.6)
        XCTAssertEqual(p?.top.map { Double($0.x) } ?? 0, Geo.x(44.48), accuracy: 0.01)
        // by the name of the run, when its key does not say it
        XCTAssertEqual(DayPicture([part(ds)], topId: "a", name: { $0 == "x" ? "Kobi 3" : nil })?.kobi, 3)
    }

    func testATopSpeedBehindTheRidgeHasNoPin() {
        let ds = [descent(1000, ["Sadzele 1"]), descent(2000, ["Kobi"])]
        XCTAssertNil(DayPicture([part(ds, maxAt: 2050)], topId: "a", name: { _ in nil })?.top)
    }

    func testADescentWithNoSignalHasNoLine() {
        let some = DayPicture([part([descent(1000, ["a"]), descent(2000, [], gap: true)], maxAt: 1050)], topId: "a", name: { _ in nil })
        XCTAssertEqual(starts(some), [1000]); XCTAssertEqual(some?.bare, false); XCTAssertEqual(some?.kobi, 0); XCTAssertNotNil(some?.top)
        let all = DayPicture([part([descent(1000, [], gap: true), descent(2000, [], gap: true)], maxAt: 1050)], topId: "a", name: { _ in nil })
        XCTAssertEqual(starts(all), []); XCTAssertEqual(all?.bare, true); XCTAssertNil(all?.top)
    }

    func testSeveralRecordings() {
        // they overlap (the phone's clock was changed): what is hidden in one hides nothing of the other
        let a = part(id: "a", [descent(1000, ["Kobi"])], maxAt: 1050), b = part(id: "b", [descent(1000, ["Soliko"]), descent(2000, [], gap: true)], maxAt: 1060)
        let p = DayPicture([a, b], topId: "b", name: { _ in nil })
        XCTAssertEqual(starts(p), [1000]); XCTAssertEqual(p?.kobi, 1); XCTAssertEqual(p?.bare, false); XCTAssertNotNil(p?.top)
        XCTAssertNil(DayPicture([a, b], topId: "a", name: { _ in nil })?.top, "one pin: the day's own top speed, and it was behind the ridge")
        XCTAssertNotEqual(p?.stamp, DayPicture([a], topId: "a", name: { _ in nil })?.stamp)
    }

    func testNoDescentsNoPicture() {
        XCTAssertNil(DayPicture([part([])], topId: "a", name: { _ in nil }))
        XCTAssertNil(DayPicture([], topId: nil, name: { _ in nil }))
    }

    /// The example day: one of its descents is on the Kobi side, and what is left are all the other lines.
    func testTheExampleDay() throws {
        func d(_ p: String) throws -> Data { try Data(contentsOf: Repo.root.appendingPathComponent(p)) }
        let runs = try RunsAndLifts.decode(d("site/data/runs-and-lifts.json")), params = try DayRec.Params(d("tools/fixtures/dayrec-params.json"))
        let net = try DayRec.Net(runsAndLifts: d("site/data/runs-and-lifts.json"), terrain: Terrain.parse(d("site/data/terrain.json")), params: params)
        let log = try XCTUnwrap(DayJournal.read(d("tools/fixtures/dayrec-logs/full_day.jsonl")))
        let r = DayRec.Analyzer(net: net, params: params).final(log, holes: true), paint = DayPaint.of(log, segments: r.segments)
        let p = try XCTUnwrap(DayPicture([.init(id: "a", day: Model.build(r, zone: TimeZone(identifier: "Asia/Tbilisi")!), paint: paint)], topId: "a",
                                         name: { k in runs.pistes.first { $0.key == k }?.name }))
        XCTAssertEqual(p.kobi, 1)
        XCTAssertLessThan(p.lines.count, paint.lines.count); XCTAssertFalse(p.lines.isEmpty)
        XCTAssertNotNil(p.top)
    }

    func testThePinStaysInTheWindow() {
        func pin(_ x: Double, _ y: Double) -> DayPicture.Pin { DayPicture.pin(x: x, y: y, labelW: 160, labelH: 24, width: 370) }
        XCTAssertEqual(pin(185, 200), .init(labelX: 105, labelY: 162.5, stemY: 186.5, below: false))
        XCTAssertEqual(pin(10, 200).labelX, 4)
        XCTAssertEqual(pin(365, 200).labelX, 206)
        // no room above: under the point, the stem from the dot down to the label
        XCTAssertEqual(pin(185, 30), .init(labelX: 105, labelY: 43.5, stemY: 35.5, below: true))
        XCTAssertFalse(pin(185, 41.5).below); XCTAssertTrue(pin(185, 41).below)
        // a label wider than the window starts at its edge
        XCTAssertEqual(DayPicture.pin(x: 50, y: 200, labelW: 400, labelH: 24, width: 370).labelX, 4)
    }
}
