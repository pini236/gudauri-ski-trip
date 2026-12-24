import Foundation

/// What is remembered about the checkpoints: one small file per recording, in a folder of its own (never the recorder's).
/// The final summary takes the recording's id from here (`DayUploader`), so a recording is one row on the server; a page
/// whose day is gone is a recording the user deleted, and the uploader asks the server to delete its row.
/// Touched only while holding the `DayUploadTurn`.
public struct DayCheckpointBook: Sendable {
    public struct Page: Codable, Equatable, Sendable {
        /// The recording's id on the server, the final summary's too.
        public var recId = UUID().uuidString.lowercased()
        /// A put was tried at least once, so the server may hold something.
        public var begun = false
        /// The last summary the server took: an unchanged one is not sent again.
        public var taken: String?
        /// The server answered `bad_shape`: no more checkpoints of this recording.
        public var stopped = false
        /// The first `ok` event went out.
        public var told = false
        /// The failure reasons already reported for this recording.
        public var reasons: [String] = []

        public init() {}
    }

    /// The phone's, not one recording's.
    public struct State: Codable, Equatable, Sendable {
        /// When the last try was (epoch ms), also after the app was gone.
        public var lastTry: Int64 = 0
        /// The day (epoch days, UTC) the switch was found off by a checkpoint.
        public var offDay: Int64 = -1
        /// The day (epoch days, UTC) a checkpoint was answered `rate_limited`.
        public var rateDay: Int64 = -1

        public init() {}
    }

    public let dir: URL
    public init(dir: URL) { self.dir = dir }

    private func url(_ start: Int64) -> URL { dir.appendingPathComponent("\(start).json") }
    private var stateURL: URL { dir.appendingPathComponent("state.json") }

    public func page(_ start: Int64) -> Page? { read(url(start)) }
    @discardableResult public func save(_ p: Page, _ start: Int64) -> Bool { write(p, url(start)) }
    public func forget(_ start: Int64) { try? FileManager.default.removeItem(at: url(start)) }

    public func state() -> State { read(stateURL) ?? State() }
    @discardableResult public func save(_ s: State) -> Bool { write(s, stateURL) }

    /// The recordings that have a page.
    public func starts() -> [Int64] {
        ((try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? [])
            .compactMap { $0.hasSuffix(".json") ? Int64($0.dropLast(5)) : nil }.sorted()
    }

    private func read<T: Decodable>(_ u: URL) -> T? {
        (try? Data(contentsOf: u)).flatMap { try? JSONDecoder().decode(T.self, from: $0) }
    }

    private func write<T: Encodable>(_ v: T, _ u: URL) -> Bool {
        do {
            if !FileManager.default.fileExists(atPath: dir.path) {
                try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
                #if canImport(Darwin)
                var d = dir, r = URLResourceValues()
                r.isExcludedFromBackup = true
                try? d.setResourceValues(r)
                #endif
            }
            try JSONEncoder().encode(v).write(to: u, options: .atomic)
            return true
        } catch { return false }
    }
}
