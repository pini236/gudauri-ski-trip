import XCTest
import GudiDomain
@testable import Gudi

#if DEBUG
/// The day of a date in the app (step B): read, one recording deleted, then the last but one, on made-up recordings. The rules and the files are
/// tested on Linux (`DayScreenTests`, `DateDayTests`); this is the screen's own state around them.
final class DateDayAppTests: XCTestCase {
    @MainActor func testDeletingFromTheDay() async throws {
        let made = await DateDayQA.make("three")
        let (dir, start) = try XCTUnwrap(made)
        defer { try? FileManager.default.removeItem(at: dir) }
        let model = AppModel(), state = DayOfDateState()
        await state.load(start, folder: dir, model: model)
        guard case .merged(let three) = state.shown else { return XCTFail("not merged") }
        XCTAssertEqual(three.parts.count, 3)
        let all = try XCTUnwrap(three.numbers), middle = three.parts[1].rec
        XCTAssertTrue(state.delete(three.parts[1].entry.start, model: model))
        guard case .merged(let two) = state.shown else { return XCTFail("not merged after a delete") }
        XCTAssertEqual(two.numbers?.descents, all.descents - middle.descents)
        XCTAssertFalse(try FileManager.default.contentsOfDirectory(atPath: dir.path).contains { $0.hasPrefix(middle.id) }, "nothing is left of it")
        XCTAssertTrue(state.delete(start, model: model))
        guard case .one(let last) = state.shown else { return XCTFail("one is left: its own page") }
        XCTAssertEqual(last, three.parts[2].entry.start)
        XCTAssertFalse(state.delete(last, model: model), "the day closes")
        XCTAssertTrue(try DayStore(dir: dir).days().isEmpty)
    }
}
#endif
