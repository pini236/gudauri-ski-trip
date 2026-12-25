import XCTest
import GudiDomain
@testable import Gudi

#if DEBUG
/// "Delete everything" in the app, on made-up recordings in a folder of their own: the app's own call, as the second tap makes it. The rules,
/// the files and the server's queue are tested on Linux (`DayUploadTests`, `DaysByDateTests`).
final class DeleteAllAppTests: XCTestCase {
    @MainActor func testEverythingGoesAndTheListIsEmpty() async throws {
        let dir = await DatesQA.folder("gone"), model = AppModel()
        defer { try? FileManager.default.removeItem(at: dir) }
        let before = await DatesShown.load(dir, running: nil)
        XCTAssertEqual(before.cards.count, 1); XCTAssertEqual(before.others.count, 1); XCTAssertGreaterThan(before.records, 0)
        try Data("video".utf8).write(to: ShareVideo.file)

        UserDefaults.standard.set("1", forKey: "qa.rec")
        defer { UserDefaults.standard.removeObject(forKey: "qa.rec") }
        XCTAssertFalse(DayStore.deleteEverything(dir, model: model), "not while a day is recorded")
        XCTAssertEqual(try DayStore(dir: dir).days().count, 2)
        XCTAssertTrue(FileManager.default.fileExists(atPath: ShareVideo.file.path))

        UserDefaults.standard.removeObject(forKey: "qa.rec")
        XCTAssertTrue(DayStore.deleteEverything(dir, model: model))
        XCTAssertTrue(try DayStore(dir: dir).days().isEmpty)
        XCTAssertFalse(FileManager.default.fileExists(atPath: ShareVideo.file.path))
        let after = await DatesShown.load(dir, running: nil)
        XCTAssertTrue(after.cards.isEmpty); XCTAssertTrue(after.others.isEmpty)
        XCTAssertEqual(after.trip.days, 0); XCTAssertEqual(after.records, 0)
    }
}
#endif
