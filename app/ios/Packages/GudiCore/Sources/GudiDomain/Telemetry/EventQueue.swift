import Foundation

/// The usage events that wait for signal (docs/ARCHITECTURE.md, follow-up 29): kept in one file until the server took them, so what
/// happens on the mountain is not lost. Each has its own id and its own time, so one that is sent twice is counted once.
/// With no `file` the queue is only in memory. The rules are here; `Telemetry.swift` sends. Not thread-safe: one owner.
public struct EventQueue {
    public static let maxCount = 500
    public static let maxBytes = 256 * 1024
    public static let maxAgeMs: Int64 = 7 * 24 * 3600 * 1000
    /// Events in one request.
    public static let batch = 100

    public struct Item: Equatable, Sendable {
        public let id: String
        /// When it happened, epoch ms.
        public let at: Int64
        /// The event as it is sent, one JSON object with no newline in it.
        public let json: Data
        public init(id: String, at: Int64, json: Data) { self.id = id; self.at = at; self.json = json }
        var line: Data { Data("\(at) \(id) ".utf8) + json + [0x0A] }
    }

    public private(set) var items: [Item] = []
    private let file: URL?

    /// Reads what an earlier run of the app left. A broken line is skipped.
    public init(file: URL?, now: Int64) {
        self.file = file
        guard let file, let d = try? Data(contentsOf: file) else { return }
        for l in d.split(separator: 0x0A) {
            let p = l.split(separator: 0x20, maxSplits: 2)
            guard p.count == 3, let at = Int64(String(decoding: p[0], as: UTF8.self)),
                  (try? JSONSerialization.jsonObject(with: Data(p[2]))) is [String: Any] else { continue }
            items.append(Item(id: String(decoding: p[1], as: UTF8.self), at: at, json: Data(p[2])))
        }
        trim(now)
    }

    public mutating func add(_ i: Item, now: Int64) {
        items.append(i)
        trim(now)
        save()
    }

    /// The oldest, for one request.
    public func next() -> [Item] { Array(items.prefix(Self.batch)) }

    /// The request's body: each event is JSON already.
    public static func body(key: String, _ items: [Item]) -> Data {
        Data(#"{"api_key":"\#(key)","batch":["#.utf8) + Data(items.map(\.json).joined(separator: Data(",".utf8))) + Data("]}".utf8)
    }

    /// The server took these.
    public mutating func sent(_ ids: Set<String>) {
        items.removeAll { ids.contains($0.id) }
        save()
    }

    /// The person turned the measurement off: nothing is left, on the disk either.
    public mutating func clear() {
        items = []
        if let file { try? FileManager.default.removeItem(at: file) }
    }

    /// Too old, too many or too big: the oldest go first.
    private mutating func trim(_ now: Int64) {
        items.removeAll { now - $0.at > Self.maxAgeMs }
        if items.count > Self.maxCount { items.removeFirst(items.count - Self.maxCount) }
        var bytes = items.reduce(0) { $0 + $1.line.count }, drop = 0
        while bytes > Self.maxBytes, drop < items.count { bytes -= items[drop].line.count; drop += 1 }
        items.removeFirst(drop)
    }

    private func save() {
        guard let file else { return }
        if items.isEmpty { try? FileManager.default.removeItem(at: file); return }
        var how: Data.WritingOptions = .atomic
        #if os(iOS)
        how.insert(.completeFileProtectionUntilFirstUserAuthentication)
        #endif
        try? items.reduce(into: Data()) { $0.append($1.line) }.write(to: file, options: how)
    }

    /// How long to wait after so many failed tries in a row, in seconds: half a minute, then twice as long each time, up to half an hour.
    public static func wait(failures: Int) -> TimeInterval { failures < 1 ? 0 : min(1800, 30 * pow(2, Double(min(failures, 10) - 1))) }
}
