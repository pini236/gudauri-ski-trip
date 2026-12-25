import Foundation

/// The line of the recording card ("your ski data ... is saved with us", boards DD70 to DD89) and its one acceptance per
/// install (docs/ARCHITECTURE.md, dayrec follow-ups 26 to 28), Android's `Disclosure`. Only the accept buttons write it,
/// never the location permission; recording works without it, and then nothing of the day leaves the phone. The rule of what
/// is sent is shared: the `disclosure` cases of tools/fixtures/dayrec-summary.json.
public enum Disclosure {
    /// Raised when the line, or what is sent, changes: the card then comes once more, and nothing is sent until it is accepted.
    public static let version = 1

    /// What was accepted: the card's version, and when (epoch ms).
    public struct Accepted: Codable, Equatable, Sendable {
        public let version: Int
        public let at: Int64
        public init(version: Int, at: Int64) { self.version = version; self.at = at }
    }

    public enum Card: Equatable, Sendable {
        /// Location not allowed yet: the start card (DD71 to DD76), before the system's question.
        case start
        /// After an update, for whoever had allowed location: once, when the app opens; it starts nothing (DD80 to DD83).
        case open
        /// Location allowed and the line not accepted: before every recording (DD87 to DD89).
        case again
    }

    public static func current(_ a: Accepted?, version: Int = Disclosure.version) -> Bool { a.map { $0.version >= version } ?? false }

    /// Whether a recording may be sent (its summary and its checkpoints alike): only one that started at or after the acceptance.
    public static func sends(_ a: Accepted?, start: Int64, version: Int = Disclosure.version) -> Bool {
        guard let a, current(a, version: version) else { return false }
        return start >= a.at
    }

    /// The card before a recording starts; nil: none, the tap records at once.
    public static func beforeRecording(_ a: Accepted?, locationAllowed: Bool) -> Card? {
        current(a) ? nil : locationAllowed ? .again : .start
    }
}

/// The acceptance on this phone, in a folder of its own that stays out of the phone's backup. What cannot be read or written
/// is not accepted: nothing is sent, and the card comes again.
public struct DisclosureStore: Sendable {
    private struct Page: Codable {
        var accepted: Disclosure.Accepted?
        /// The card's version whose first launch was seen on this phone.
        var seen = 0
        /// The card at the app's opening is still owed.
        var openDue = false
    }

    private let dir: URL
    /// The buttons write on the main thread, the workers read from theirs.
    private static let lock = NSRecursiveLock()

    public init(dir: URL) { self.dir = dir }

    private var url: URL { dir.appendingPathComponent("disclosure.json") }

    private func read() -> Page {
        (try? Data(contentsOf: url)).flatMap { try? JSONDecoder().decode(Page.self, from: $0) } ?? Page()
    }

    @discardableResult private func change(_ f: (inout Page) -> Void) -> Bool {
        Self.lock.withLock {
            var p = read()
            f(&p)
            do {
                if !FileManager.default.fileExists(atPath: dir.path) {
                    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
                }
                // the folder and not the file: an atomic write replaces the file, and its attributes with it
                #if canImport(Darwin)
                var d = dir, v = URLResourceValues()
                v.isExcludedFromBackup = true
                try d.setResourceValues(v)
                #endif
                try JSONEncoder().encode(p).write(to: url, options: .atomic)
                return true
            } catch { return false }
        }
    }

    public func accepted() -> Disclosure.Accepted? { Self.lock.withLock { read().accepted } }

    /// The accept button. A second one of the same version changes nothing: the first time stands. False: it could not be kept.
    @discardableResult public func accept(at now: Int64) -> Bool {
        change { p in
            if !Disclosure.current(p.accepted) { p.accepted = .init(version: Disclosure.version, at: now) }
        }
    }

    /// Every launch, before anything can ask for location. On the first one with this version of the card, location that is
    /// already allowed was allowed to an earlier version of the app (a new install starts without it): the card is owed once.
    public func launched(locationAllowed: Bool) {
        guard Self.lock.withLock({ read().seen }) < Disclosure.version else { return }
        change { p in
            p.seen = Disclosure.version
            p.openDue = locationAllowed && !Disclosure.current(p.accepted)
        }
    }

    public func dueAtOpen() -> Bool {
        let p = Self.lock.withLock { read() }
        return p.openDue && !Disclosure.current(p.accepted)
    }

    /// A card was answered, in any way: the one at the app's opening does not come for this version any more.
    public func answered() {
        guard Self.lock.withLock({ read().openDue }) else { return }
        change { $0.openDue = false }
    }
}
