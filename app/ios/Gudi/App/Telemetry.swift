import Foundation
import UIKit
import StoreKit
import Network
import GudiDomain

/// Usage measurement (decision 32, docs/GROWTH.md, the architect's review of 21.10.2026), the iPhone side of what
/// Android sends with PostHog's library: here without a library, a plain POST to PostHog's EU batch endpoint.
///
/// - The events and properties are only the contract in docs/GROWTH.md ("מדידת שימוש"). No autocapture, no
///   identify(), no person profiles (`$process_person_profile: false` on every event), no address of a screen.
/// - The id is random, kept in UserDefaults (on a phone set to Europe: only in memory, m-5); it changes when the app is reinstalled. Dropping the IP address is the
///   project's setting ("Discard client IP data").
/// - `build` goes inside every event: `debug` (a Debug build), `test` (TestFlight: the receipt is the sandbox one),
///   `store` (the App Store).
/// - Nothing is sent from the simulator, from the screenshot runs or from tests.
/// - The switch (settings) is kept on the phone; off means nothing is queued or sent, not even the change itself.
/// - Small and polite: sent every 30 s, when the app comes to the front or goes to the background and when the network
///   is back, with a 10 s timeout. An event waits in a file until the server took it (`EventQueue`: 500 events, 256 KB,
///   a week; out of the backup), and after a failure each wait is longer than the one before. Off deletes the file.
///   On a phone set to Europe the queue is only in memory: an event carries the id, which is not stored there.
/// - Crash reports (Sentry, project gudi-ios) are `CrashReporting.swift`, behind the same switch.
@MainActor
final class Telemetry {
    static let shared = Telemetry()

    /// The site's project key, public by design: it can only send events (site/js/telemetry.js).
    private static let key = "phc_njMEqbLpeiRxvqRxpop9m8pP4xwb6PHnqjuvaTxu9Ch3"
    private static let endpoint = URL(string: "https://eu.i.posthog.com/batch/")!

    private lazy var queue = EventQueue(file: Self.europe ? Self.noFile() : Self.file(), now: Self.now)
    private var sending = false
    private var failures = 0
    /// Not before this, after a failure.
    private var again = Date.distantPast
    private var monitor: NWPathMonitor?
    private var common: [String: Any] = [:]
    private var timer: Timer?
    private let session: URLSession = {
        let c = URLSessionConfiguration.ephemeral
        c.timeoutIntervalForRequest = 10
        c.urlCache = nil
        c.httpCookieStorage = nil
        return URLSession(configuration: c)
    }()

