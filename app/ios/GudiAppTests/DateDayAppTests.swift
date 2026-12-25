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

    /// The date's story and film open from its saved moments, and nothing in the folder changes for it. A recording deleted, one is
    /// left: there is no story of the date any more.
    @MainActor func testTheStoryAndTheFilmOfADate() async throws {
        let made = await DateDayQA.make("two")
        let (dir, start) = try XCTUnwrap(made)
        defer { try? FileManager.default.removeItem(at: dir) }
        let model = AppModel(), state = DayOfDateState()
        await state.load(start, folder: dir, model: model)
        guard case .merged(let d) = state.shown else { return XCTFail("not merged") }
        await state.tell(d)
        XCTAssertFalse(state.told, "no moments are saved yet")
        for p in d.parts { let ok = await DayEngine.shared.count(p.entry, dir: dir, trip: nil); XCTAssertTrue(ok) }
        func disk() throws -> [String: Data] {
            try Dictionary(uniqueKeysWithValues: FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil).map { ($0.lastPathComponent, try Data(contentsOf: $0)) })
        }
        let before = try disk()
        await state.tell(d)
        XCTAssertTrue(state.told)
        let read = await DayOfDateState.read(d.date, dir: dir, model: model), again = try XCTUnwrap(read)
        let media = await DayEngine.shared.media(again, dir: dir), told = try XCTUnwrap(media?.story).shown
        let words = ShareWords.make(story: told, summary: again.summary, day: again)
        XCTAssertTrue(words.place.hasSuffix(DateWords.long(d.date)))
        XCTAssertEqual(words.numbers.first?.value, String(try XCTUnwrap(d.numbers).descents))
        XCTAssertEqual(try disk(), before, "the story, the film and the share write nothing and count nothing")
        let track = DayTrack.read(again.read.map(\.entry.url), max: 1500), film = try XCTUnwrap(again.film)
        XCTAssertEqual(track.t, track.t.sorted())
        XCTAssertNotNil(ReplayAt.spot(track, film.at(film.length / 2)))
        XCTAssertTrue(state.delete(start, model: model))
        let gone = await DayOfDateState.read(d.date, dir: dir, model: model)
        XCTAssertNil(gone)
    }
}
#endif
