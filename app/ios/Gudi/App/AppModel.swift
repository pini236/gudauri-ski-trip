import SwiftUI
import GudiData
import GudiDomain

/// Where the app can go, from home's signs and from links (Android's nav/Nav.kt).
enum Route: Hashable {
    case map(run: String? = nil)
    case meet(station: String? = nil)
    case games
    case game(String)
    case group
    case trip
    /// The ski-pass prices (round 40): what the trip's ski days cost on a pass.
    case skipass
    /// The ski day's screens (round 29, decision 76): recording, my days, one day.
    case record, days
    /// My days by date (part A2): the recordings that are not a ski day.
    case others
    case day(Int64)
    /// The example day of My days (round 29, "דוגמה"): a whole day for a new skier and for the App Store reviewer.
    case daySample
    /// The day again on the 3D map (round 29): a dot along your line, with the time and the speed.
    case replay(Int64)
    case replaySample
    /// The day's story (I9: the page, the player and the share sheet) and the records page (I8c); the shell's entry views.
    case story(Int64)
    case storySample
    /// The one story and the one film of a date with several recordings ("2027-01-11"), only with the list by date.
    case storyDate(String), replayDate(String)
    case records
    /// The group's own screens: its page, joining, the account (Group/GroupRoute.swift)
    case groups(GroupRoute)

    /// "map", "map:Tatra 2", "meet", "games", "game:merge", "group", "about", "trip" (the screenshots' launch argument).
    init?(qa: String) {
        let parts = qa.split(separator: ":", maxSplits: 1).map(String.init)
        // "_" for a space, as the screenshot list splits on spaces ("map:Tatra_2")
        let arg = parts.count > 1 ? parts[1].replacingOccurrences(of: "_", with: " ") : nil
        switch parts.first {
        case "map": self = .map(run: arg)
        case "meet": self = .meet(station: arg)
        case "games": self = .games
        case "game": guard let arg else { return nil }; self = .game(arg)
        case "group": self = .group
        case "trip": self = .trip
        case "skipass": self = .skipass
        case "record": self = .record
        case "days": self = .days
        case "others": self = .others
        case "day": guard let start = arg.flatMap(Int64.init) else { return nil }; self = .day(start)
        case "daysample": self = .daySample
        case "replaysample": self = .replaySample
        case "records": self = .records
        case "storysample": self = .storySample
        case "grp": guard let r = arg.flatMap(GroupRoute.init(qa:)) else { return nil }; self = .groups(r)
        default: return nil
        }
    }
}

/// What the whole app shares (the site's data, the user's trip, the lift status), kept by the root and read by screens
/// through the environment (`@Environment(AppModel.self)`). Data comes only from the site (decision 25); the trip only on the phone (decision 27).
@MainActor
@Observable
final class AppModel {
    let runs: RunsAndLifts?
    /// The terrain model (site/data/terrain.json), parsed by the map when it first opens.
    let terrainURL: URL?
    /// The ski day's recorder (decision 76): made when the resort has the ski day,
    /// whatever the site lists; nil in 1.0. No screen yet (round 29).
    let dayRecorder: DayRecorder?
    /// Food and services near the stations (round 31); nil where the site does not list the feature.
    let places: Places?
    /// Useful places and MTA's live cameras (canvas page `svc`): `services.json`, from OSM; nil when the file is missing or not one this app knows.
    let services: Services?
    /// The painted village's frame (I7): which places the food screen calls the village. Packed by `tools/build-ios-data.py`.
    let villageFrame: VillageFrame?
    /// The opening date (round 39) and the ski-pass prices (round 40), from the site's files; nil where there is none or the file is not one this app knows.
    let season: Season?
    let prices: Prices?
    /// New this season (WN, 14.12.2026): whats-new.json and the approximate routes of new-routes.json (decision 110), through the
    /// same refreshed site data; nil when this version cannot read them.
    let whatsNew: WhatsNew.Data?
    /// The opening date this phone saw before this launch: a move later is told against it (a new user sees the date only).
    let seenOpen: Day?
    var status: LiftStatus
    var path: [Route] = []
    /// The lift board's sheet over the map (S2, S3), opened from home's board or the map's bar.
    var statusSheet = false
    /// The last weather answer (round 19), kept on the phone.
    var forecast: Forecast?
    /// The lift report was read at least once (status_view goes after the first answer, as on Android).
    var statusLoaded = false
    /// False while the app is in the background: the polling and the clock tick then wait (battery, ski day with the screen off).
    var isActive = true
    /// An invite link's code or token that arrived (onOpenURL); the shell opens its invitation sheet and clears it.
    var pendingInvite: String?
    /// The lift the trail map should frame and open when it next opens ("see on the trail map" from the meeting point);
    /// the map clears it once read.
    var mapLift: String?

    /// The user's own trip, as JSON in Android's format, in UserDefaults.
    var trip: Trip? {
        didSet {
            UserDefaults.standard.set(trip?.json(), forKey: "trip")
            // a group shows it (Q7): to the server too, once this phone has a session there
            GroupService.shared.tripSaved(trip)
        }
    }

