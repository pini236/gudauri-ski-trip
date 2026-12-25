import XCTest
@testable import GudiDomain

/// When the recording card comes (DD77), that its acceptance is kept once and only by its accept buttons, and that every start
/// of a recording passes it. Sending: DayUploadTests and DayCheckpointTests. Android's DisclosureTest.
final class DisclosureTests: XCTestCase {
    private let ok = Disclosure.Accepted(version: Disclosure.version, at: 1)
    private let old = Disclosure.Accepted(version: Disclosure.version - 1, at: 1)

    private func folder() -> URL {
        let d = FileManager.default.temporaryDirectory.appendingPathComponent("disclosure-\(UUID().uuidString)")
        addTeardownBlock { try? FileManager.default.removeItem(at: d) }
        return d
    }

    func testBeforeARecording() {
        XCTAssertEqual(Disclosure.beforeRecording(nil, locationAllowed: false), .start)
        XCTAssertEqual(Disclosure.beforeRecording(nil, locationAllowed: true), .again, "the location permission is not an acceptance")
        XCTAssertNil(Disclosure.beforeRecording(ok, locationAllowed: true))
        XCTAssertNil(Disclosure.beforeRecording(ok, locationAllowed: false))
        XCTAssertEqual(Disclosure.beforeRecording(old, locationAllowed: true), .again, "a new version asks again")
    }

    func testTheAcceptanceIsKeptOnceAndOutOfTheBackup() throws {
        let dir = folder(), store = DisclosureStore(dir: dir)
        XCTAssertNil(store.accepted())
        store.answered()
        store.launched(locationAllowed: true)
        XCTAssertNil(store.accepted(), "neither an answer nor the location permission accepts")
        XCTAssertTrue(store.accept(at: 700))
        store.accept(at: 900)
        XCTAssertEqual(DisclosureStore(dir: dir).accepted(), .init(version: Disclosure.version, at: 700), "the first time stands, also after a launch")
        #if canImport(Darwin)
        XCTAssertEqual(try dir.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup, true)
        #endif
        try Data("broken".utf8).write(to: dir.appendingPathComponent("disclosure.json"))
        XCTAssertNil(store.accepted(), "what cannot be read is not accepted")
    }

    /// The folder cannot be made (a file is in its place): not accepted, so nothing is sent.
    func testAnAcceptanceThatCannotBeKeptIsNone() throws {
        let dir = folder()
        try Data().write(to: dir)
        let store = DisclosureStore(dir: dir)
        XCTAssertFalse(store.accept(at: 700))
        XCTAssertNil(store.accepted())
    }

    func testWhenTheAppOpens() {
        let updated = DisclosureStore(dir: folder())
        updated.launched(locationAllowed: true)
        updated.launched(locationAllowed: true)
        XCTAssertTrue(updated.dueAtOpen(), "an update, location allowed before; still owed at the next launch")
        updated.answered()
        updated.launched(locationAllowed: true)
        XCTAssertFalse(updated.dueAtOpen(), "once")

        let new = DisclosureStore(dir: folder())
        new.launched(locationAllowed: false)
        new.launched(locationAllowed: true)
        XCTAssertFalse(new.dueAtOpen(), "a new install meets it at the first recording")

        let accepted = DisclosureStore(dir: folder())
        accepted.launched(locationAllowed: true)
        accepted.accept(at: 5)
        XCTAssertFalse(accepted.dueAtOpen())
    }

    /// A guard over the sources: the acceptance is written in one place, the card's answer; and nothing but `RecordStart`
    /// starts the recorder or asks for its permission (the simulator's own switch in AppModel apart), so no start misses the card.
    func testOnlyTheCardAcceptsAndEveryStartPassesIt() throws {
        let root = Repo.root.appendingPathComponent("app/ios/Gudi")
        var accepts: [String] = [], starts: [String] = []
        for case let u as URL in try XCTUnwrap(FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil)) where u.pathExtension == "swift" {
            for l in try String(contentsOf: u, encoding: .utf8).components(separatedBy: "\n") {
                if l.contains(".accept(at:") { accepts.append(u.lastPathComponent) }
                if ["dayRecorder?.start(", "dayRecorder?.ask(", "dayRecorder?.resume(", "rec.start(", "rec.ask(", "rec.resume("].contains(where: l.contains) {
                    starts.append(u.lastPathComponent)
                }
            }
        }
        XCTAssertEqual(accepts, ["RecordStart.swift"])
        XCTAssertEqual(starts.sorted(), ["AppModel.swift", "RecordStart.swift", "RecordStart.swift", "RecordStart.swift"])
    }
}
