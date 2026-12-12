import Foundation
import CoreLocation
import CoreMotion
import GudiData
import GudiDomain

/// The ski day's recorder on iPhone (decision 76; docs/ARCHITECTURE.md m-8): the GPS and the accelerometer into the
/// day's raw journal on disk, and nothing else. What the day was is the analyser's (after the reference tool and its
/// cases in tools/dayrec are approved, m-8 condition 4); the screens wait for round 29 in the canvas.
///
/// - Starts only from a tap while the app is in front, with "while using" location (no "always"); the system's blue
///   pill shows while it records in the background (condition 2; `showsBackgroundLocationIndicator`).
/// - Precise location only: with the approximate one it asks once for precise location for this day, and does not
///   record without it (m-8 addition a).
/// - No barometer and no motion activity: the raw accelerometer needs no permission, and the recording is complete
///   without them (m-8 addition b). The pressure field stays empty.
/// - **Nothing leaves the phone:** no reading is sent, measured or logged; the folder is out of the iCloud backup.
@MainActor
@Observable
final class DayRecorder: NSObject, CLLocationManagerDelegate {
    enum State: Equatable {
        case idle
        /// The system has not asked yet: the explaining sheet, then `ask()`.
        case asking
        case denied
        /// Only approximate location was allowed, also after asking for precise: no recording (condition 2).
        case approximate
        case recording(since: Date, points: Int)
        /// The last day never got its stop (the app was gone): "the day was cut, go on?"
        case interrupted(since: Date, points: Int)
        /// The day reached 10 MB and stopped writing.
        case full
    }

    private(set) var state: State = .idle
    /// The last reading, for the live screen (in memory only).
    private(set) var last: DayJournal.Point?

    /// The speed for the live screen's big number (display only, in m/s).
    private(set) var liveSpeed: Double?
    /// What the skier is doing now (standing, walking, on a lift, skiing...), from the live analysis of the last 20
    /// minutes, worked out at most every 8 seconds. Read-only for the screens; the journal is not touched by it.
    private(set) var feed = DayRec.Feed.none
    @ObservationIgnored private var recent: [DayJournal.Point] = []
    @ObservationIgnored private var feedAt = Date.distantPast
    @ObservationIgnored private var feedBusy = false
    /// The day's four numbers so far for the live sheets, worked out from the open journal at most every 30 seconds (off the main actor).
    private(set) var numbers = LiveDayNumbers(descents: 0, dropM: 0, distM: 0, topKmh: nil)
    @ObservationIgnored private var numbersAt = Date.distantPast
    @ObservationIgnored private var numbersBusy = false
    @ObservationIgnored private var header: DayJournal.Header?
    @ObservationIgnored private var prevFix: (t: Int64, x: Double, y: Double, hacc: Double?)?
    @ObservationIgnored private let store: DayStore?
    @ObservationIgnored private var writer: DayWriter?
    @ObservationIgnored private var points = 0
    @ObservationIgnored private var since = Date()
    /// The day stops on its own: 20 minutes still outside the resort, 60 inside (m-8, condition 2).
    @ObservationIgnored private var idle = DayRec.IdleWatch()
    /// Minutes left before the day stops on its own, for the live screen; nil while it is going.
    private(set) var idleWarnMin: Int?
    @ObservationIgnored private let lm = CLLocationManager()
    @ObservationIgnored private let motion = CMMotionManager()
    @ObservationIgnored private let motionQueue = OperationQueue()
    /// The acceleration's magnitudes since the last reading: their variance goes into the point (m-8, answer 3).
    @ObservationIgnored private let accel = AccelWindow()
    @ObservationIgnored private var pendingStart = false
    /// `day`, or `run` (timing one descent): the journal's header says which.
    /// `day`, or `run` for timing one descent (section י 1a), which stops by itself.
    @ObservationIgnored private(set) var runMode = "day"
    /// The Live Activity on the lock screen and in the Dynamic Island (1.1).
    @ObservationIgnored private let live = DayLive()