    init() {
        let data = { (name: String) in Bundle.main.url(forResource: name, withExtension: "json", subdirectory: "Data") }
        // the runs and lifts: a copy refreshed from the site if one passed the checks, else the packaged one
        let appVersion = (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0") + "." + (Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "0")
        let store = SiteDataStore(
            dir: FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("sitedata", isDirectory: true),
            appVersion: appVersion,
            packaged: { name in Bundle.main.url(forResource: String(name.dropLast(5)), withExtension: "json", subdirectory: "Data").flatMap { try? Data(contentsOf: $0) } })
        runs = store.read("runs-and-lifts.json").flatMap { try? RunsAndLifts.decode($0) }
        // new data is read at the next launch, never swapped under the user's feet; nothing is fetched in the screenshots' runs
        #if DEBUG
        if UserDefaults.standard.string(forKey: "qaRoute") == nil { Task.detached { await store.refresh() } }
        #else
        Task.detached { await store.refresh() }
        #endif
        terrainURL = data("terrain")
        let names = runs.map { LiftStatus.names($0.lifts) } ?? []
        let now = Int64(Date().timeIntervalSince1970 * 1000)
        // the screenshots' screen and switches, one launch argument: "map:Tatra_2+status=fresh+sheet=status"
        // (DEBUG builds only; a Release build has no route, no flags and no switches)
        var qa: [String] = []
        var flags: [String: String] = [:]
        #if DEBUG
        qa = (UserDefaults.standard.string(forKey: "qaRoute") ?? "").split(separator: "+").map(String.init)
        for f in qa.dropFirst() { let kv = f.split(separator: "=", maxSplits: 1).map(String.init); flags[kv[0]] = kv.count > 1 ? kv[1] : "1" }
        // a switch lives for one launch only: clear the last launch's
        for k in UserDefaults.standard.dictionaryRepresentation().keys where k.hasPrefix("qa.") { UserDefaults.standard.removeObject(forKey: k) }
        for (k, v) in flags where k != "status" && k != "sheet" { UserDefaults.standard.set(v, forKey: "qa." + k) }
        #endif
        // the screenshots' own report (fresh, old, none), never the site's
        qaStatus = flags["status"]
        qaWeather = flags["weather"]
        // a pinned moment in Gudauri time ("2027-01-12T10:00"), for the boards that depend on the trip's stage
        qaNow = flags["now"].flatMap { Forecast.millis(local: $0) }.map { Date(timeIntervalSince1970: Double($0) / 1000) }
        // food and services near the stations (round 31): only where the site lists the feature, and only a file this app knows
        let resorts = store.read("resorts.json").flatMap { try? Resorts.decode($0) }
        places = resorts?.has(Places.feature) == true ? data("places").flatMap { try? Data(contentsOf: $0) }.flatMap(Places.parse) : nil
        services = data("services").flatMap { try? Data(contentsOf: $0) }.flatMap(Services.parse)
        villageFrame = data("village-frame").flatMap { try? Data(contentsOf: $0) }.flatMap(VillageFrame.parse)
        season = Season.parse(resorts)
        seenOpen = flags["seenopen"].flatMap(Season.localDate) ?? Season.localDate(UserDefaults.standard.string(forKey: "season.seen_open"))
        prices = resorts?.has(Prices.feature) == true ? store.read("prices.json").flatMap(Prices.parse) : nil
        whatsNew = store.read("whats-new.json").flatMap { WhatsNew.parse($0, store.read("new-routes.json")) }
        dayRecorder = resorts?.has("dayrec") == true || flags["dayrec"] != nil ? DayRecorder() : nil
        forecast = qaWeather == "sample" ? WeatherSource.sample(now: qaNow.map { Int64($0.timeIntervalSince1970 * 1000) } ?? now) : qaWeather != nil ? nil : WeatherSource.cached()
        status = LiftStatus(names: names, report: qaStatus.map { StatusSource.qa($0, now: now) } ?? StatusSource.cached(), now: now)
        // the screenshots on GitHub only (a launch argument): a made-up trip, never the crew's flight
        #if DEBUG
        trip = UserDefaults.standard.string(forKey: "qaTrip") == "1" ? Self.sample : Trip.from(json: UserDefaults.standard.data(forKey: "trip"))
        #else
        trip = Trip.from(json: UserDefaults.standard.data(forKey: "trip"))
        #endif
        // and the screen to open at start, for the screenshots (app/ios/qa/shots)
        if let r = qa.first.flatMap(Route.init(qa:)) { path = [r] }
        statusSheet = flags["sheet"] == "status"
        // the simulator's end-to-end check: record a simulated route with no screen (simctl location)
        if flags["dayrec"] == "start" { dayRecorder?.start() }
    }

    /// A made-up trip for the screenshots (invented flight numbers, as Android's QA).
    static let sample = Trip(Leg(Day(2027, 1, 10)!, flight: "XX 101", from: "TLV", to: "TBS", departs: ClockTime(16, 0)!, arrives: ClockTime(20, 35)!),
                             Leg(Day(2027, 1, 15)!, flight: "XX 102", from: "TBS", to: "TLV", departs: ClockTime(1, 35)!, arrives: ClockTime(2, 15)!))

    private let qaStatus: String?
    private let qaWeather: String?
    private let qaNow: Date?

    /// Now, or the screenshots' pinned moment.
    func clock(_ d: Date) -> Date { qaNow ?? d }

    /// Today in the resort's own calendar (round 39): the opening is counted by its clock, never the phone's.
    func seasonToday(_ d: Date) -> Day { Season.today(d, tz: season?.tz ?? Season.defaultTZ) }

    func seasonState(_ d: Date) -> Season.State { Season.decide(season, today: seasonToday(d), fresh: status.fresh, anyOpen: status.anyOpen, seenOpen: seenOpen) }

    func opening(_ d: Date) -> OpeningView? { OpeningView.of(season, seasonState(d), today: seasonToday(d)) }

    /// The planned date when it has passed and the lifts say nothing.
    func lateOpen(_ d: Date) -> Day? { seasonState(d).kind == .noInfo ? season?.open : nil }

    /// Remembers the date once the countdown is shown, and never lets a date seen earlier be replaced by an earlier one (a rollback would hide a move).
    func rememberSeason(_ d: Date) {
        guard let season, seasonState(d).kind == .countdown else { return }
        if let was = Season.localDate(UserDefaults.standard.string(forKey: "season.seen_open")), !(was < season.open) { return }
        UserDefaults.standard.set(season.open.iso, forKey: "season.seen_open")
    }

    /// The ski days of the trip, when there are some.
    var skiDays: Int? { trip.map { $0.skiDayCount() }.flatMap { $0 > 0 ? $0 : nil } }

    /// The ski-pass row on home: the trip's days and what they cost on a pass, or the day ticket; nil with no prices or a list past its date.
    func skipassEntry(_ d: Date) -> SkipassEntry? {
        guard let prices, prices.valid(seasonToday(d)), let daily = prices.daily(child: false) else { return nil }
        let q = skiDays.flatMap { prices.price(days: $0, child: false) }
        return SkipassEntry(days: q != nil ? skiDays : nil, total: q?.total, daily: daily)
    }

    func weather(_ now: Date) -> WeatherNow { WeatherNow(forecast: forecast, now: Int64(now.timeIntervalSince1970 * 1000)) }

    /// A link of the site opened in the app (a universal link, once the site's apple-app-site-association exists):
    /// a run (#map/run/<key>) or a meeting point (#meet/<station>/<HHMM>/<YYYYMMDD>); anything else stays home.
    func open(_ url: URL) {
        if let l = MeetLink.parse(url: url.absoluteString) {
            let arg = [l.station, l.time, l.day].compactMap { $0 }.joined(separator: "/")
            path = [.meet(station: arg.isEmpty ? nil : arg)]
            return
        }
        guard let f = URLComponents(url: url, resolvingAgainstBaseURL: false)?.fragment else { return }
        let parts = f.split(separator: "/", maxSplits: 2).map(String.init)
        if parts.first == "map" {
            let key = parts.count == 3 && parts[1] == "run" ? parts[2].removingPercentEncoding : nil
            path = [.map(run: key.flatMap { k in runs?.pistes.contains { $0.key == k } == true ? k : nil })]
        }
    }

    func go(_ r: Route) { path.append(r) }
    func back() { if !path.isEmpty { path.removeLast() } }

    /// Reads the lift report while the app is open: every five minutes in season, at most once a day out of it (the
    /// site's and Android's rule); the status is also re-dated each minute, so a report goes stale on time.
    func pollStatus() async {
        var last: Int64 = 0
        while !Task.isCancelled {
            if !isActive { try? await Task.sleep(for: .seconds(5)); continue }
            let now = Int64(Date().timeIntervalSince1970 * 1000)
            var report = status.report
            if qaStatus == nil, now - last >= LiftStatus.everyMs {
                last = now
                let month = Calendar(identifier: .gregorian).component(.month, from: Date())
                report = await StatusSource.load(inSeason: LiftStatus.inSeason(month: month), now: now)
            }
            status = LiftStatus(names: status.names, report: report, now: now)
            statusLoaded = true
            if qaWeather == nil, let f = await WeatherSource.load(now: now) { forecast = f }
            try? await Task.sleep(for: .seconds(60))
        }
    }
}

/// The site's address: data, links that open in the app, the privacy page.
enum Site {
    static let base = URL(string: "https://gudauri-ski-trip.vercel.app")!
    static func privacy(_ lang: Lang) -> URL { URL(string: "https://gudauri-ski-trip.vercel.app/privacy#\(lang.rawValue)")! }
    /// The support page (round 33), in the language of the app, like the privacy page.
    static func support(_ lang: Lang) -> URL { URL(string: "https://gudauri-ski-trip.vercel.app/support#\(lang.rawValue)")! }
}
