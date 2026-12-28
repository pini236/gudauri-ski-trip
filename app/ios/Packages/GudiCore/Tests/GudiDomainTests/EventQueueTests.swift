import XCTest
@testable import GudiDomain

/// Usage events that wait for signal (docs/ARCHITECTURE.md, follow-up 29).
final class EventQueueTests: XCTestCase {
    private var file: URL!
    private let now: Int64 = 1_799_740_800_000

    override func setUpWithError() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        file = dir.appendingPathComponent("events")
    }
    override func tearDown() { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }

    private func item(_ i: Int, at: Int64? = nil, size: Int = 0) -> EventQueue.Item {
        .init(id: "id-\(i)", at: at ?? now, json: Data(#"{"event":"e\#(i)","x":"\#(String(repeating: "a b", count: size / 3))"}"#.utf8))
    }

    func testTheNextRunFindsWhatWasNotSent() {
        var q = EventQueue(file: file, now: now)
        for i in 0..<3 { q.add(item(i), now: now) }
        let again = EventQueue(file: file, now: now + 1000)
        XCTAssertEqual(again.items, [item(0), item(1), item(2)])
    }

    func testOnlyWhatTheServerTookIsRemoved() {
        var q = EventQueue(file: file, now: now)
        for i in 0..<150 { q.add(item(i), now: now) }
        let batch = q.next()
        XCTAssertEqual(batch.count, 100); XCTAssertEqual(batch.first, item(0))
        q.add(item(150), now: now) // while the request is on its way
        q.sent(Set(batch.map(\.id)))
        XCTAssertEqual(q.items.map(\.id), (100...150).map { "id-\($0)" })
        XCTAssertEqual(EventQueue(file: file, now: now).items, q.items)
        q.sent(Set(q.items.map(\.id)))
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
    }

    func testTheOldestGoFirst() {
        var q = EventQueue(file: file, now: now)
        for i in 0..<510 { q.add(item(i), now: now) }
        XCTAssertEqual(q.items.count, 500); XCTAssertEqual(q.items.first?.id, "id-10")
        q.clear()
        for i in 0..<30 { q.add(item(i, size: 12_000), now: now) }
        XCTAssertLessThanOrEqual(try Data(contentsOf: file).count, EventQueue.maxBytes)
        XCTAssertEqual(q.items.count, 21); XCTAssertEqual(q.items.last?.id, "id-29")
    }

    func testAWeek() {
        var q = EventQueue(file: file, now: now)
        q.add(item(0, at: now), now: now); q.add(item(1, at: now + 1), now: now + 1)
        XCTAssertEqual(EventQueue(file: file, now: now + EventQueue.maxAgeMs).items.count, 2)
        XCTAssertEqual(EventQueue(file: file, now: now + EventQueue.maxAgeMs + 1).items.map(\.id), ["id-1"])
    }

    func testABrokenFile() throws {
        var q = EventQueue(file: file, now: now)
        for i in 0..<3 { q.add(item(i), now: now) }
        var d = try Data(contentsOf: file)
        d = Data("rubbish\n1 x {broken\n".utf8) + d.dropLast(5) // and the last line cut in the middle
        try d.write(to: file)
        XCTAssertEqual(EventQueue(file: file, now: now).items, [item(0), item(1)])
    }

    func testOffLeavesNothing() {
        var q = EventQueue(file: file, now: now)
        q.add(item(0), now: now); q.clear()
        XCTAssertTrue(q.items.isEmpty); XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
        q.sent(["id-0"]) // the answer to a request that was on its way
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
    }

    func testInMemoryOnly() {
        var q = EventQueue(file: nil, now: now)
        q.add(item(0), now: now)
        XCTAssertEqual(q.next(), [item(0)])
        q.sent(["id-0"]); XCTAssertTrue(q.items.isEmpty)
    }

    func testTheBody() throws {
        let o = try XCTUnwrap(JSONSerialization.jsonObject(with: EventQueue.body(key: "k", [item(1), item(2)])) as? [String: Any])
        XCTAssertEqual(o["api_key"] as? String, "k")
        XCTAssertEqual((o["batch"] as? [[String: Any]])?.map { $0["event"] as? String }, ["e1", "e2"])
    }

    func testTheWait() {
        XCTAssertEqual((0...8).map { EventQueue.wait(failures: $0) }, [0, 30, 60, 120, 240, 480, 960, 1800, 1800])
    }
}