    static var folder: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Days", isDirectory: true)
    }

    override init() {
        store = try? DayStore(dir: Self.folder)
        super.init()
        lm.delegate = self
        // m-8, answer 1: the best the receiver gives, every reading, never paused by the system
        lm.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        lm.distanceFilter = kCLDistanceFilterNone
        lm.activityType = .fitness
        lm.pausesLocationUpdatesAutomatically = false
        motionQueue.maxConcurrentOperationCount = 1
        if let day = store?.interrupted()?.1 {
            state = .interrupted(since: Date(timeIntervalSince1970: Double(day.header.start) / 1000), points: day.points.count)
        }
    }

    /// Whether the app declares background location (the `location` background mode in Info.plist). Without it
    /// `allowsBackgroundLocationUpdates = true` throws at run time, so a build that does not declare it (1.0) refuses to
    /// record. This is the safety net; the gate is the plist check.
    static var canRecordInBackground: Bool { BackgroundMode.declaresLocation(Bundle.main.infoDictionary) }

    var isCut: Bool { if case .interrupted = state { return true }; return false }

    var recording: Bool { if case .recording = state { return true }; return false }

    /// "Starting the day": asks first when it must; the answer comes back to the delegate.
    func start(oneDescent: Bool = false) {
        runMode = oneDescent ? "run" : "day"
        guard writer == nil, store != nil, Self.canRecordInBackground else { return }
        switch lm.authorizationStatus {
        case .notDetermined: state = .asking
        case .denied, .restricted: state = .denied
        default: precise()
        }
    }

    /// The explaining sheet was dismissed without going on: back to idle, nothing is asked or recorded.
    func cancelAsk() { if state == .asking { state = .idle } }

    /// Closes the explaining or blocked sheet without recording.
    func dismissState() { if !recording { state = .idle } }

    /// After the explaining sheet: the system's question.
    func ask() { pendingStart = true; lm.requestWhenInUseAuthorization() }

    /// Precise location for this day, or no recording.
    private func precise() {
        guard lm.accuracyAuthorization == .reducedAccuracy else { begin(); return }
        lm.requestTemporaryFullAccuracyAuthorization(withPurposeKey: "DayRecording", completion: Self.accuracyDone(self))
    }

    // System callbacks arrive off the main actor. A closure built inside this @MainActor class
    // would inherit the isolation and trap at run time (build 55), so they are built outside it.
    nonisolated static func accelHandler(_ w: AccelWindow) -> CMAccelerometerHandler {
        { d, _ in
            guard let a = d?.acceleration else { return }
            w.add(x: a.x, y: a.y, z: a.z)
        }
    }

    nonisolated static func accuracyDone(_ rec: DayRecorder) -> @Sendable (Error?) -> Void {
        { [weak rec] _ in
            Task { @MainActor in
                guard let rec else { return }
                if rec.lm.accuracyAuthorization == .fullAccuracy { rec.begin() } else { rec.state = .approximate }
            }
        }
    }

    private func begin() {
        guard let store else { return }
        let now = Date()
        let header = DayJournal.Header(tz: "Asia/Tbilisi", resort: "gudauri", device: Self.model, start: Self.ms(now), mode: runMode)
        guard let w = try? store.begin(header) else { return }
        self.header = header
        writer = w; points = 0; since = now; idle.reset(); idleWarnMin = nil
        numbers = LiveDayNumbers(descents: 0, dropM: 0, distM: 0, topKmh: nil); numbersAt = .distantPast
        // the measurement: that a day began, nothing else (no position, no speed, no run)
        Telemetry.shared.event("dayrec_start")
        run()
    }

    /// Goes on with the day that was cut.
    func resume() {
        guard let store, let cut = store.interrupted(), let w = try? store.resume(cut.0, at: Self.ms(Date())) else { return }
        let day = cut.1
        writer = w; points = day.points.count; header = day.header
        since = Date(timeIntervalSince1970: Double(day.header.start) / 1000)
        switch lm.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways: run()
        default: try? w.close(Self.ms(Date()), reason: "user"); writer = nil; start()
        }
    }

    /// Closes the cut day as it is, without going on.
    func dismissInterrupted() {
        guard let store, let cut = store.interrupted(), let w = try? store.resume(cut.0, at: Self.ms(Date())) else { return }
        let day = cut.1
        try? w.close(day.points.last?.t ?? day.header.start, reason: "crash_recovery")
        state = .idle
    }

    private func run() {
        lm.allowsBackgroundLocationUpdates = true
        lm.showsBackgroundLocationIndicator = true
        lm.startUpdatingLocation()
        if motion.isAccelerometerAvailable {
            motion.accelerometerUpdateInterval = 1.0 / 25
            motion.startAccelerometerUpdates(to: motionQueue, withHandler: Self.accelHandler(accel))
        }
        state = .recording(since: since, points: points)
        live.begin(since: since)
    }

    /// Why the one-descent measurement stopped by itself (`lift`, `station` or `still`); nil for a stop by hand. Read by the run-done card.
    private(set) var lastAutoReason: String?

    /// The stop: user, idle or outside (the measurement contract's reasons).
    func stop(reason: String = "user") {
        if reason != "auto" { lastAutoReason = nil }
        lm.stopUpdatingLocation()
        lm.allowsBackgroundLocationUpdates = false
        motion.stopAccelerometerUpdates()
        try? writer?.close(Self.ms(Date()), reason: reason)
        if writer != nil {
            // minutes and the reason, by the contract (docs/GROWTH.md): never a position, a run or a speed
            Telemetry.shared.event("dayrec_stop", ["minutes": Int((Date().timeIntervalSince(since) / 60).rounded()), "reason": reason])
        }
        writer = nil; last = nil; liveSpeed = nil; prevFix = nil
        feed = .none; recent = []; header = nil
        live.end()
        state = .idle
    }

    /// Lines to the disk now (going to the background); the 30-second rule covers the rest.
    func flush() { try? writer?.sync(now: Self.ms(Date())) }

    nonisolated func locationManagerDidChangeAuthorization(_ m: CLLocationManager) {
        let s = m.authorizationStatus
        Task { @MainActor in
            guard pendingStart else { return }
            switch s {
            case .authorizedWhenInUse, .authorizedAlways: pendingStart = false; precise()
            case .denied, .restricted: pendingStart = false; state = .denied
            default: break
            }
        }
    }

    nonisolated func locationManager(_ m: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        // to journal points here, so only plain values cross to the main actor
        let ps = locations.filter { $0.horizontalAccuracy >= 0 }.map { l in
            DayJournal.Point(
                t: Self.ms(l.timestamp), lat: l.coordinate.latitude, lon: l.coordinate.longitude,
                alt: l.verticalAccuracy >= 0 ? l.altitude : nil,
                spd: l.speed >= 0 ? l.speed : nil, sacc: l.speedAccuracy >= 0 ? l.speedAccuracy : nil,
                hacc: l.horizontalAccuracy, vacc: l.verticalAccuracy >= 0 ? l.verticalAccuracy : nil,
                crs: l.course >= 0 ? l.course : nil)
        }
        Task { @MainActor in self.write(ps) }
    }

    private func write(_ ps: [DayJournal.Point]) {
        guard let writer, !ps.isEmpty else { return }
        let mv = accel.drain()
        for var p in ps {
            p.mv = mv.map { $0 * 9.80665 * 9.80665 }   // g² to (m/s²)², the reference tool's unit
            if !writer.append(.point(p), now: Self.ms(Date())) {
                stop(reason: "user"); state = .full; return
            }
            points += 1
            // the big number only: a speed from the distance when the Doppler gives none (iOS: -1 while walking)
            let cur = (t: p.t, x: Geo.x(p.lon), y: Geo.y(p.lat), hacc: p.hacc)
            liveSpeed = DayRec.LiveNumbers.displaySpeed(doppler: p.spd, prev: prevFix, cur: cur, shown: liveSpeed)
            prevFix = cur
            last = p
            live.add(p)
            feedPoint(p)
            // the day that stops on its own (the same rule as Android's IdleWatch)
            switch idle.feed(p.t, Geo.x(p.lon), Geo.y(p.lat)) {
            case .fine: idleWarnMin = nil
            case .warn(let left): idleWarnMin = Int((left + 59_999) / 60_000)
            case .stop(let outside): idleWarnMin = nil; stop(reason: outside ? "outside" : "idle"); return
            }
        }
        state = .recording(since: since, points: points)
    }

    /// Keeps the last 20 minutes of readings and refreshes `feed` (the analysis runs off the main actor).
    private func feedPoint(_ p: DayJournal.Point) {
        recent.append(p)
        while let f = recent.first, f.t < p.t - 1_200_000 { recent.removeFirst() }
        refreshNumbers()
        guard !feedBusy, Date().timeIntervalSince(feedAt) >= 8, let h = header else { return }
        feedBusy = true; feedAt = Date()
        let pts = recent
        Task { [weak self] in
            let l = await DayEngine.shared.live(points: pts, header: h)
            await MainActor.run {
                guard let self else { return }
                self.feedBusy = false
                if let l {
                    self.feed = DayRec.Feed.from(l)
                    // timing one descent: it stops by itself the moment the analyser says the descent is over (the shell has no Record screen)
                    if self.runMode == "run", let auto = l.autostop, self.recording { self.lastAutoReason = auto.reason; self.stop(reason: "auto") }
                }
            }
        }
    }

    private func refreshNumbers() {
        guard !numbersBusy, Date().timeIntervalSince(numbersAt) >= 30, let h = header, let e = store?.days().first(where: { $0.start == h.start }) else { return }
        numbersBusy = true; numbersAt = Date()
        Task { [weak self] in
            let n = await DayEngine.shared.totals(e)
            await MainActor.run {
                guard let self else { return }
                self.numbersBusy = false
                if let n { self.numbers = n }
            }
        }
    }

    nonisolated static func ms(_ d: Date) -> Int64 { Int64((d.timeIntervalSince1970 * 1000).rounded()) }

    /// The phone's model ("iPhone15,2"), for calibration; never a name or an id.
    static var model: String {
        var s = utsname(); uname(&s)
        return withUnsafeBytes(of: &s.machine) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
    }
}
