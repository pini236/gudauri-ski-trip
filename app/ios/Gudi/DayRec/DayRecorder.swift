import Foundation
import CoreLocation
import CoreMotion
import UIKit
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
    /// The day's four numbers so far for the live sheets, worked out from the open journal at most every 30 seconds (off the main actor),
    /// and every five minutes with the app in the background.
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
    /// The cut day the person asked to go on with waits for the location permission.
    @ObservationIgnored private var goingOn = false
    /// When the readings of this run of the recorder began (a start, or going on), epoch ms.
    @ObservationIgnored private var begun: Int64 = 0
    /// The location permission was taken away while the day records: no readings come, and the day stays open for its return.
    private(set) var noPermission = false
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
        // nothing records yet in this run of the app: a Live Activity on the screen is of a run that is gone
        live.endOld()
        found = offerCut()
        deciding = found != nil
        madeAt = Self.ms(Date())
        NotificationCenter.default.addObserver(forName: UIApplication.willTerminateNotification, object: nil, queue: .main, using: Self.terminating(self))
    }

    /// The last day never got its stop: it is offered.
    @discardableResult private func offerCut() -> (DayStore.Entry, DayJournal.Day)? {
        guard let cut = store?.interrupted() else { return nil }
        state = .interrupted(since: Date(timeIntervalSince1970: Double(cut.1.header.start) / 1000), points: cut.1.points.count)
        return cut
    }

    // MARK: a cut day at the app's launch (docs/ARCHITECTURE.md, follow-up 29; the rules are `DayRec.CutDay` and `DayRec.RunMark`)

    /// What the launch found, until it is decided whether the day goes on by itself; the sheet waits meanwhile.
    @ObservationIgnored private var found: (DayStore.Entry, DayJournal.Day)?
    private(set) var deciding = false
    @ObservationIgnored private var madeAt: Int64 = 0

    static let autosKey = "dayrec.autos"
    static let markKey = "dayrec.mark"
    private static let reportedKey = "dayrec.cut.reported"

    /// The person opened the app: called once, when it first comes to the front. A day cut a short while ago goes on with no question;
    /// any other is offered, as before. `allowed`: for the tests, where the location question cannot be answered.
    func launched(allowed: Bool? = nil) {
        guard deciding, let cut = found else { return }
        found = nil
        defer { deciding = false }
        guard isCut, writer == nil else { return }
        report(cut.1)
        let ok = allowed ?? ([.authorizedWhenInUse, .authorizedAlways].contains(lm.authorizationStatus) && lm.accuracyAuthorization == .fullAccuracy)
        let now = Self.ms(Date()), kept = UserDefaults.standard.string(forKey: Self.autosKey)
        let facts = DayRec.CutDay.Facts(cut.1, allowed: ok && Self.canRecordInBackground, autos: DayRec.CutDay.autos(kept, now: now))
        guard DayRec.CutDay.goesOn(facts, now: now) else { return }
        goOn(cut, auto: true)
        if recording { UserDefaults.standard.set(DayRec.CutDay.counted(kept, now: now), forKey: Self.autosKey) }
    }

    /// `dayrec_cut`, once for each cut: a day that waits for its answer is not told again at the next launch.
    private func report(_ day: DayJournal.Day) {
        let id = "\(day.header.start) \(day.events.count)"
        guard UserDefaults.standard.string(forKey: Self.reportedKey) != id else { return }
        UserDefaults.standard.set(id, forKey: Self.reportedKey)
        let r = DayRec.RunMark.cut(Self.kept(), start: day.header.start, last: day.points.last?.t, now: madeAt,
                                   crashed: CrashReporting.lastRunCrashed, version: Self.version)
        tell("dayrec_cut", r.props.mapValues { $0 as Any })
    }

    // MARK: the measurement's settings of the phone (docs/ARCHITECTURE.md, follow-up 31): never a place

    /// The recording's own events, with what the phone allows at this moment.
    private func tell(_ name: String, _ props: [String: Any] = [:]) {
        var p = props
        p.merge(access.props.mapValues { $0 as Any }) { mine, _ in mine }
        p["low_power"] = ProcessInfo.processInfo.isLowPowerModeEnabled
        Telemetry.shared.event(name, p)
    }

    private var access: DayRec.LocationAccess {
        let auth: DayRec.LocationAccess.Auth = switch lm.authorizationStatus {
        case .authorizedAlways: .always
        case .authorizedWhenInUse: .whenInUse
        case .denied: .denied
        case .restricted: .restricted
        default: .notDetermined
        }
        return .init(auth, precise: lm.accuracyAuthorization == .fullAccuracy)
    }
    /// What was allowed at the last look of this recording; nil when nothing records.
    @ObservationIgnored private var known: DayRec.LocationAccess?

    /// The app came to the front or went to the background; kept only while a day records.
    func moved(front: Bool) { mark { $0.front = front } }

    private func mark(_ change: (inout DayRec.RunMark) -> Void = { _ in }) {
        guard writer != nil, let header else { return }
        var m = running ?? DayRec.RunMark(start: header.start, front: UIApplication.shared.applicationState != .background, version: Self.version)
        change(&m)
        guard m != running else { return }
        running = m
        UserDefaults.standard.set(try? JSONEncoder().encode(m), forKey: Self.markKey)
    }
    @ObservationIgnored private var running: DayRec.RunMark?

    static func kept() -> DayRec.RunMark? {
        UserDefaults.standard.data(forKey: markKey).flatMap { try? JSONDecoder().decode(DayRec.RunMark.self, from: $0) }
    }

    /// The permission or the precision went down in this recording, the part before a cut too.
    private func permLost(_ start: Int64) -> Bool { Self.kept().map { $0.start == start && $0.permLost } ?? false }

    private func unmark() {
        running = nil
        UserDefaults.standard.removeObject(forKey: Self.markKey)
    }

    /// The system tells the app that it is closing (often it does not): the last readings go to the disk too.
    nonisolated static func terminating(_ rec: DayRecorder) -> @Sendable (Notification) -> Void {
        { [weak rec] _ in
            MainActor.assumeIsolated {
                rec?.mark { $0.terminated = true }
                rec?.flush()
            }
        }
    }

    private static let version: String = {
        let i = Bundle.main.infoDictionary
        return "\(i?["CFBundleShortVersionString"] as? String ?? "0")+\(i?["CFBundleVersion"] as? String ?? "0")"
    }()

    /// Going on with the cut day did not work out (no permission, or the card was closed): it is offered again, a moment later,
    /// so the sheet that is closing is down first.
    func offerAgain() {
        goingOn = false
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(700))
            if let self, self.state == .idle, self.writer == nil { self.offerCut() }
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
        goingOn = false
        guard writer == nil, store != nil, Self.canRecordInBackground else { return }
        switch lm.authorizationStatus {
        case .notDetermined: state = .asking
        case .denied, .restricted: state = .denied
        default: precise()
        }
    }

    /// The explaining sheet was dismissed without going on: back to idle, nothing is asked or recorded.
    func cancelAsk() { if state == .asking { state = .idle; goingOn = false } }

    /// Closes the explaining or blocked sheet without recording.
    func dismissState() {
        guard !recording else { return }
        state = .idle
        if goingOn { offerAgain() }
    }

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
        if goingOn { goOn(store.interrupted(), auto: false); return }
        let now = Date()
        let header = DayJournal.Header(tz: "Asia/Tbilisi", resort: "gudauri", device: Self.model, start: Self.ms(now), mode: runMode)
        guard let w = try? store.begin(header) else { return }
        self.header = header
        writer = w; points = 0; since = now
        numbers = LiveDayNumbers(descents: 0, dropM: 0, distM: 0, topKmh: nil); numbersAt = .distantPast
        // the measurement: that a day began, and what the phone allows; no position, no speed, no run
        tell("dayrec_start")
        run()
    }

    /// Goes on with the day that was cut, under the same conditions as a start: without the permission, or without precise
    /// location, the day is not touched and waits (it was closed, and a new one began beside it).
    func resume() {
        guard writer == nil, Self.canRecordInBackground, store?.interrupted() != nil else { return }
        goingOn = true
        switch lm.authorizationStatus {
        case .notDetermined: state = .asking
        case .denied, .restricted: state = .denied
        default: precise()
        }
    }

    private func goOn(_ cut: (DayStore.Entry, DayJournal.Day)?, auto: Bool) {
        goingOn = false
        let now = Self.ms(Date())
        guard let store, let cut, let w = try? store.resume(cut.0, at: now) else { return }
        let day = cut.1
        tell("dayrec_resume", ["auto": auto, "gap_min": DayRec.CutDay.gapMin(start: day.header.start, last: day.points.last?.t, now: now)])
        writer = w; points = day.points.count; header = day.header; runMode = day.header.mode ?? "day"
        since = Date(timeIntervalSince1970: Double(day.header.start) / 1000)
        run()
    }

    /// Closes the cut day as it is, without going on.
    func dismissInterrupted() {
        guard let store, let cut = store.interrupted(), let w = try? store.resume(cut.0, at: Self.ms(Date())) else { return }
        let day = cut.1
        try? w.close(day.points.last?.t ?? day.header.start, reason: "crash_recovery")
        // the end of a cut day, as Android sends it: minutes and the reason, by the contract (docs/GROWTH.md)
        tell("dayrec_stop", ["minutes": DayRec.RecordRules.cutMinutes(start: day.header.start, last: day.points.last?.t),
                             "reason": "crash_recovery", "perm_lost": permLost(day.header.start)])
        goingOn = false
        unmark()
        state = .idle
    }

    private func run() {
        let lost = permLost(header?.start ?? 0)
        running = nil
        mark { $0.permLost = lost }
        known = access
        begun = Self.ms(Date()); idle.reset(); idleWarnMin = nil; noPermission = false
        readings()
        if motion.isAccelerometerAvailable {
            motion.accelerometerUpdateInterval = 1.0 / 25
            motion.startAccelerometerUpdates(to: motionQueue, withHandler: Self.accelHandler(accel))
        }
        state = .recording(since: since, points: points)
        live.begin(since: since)
    }

    private func readings() {
        lm.allowsBackgroundLocationUpdates = true
        lm.showsBackgroundLocationIndicator = true
        lm.startUpdatingLocation()
    }

    /// "Keep recording" on the notice of the stop: the time without moving starts again, and the notice comes back only at its end.
    func keepRecording() { idle.reset(); idleWarnMin = nil }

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
            tell("dayrec_stop", ["minutes": Int((Date().timeIntervalSince(since) / 60).rounded()), "reason": reason,
                                 "perm_lost": running?.permLost ?? false])
        }
        writer = nil; known = nil; last = nil; liveSpeed = nil; prevFix = nil; noPermission = false; idleWarnMin = nil
        feed = .none; recent = []; header = nil
        unmark()
        live.end()
        state = .idle
    }

    /// Lines to the disk now (going to the background); the 30-second rule covers the rest.
    func flush() { try? writer?.sync(now: Self.ms(Date())) }

    /// The system told of the permission while a day records.
    func permission(_ now: DayRec.LocationAccess) {
        let before = known
        if DayRec.LocationAccess.change(&known, to: now) {
            if let before, now.less(than: before) { mark { $0.permLost = true } }
            Telemetry.shared.event("dayrec_perm", now.props.mapValues { $0 as Any })
        }
        // taken away in the middle: the day stays open; given back: the readings are asked for again
        if noPermission, now.allowed { readings() }
        noPermission = !now.allowed
    }

    nonisolated func locationManagerDidChangeAuthorization(_ m: CLLocationManager) {
        let s = m.authorizationStatus
        Task { @MainActor in
            let allowed = s == .authorizedWhenInUse || s == .authorizedAlways
            if recording { permission(access); return }
            // allowed in Settings after "go on" met a refusal
            if goingOn, state == .denied, allowed { precise(); return }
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

    private func write(_ all: [DayJournal.Point]) {
        let now = Self.ms(Date())
        let ps = all.filter { !DayRec.RecordRules.old($0.t, started: begun, now: now) }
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
        let every = DayRec.RecordRules.numbersEvery(background: UIApplication.shared.applicationState == .background)
        guard !numbersBusy, Date().timeIntervalSince(numbersAt) >= every, let h = header, let e = store?.days().first(where: { $0.start == h.start }) else { return }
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
