import XCTest
@testable import GudiDomain

/// `DayJournal.Tail` reads only what was added to a journal, and its answer is `DayJournal.read` of the whole file, always.
final class JournalTailTests: XCTestCase {
    private var url: URL!
    override func setUp() { url = FileManager.default.temporaryDirectory.appendingPathComponent("tail-\(UUID().uuidString).jsonl") }
    override func tearDown() { try? FileManager.default.removeItem(at: url) }

    /// Writes `all` in pieces of the given sizes and compares after each.
    private func grow(_ all: Data, _ sizes: [Int], _ name: String) throws {
        var tail = DayJournal.Tail(), end = 0, k = 0
        try Data().write(to: url)
        let h = try FileHandle(forWritingTo: url)
        while end < all.count {
            let next = min(all.count, end + sizes[k % sizes.count]); k += 1
            try h.write(contentsOf: all[(all.startIndex + end)..<(all.startIndex + next)]); end = next
            XCTAssertEqual(tail.read(url), DayJournal.read(all.prefix(end)), "\(name) at \(end)")
        }
        XCTAssertEqual(tail.read(url), DayJournal.read(all), "\(name), read again with nothing new")
        try h.close()
    }

    /// Every shared journal, grown in uneven pieces that cut lines anywhere.
    func testEverySharedJournal() throws {
        let logs = Repo.root.appendingPathComponent("tools/fixtures/dayrec-logs")
        let files = try FileManager.default.contentsOfDirectory(at: logs, includingPropertiesForKeys: nil).filter { $0.pathExtension == "jsonl" }
        XCTAssertGreaterThan(files.count, 10)
        for f in files {
            let all = try Data(contentsOf: f)
            try grow(all, [all.count / 5 + 1, 137, all.count / 7 + 13], f.lastPathComponent)
        }
    }

    /// Byte after byte over the lines that are not simple: late and doubled readings, broken lines, unknown kinds, blank lines.
    func testEveryByteOfAnUglyJournal() throws {
        let lines = [#"{"v":1,"tz":"Asia/Tbilisi","resort":"gudauri","device":"x","start":5,"new":true}"#, #"{"ev":"start","t":5}"#,
                     #"{"t":60,"la":42.5,"lo":44.5,"ha":4}"#, #"{"t":60,"la":42.6,"lo":44.6,"ha":4}"#, #"{"t":20,"la":42.7,"lo":44.5,"ha":4}"#,
                     #"{"t":40,"la":42.8,"lo":44.5,"ha":4}"#, #"{"t":20,"la":42.9,"lo":44.5,"ha":4}"#, "not json", "", #"{"t":7,"a":2000}"#,
                     #"{"ev":"something-new","t":7}"#, #"{"t":176812"#, #"{"ev":"resume","t":70,"reason":"crash_recovery"}"#,
                     #"{"t":80,"la":42.5,"lo":44.5,"ha":4}"#, #"{"ev":"stop","t":90,"reason":"user"}"#]
        try grow(Data((lines.joined(separator: "\n") + "\n").utf8), [1], "ugly")
    }

    func testAnotherFileInItsPlaceStartsOver() throws {
        func file(_ start: Int64, _ n: Int64) -> Data {
            var d = DayJournal.encode(.header(.init(tz: "Asia/Tbilisi", resort: "gudauri", device: "x", start: start)))
            for i in 0..<n { d.append(DayJournal.encode(.point(.init(t: start + i * 1000, lat: 42.5, lon: 44.5, hacc: 4)))) }
            return d
        }
        var tail = DayJournal.Tail()
        XCTAssertNil(tail.read(url), "no file")
        for d in [file(1000, 30), file(500_000, 90), file(9000, 3), Data(#"{"v":2,"start":5}"#.utf8 + [0x0A]), file(1000, 30)] {
            try d.write(to: url)
            XCTAssertEqual(tail.read(url), DayJournal.read(d))
        }
        try FileManager.default.removeItem(at: url)
        XCTAssertNil(tail.read(url))
    }

    /// What it saves: a day of eight hours, 30 readings added at a time.
    func testTheCostOfTheNewPart() throws {
        var d = DayJournal.encode(.header(.init(tz: "Asia/Tbilisi", resort: "gudauri", device: "x", start: 0)))
        func p(_ i: Int64) -> Data { DayJournal.encode(.point(.init(t: i * 1000, lat: 42.5123456789, lon: 44.5123456789, alt: 2400.123, spd: 8.1, sacc: 0.4, hacc: 4, vacc: 3, crs: 181))) }
        for i in Int64(0)..<28_800 { d.append(p(i)) }
        try d.write(to: url)
        var tail = DayJournal.Tail()
        var c = Date(); _ = tail.read(url); let whole = Date().timeIntervalSince(c)
        let h = try FileHandle(forWritingTo: url); try h.seekToEnd()
        for i in Int64(28_800)..<28_830 { try h.write(contentsOf: p(i)) }
        try h.close()
        c = Date(); let day = tail.read(url); let new = Date().timeIntervalSince(c)
        XCTAssertEqual(day?.points.count, 28_830)
        print("CHECK tail: the whole day \(whole) s, 30 new readings \(new) s")
        XCTAssertLessThan(new, whole / 4)
    }
}