    static var enabled: Bool {
        get { UserDefaults.standard.object(forKey: "telemetry.on") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "telemetry.on") }
    }

    /// The simulator, a screenshot run (it passes -qaRoute) or a test: measure nothing.
    private static let silent: Bool = {
        #if targetEnvironment(simulator)
        return true
        #else
        let args = ProcessInfo.processInfo.arguments
        return args.contains("-qaRoute") || ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
        #endif
    }()

    private static let build: String = {
        #if DEBUG
        return "debug"
        #else
        return Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt" ? "test" : "store"
        #endif
    }()

    /// A phone whose clock is set to Europe keeps no stored id: a new one for each run of the app, only in memory,
    /// as the site's PostHog with `persistence: 'memory'` (m-5, decision 37; the privacy line, decision 73).
    private static let europe = Measure.europe(TimeZone.current.identifier)
    private static let memoryId = UUID().uuidString.lowercased()

    private static var id: String {
        if europe { UserDefaults.standard.removeObject(forKey: "telemetry.id"); return memoryId }
        if let v = UserDefaults.standard.string(forKey: "telemetry.id") { return v }
        let v = UUID().uuidString.lowercased()
        UserDefaults.standard.set(v, forKey: "telemetry.id")
        return v
    }

    /// app_open's first_open: the first launch of a fresh install (Android's InstallAnalytics). Read once at launch,
    /// before any event keeps an id, and marked even with the switch off, so turning it on later is not "new".
    let firstOpen: Bool = {
        let d = UserDefaults.standard
        let first = Measure.firstOpen(launchRecorded: d.bool(forKey: "telemetry.launched"),
                                      hadId: d.string(forKey: "telemetry.id") != nil, hadSwitch: d.object(forKey: "telemetry.on") != nil)
        d.set(true, forKey: "telemetry.launched")
        return first
    }()
    private var firstOpenSent = false
    /// What brought the app to the front this time: a link (`link`, `share_link`) or a reminder (`notification`).
    private var openedBy: (source: String, at: Date)?

    /// A link or a notification opened the app; the app_open of the next few seconds carries it (a tap while the
    /// app is already open brings no app_open, and is forgotten).
    func opened(by source: String) { openedBy = (source, .now) }

    /// app_open (docs/GROWTH.md): cold once per process, warm on each return from the background. Sent a moment after
    /// the app becomes active, so a link or a notification that opened it is known.
    func appOpen(cold: Bool) {
        let first = cold && firstOpen && !firstOpenSent
        if cold { firstOpenSent = true }
        let recent = openedBy.flatMap { Date.now.timeIntervalSince($0.at) < 5 ? $0.source : nil }
        // no `store` on iPhone: it has no install referrer, and the contract leaves the install's source to the App
        // Store's own numbers (docs/GROWTH.md, "מקור ההגעה"); `build` already tells the App Store from TestFlight
        let source = recent ?? "direct"
        openedBy = nil
        event("app_open", ["source": source, "cold": cold, "first_open": first])
    }

    /// `is_internal` (docs/GROWTH.md): true only when the user marked this phone by hand (a long press on the version
    /// number in About, no visible text); kept on the phone, never sent when off, never tied to an account.
    static var isInternal: Bool {
        get { UserDefaults.standard.bool(forKey: "telemetry.internal") }
        set { UserDefaults.standard.set(newValue, forKey: "telemetry.internal") }
    }

    /// `install_channel`: from the receipt's name at first, then from StoreKit's `AppTransaction.environment`, which is
    /// preferred (the architect, 22.11.2026). Always one of the closed list in `Measure.installChannel`.
    private var channel: String = Measure.installChannel(simulator: Telemetry.isSimulator, environment: nil,
                                                         receiptName: Bundle.main.appStoreReceiptURL?.lastPathComponent)
    private static let isSimulator: Bool = {
        #if targetEnvironment(simulator)
        return true
        #else
        return false
        #endif
    }()

    /// Asks StoreKit once at launch; a failure (no network, an unsigned build) keeps the receipt's answer.
    func resolveChannel() {
        guard !Self.silent else { return }
        Task { @MainActor in
            guard let result = try? await AppTransaction.shared else { return }
            let env: String
            switch result {
            case .verified(let t): env = t.environment.rawValue
            case .unverified(let t, _): env = t.environment.rawValue
            }
            channel = Measure.installChannel(simulator: Self.isSimulator, environment: env,
                                             receiptName: Bundle.main.appStoreReceiptURL?.lastPathComponent)
        }
    }

    private var on: Bool { !Self.silent && Self.enabled }

    private static var now: Int64 { Int64(Date().timeIntervalSince1970 * 1000) }

    /// Its own folder, so the whole of it stays out of the backup (writing the file anew would lose the mark).
    private static func file() -> URL? {
        guard var dir = try? FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
            .appendingPathComponent("telemetry", isDirectory: true) else { return nil }
        guard (try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)) != nil else { return nil }
        var v = URLResourceValues()
        v.isExcludedFromBackup = true
        guard (try? dir.setResourceValues(v)) != nil else { return nil }
        return dir.appendingPathComponent("events")
    }

    /// A phone that was moved to Europe leaves nothing from before.
    private static func noFile() -> URL? {
        if let f = file() { try? FileManager.default.removeItem(at: f) }
        return nil
    }

    /// Once, when the app first comes to the front: what waited from the last time is sent, now and whenever the network is back.
    func start() {
        guard !Self.silent, monitor == nil else { return }
        if !Self.enabled { queue.clear() }
        let m = NWPathMonitor()
        m.pathUpdateHandler = Self.pathHandler()
        m.start(queue: DispatchQueue(label: "telemetry.network"))
        monitor = m
        keepTime()
    }

    // built outside the main actor: the system calls it on its own queue
    private nonisolated static func pathHandler() -> @Sendable (NWPath) -> Void {
        { p in if p.status == .satisfied { Task { @MainActor in Telemetry.shared.retry() } } }
    }

    /// The app is in front again, or the network is back: worth a try before the wait is over, though not more than every 10 s.
    func retry() {
        again = min(again, max(lastTry.addingTimeInterval(10), .now))
        flush()
    }
    private var lastTry = Date.distantPast

    private func keepTime() {
        if timer == nil { timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true, block: Self.tick()) }
    }

    /// The properties every event carries; called again when the language or the theme changes.
    func set(lang: String, langSource: String, theme: String) {
        let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        common = ["platform": "ios", "app_version": v, "build": Self.build, "lang": lang, "lang_source": langSource,
                  "theme": theme, "device_class": UIDevice.current.userInterfaceIdiom == .pad ? "tablet" : "phone",
                  // PostHog's own keys, which Android's library sends by itself (docs/ARCHITECTURE.md, follow-up 31)
                  "$device_model": DayRecorder.model, "$os_version": UIDevice.current.systemVersion]
    }

    func event(_ name: String, _ props: [String: Any] = [:]) {
        guard on else { return }
        var p = common.merging(props) { _, new in new }
        p.merge(Measure.installProps(channel: channel, internal: Self.isInternal)) { _, new in new }
        p["distinct_id"] = Self.id
        p["$process_person_profile"] = false
        p["$lib"] = "gudi-ios"
        let id = UUID().uuidString.lowercased(), at = Self.now
        guard let json = try? JSONSerialization.data(withJSONObject: ["event": name, "properties": p, "uuid": id,
                                                                      "timestamp": ISO8601DateFormatter().string(from: Date())]) else { return }
        queue.add(.init(id: id, at: at, json: json), now: at)
        keepTime()
    }

    nonisolated static func tick() -> @Sendable (Timer) -> Void {
        { _ in Task { @MainActor in Telemetry.shared.flush() } }
    }

    func screen(_ name: String, _ extra: [String: Any] = [:]) { event("screen_view", extra.merging(["screen": name]) { a, _ in a }) }

    /// The user's switch. Off drops what is queued and sends nothing more; on sends the change.
    func setEnabled(_ value: Bool) {
        Self.enabled = value
        CrashReporting.apply(enabled: value)
        if value { event("settings_change", ["setting": "analytics", "on": true]) } else { queue.clear() }
    }

    func flush() {
        guard on, !sending, again <= .now else { return }
        let batch = queue.next()
        guard !batch.isEmpty else { return }
        let body = EventQueue.body(key: Self.key, batch)
        var req = URLRequest(url: Self.endpoint)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = body
        sending = true
        lastTry = .now
        let request = req
        Task {
            let code = ((try? await session.data(for: request))?.1 as? HTTPURLResponse)?.statusCode ?? 0
            sending = false
            guard (200..<300).contains(code) else {
                failures += 1
                again = Date.now.addingTimeInterval(EventQueue.wait(failures: failures))
                return
            }
            failures = 0
            again = .distantPast
            queue.sent(Set(batch.map(\.id)))
            flush() // the rest, if there is more
        }
    }
}

extension Route {
    /// The contract's screen name (docs/GROWTH.md, screen_view).
    var screenName: String {
        switch self {
        case .map: "map"
        case .meet: "meet"
        case .games: "games"
        case .game: "game"
        case .group: "group"
        case .groups(let g):
            switch g {
            case .join, .code, .reclaim: "join"
            case .account: "account"
            case .page, .new, .invite: "group"
            }
        case .trip: "trip"
        // the ski-pass screen is not in the contract's list of screen names either
        case .skipass: "home"
        // the ski day's screens are not in the contract's list of screen names: they send no screen_view
        case .record, .days, .others, .day, .daySample, .replay, .replaySample, .story, .storySample, .storyDate, .replayDate, .records: "home"
        }
    }

    /// The screens of the ski day (no screen_view for them).
    var isDayRec: Bool {
        switch self { case .record, .days, .others, .day, .daySample, .replay, .replaySample, .story, .storySample, .storyDate, .replayDate, .records: true; default: false }
    }
}
