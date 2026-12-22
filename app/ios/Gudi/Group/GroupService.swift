import Foundation
import Security
import GudiData
import GudiDomain

/// The app's one door to accounts and groups (13.5 on iPhone): the real server through GudiDomain's client (the
/// session in the Keychain, the group copies in the app's private files), or, in the screenshots only, the pretend
/// server with made-up people (`-qaRoute "grp:...+group=admin"`, as Android's debug DevServer).
///
/// Other parts use it through these, and nothing else:
/// - `GroupService.shared.submitBest(game:score:)`: a game's high score to the group tables (Q9, the contract's "השיאים").
/// - `GroupService.shared.addMeetup(groupId:station:at:)` and `myGroups()`: the meeting point saves a meetup (Q8).
/// - `GroupService.inviteCode(for:)`: an invite link (`/j/<token>`, `/join/<code>`) as its code, for the root's onOpenURL.
/// - `tripSaved(_:)`: called by AppModel after "your trip" is saved, so a group shows it.
@MainActor
final class GroupService {
    static let shared = GroupService()

    let api: GroupAPI
    /// The real server's door, for the ski-day upload (nil with the screenshots' pretend server).
    let serverClient: ServerClient?
    /// Group live location's door (M-15): the real server, or the screenshots' stand-in with made-up people.
    let liveServer: LiveServer
    /// True with the pretend server (the screenshots).
    let fake: Bool
    private var live: LiveGroupAPI?

    /// The games with a high-score table (Q9), by their key on the server and the site.
    static let games = ["descent", "school", "fresh", "snowball", "merge"]

    private init() {
        let d = UserDefaults.standard
        if let seed = d.string(forKey: "qa.group") {
            let l = Lang(rawValue: d.string(forKey: "lang") ?? "") ?? Lang.auto(Locale.preferredLanguages)
            api = FakeGroupAPI(seed: seed, hebrew: l == .he)
            liveServer = QALiveServer(seed: d.string(forKey: "qa.live") ?? "")
            fake = true
            serverClient = nil
            return
        }
        fake = false
        let base = (try? FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true))
            ?? FileManager.default.temporaryDirectory
        let dir = base.appendingPathComponent("server", isDirectory: true)
        // the group copies are private and never backed up (as Android's backup off)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        var u = dir
        var rv = URLResourceValues(); rv.isExcludedFromBackup = true
        try? u.setResourceValues(rv)
        let server = ServerClient(url: ServerConfig.url, key: ServerConfig.key, store: KeychainSessionStore())
        let realtime = Realtime(server: server, sockets: WebSocketFactory())
        Task { await server.setOnToken { Task { await realtime.tokenChanged() } } }
        let sync = Sync(server: server, dir: dir.appendingPathComponent("groups", isDirectory: true), games: Self.games, realtime: realtime)
        let trips = TripSync(server: server, file: dir.appendingPathComponent("trip.json"))
        let l = LiveGroupAPI(server: server, sync: sync, tripSync: trips, profileFile: dir.appendingPathComponent("me.json"),
                             lang: { Strings.shared.lang.rawValue })
        live = l
        api = l
        serverClient = server
        liveServer = LiveServerClient(server)
    }

    /// On launch and when the app comes back: what waits goes out.
    func flush() async { await live?.flush() }

    func tripSaved(_ trip: Trip?) { Task { await api.tripSaved(trip) } }

    /// A game's high score to the groups' tables; false when I am in no group (then nothing is sent).
    @discardableResult
    func submitBest(game: String, score: Int) async -> Bool { await api.submitBest(game: game, score: score) }

    /// The records the group's table has not had yet, sent and then marked (only the best counts there, decision 44).
    func sendBests() async {
        for (game, score) in Bests.unsent() where score > 0 {
            if await submitBest(game: game, score: score) { Bests.markSent(game, score) }
        }
    }

    func myGroups() async -> [GroupSummary] { (try? await api.myGroups()) ?? [] }

    /// The group tile's "n friends": the members of a group, nil when the answer is not there (the tile then shows the name).
    func memberCount(_ id: String) async -> Int? { (try? await api.group(id))?.members.count }

    func addMeetup(groupId: String, station: String, at: Date) async throws {
        try await api.addMeetup(groupId, station: station, at: at)
        Telemetry.shared.event("meetup_create", ["reminder": true])
    }

    // MARK: meetup reminders (Q8)

    /// The meetups of each of my groups as last seen, kept on the phone, so the reminders know all of them (also with
    /// no signal). Each group page updates its own; the hub drops the groups I left and reads the others again.
    private var reminderItems: [String: [MeetReminders.Item]] = {
        guard let d = UserDefaults.standard.data(forKey: "group.reminders"),
              let v = try? JSONDecoder().decode([String: [MeetReminders.Item]].self, from: d) else { return [:] }
        return v
    }()

    /// All my groups' meetups as the mountain's flags take them (the phone's copy only, no new call).
    private(set) var flagMeetups: [String: [MeetFlags.In]] = [:]
    var flagInputs: [MeetFlags.In] { flagMeetups.values.flatMap { $0 } }

    /// One group's meetups as the reminders take them: the station's name, the group, the time in Gudauri, the card.
    func meetupsSeen(_ group: TripGroup, runs: RunsAndLifts?) {
        guard !fake else { return }
        flagMeetups[group.id] = group.meetups.map { MeetFlags.In(id: $0.id, group: group.id, station: $0.station, at: $0.at) }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 4 * 3600)!
        reminderItems[group.id] = group.meetups.compactMap { m in
            let c = cal.dateComponents([.year, .month, .day, .hour, .minute], from: m.at)
            guard let y = c.year, let mo = c.month, let d = c.day, let h = c.hour, let mi = c.minute,
                  let day = Day(y, mo, d), let t = ClockTime(h, mi) else { return nil }
            let time = String(format: "%02d:%02d", h, mi)
            return MeetReminders.Item(id: m.id, at: Int64(m.at.timeIntervalSince1970 * 1000), place: Self.stationName(m.station, runs),
                                      group: group.name, time: time, open: Meet.path(m.station, t, day))
        }
        armReminders()
    }

    /// The route that opens the meeting-point screen on a meetup (its station, day and time in Gudauri), as the reminders open it.
    static func meetPath(station: String, at: Date) -> String? {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 4 * 3600)!
        let c = cal.dateComponents([.year, .month, .day, .hour, .minute], from: at)
        guard let y = c.year, let mo = c.month, let d = c.day, let h = c.hour, let mi = c.minute,
              let day = Day(y, mo, d), let t = ClockTime(h, mi) else { return nil }
        return Meet.path(station, t, day)
    }

    /// After the list of my groups is known: groups I am no longer in lose their reminders, the others are read again.
    func refreshReminders(_ groups: [GroupSummary], runs: RunsAndLifts?) async {
        guard !fake else { return }
        let ids = Set(groups.map(\.id))
        reminderItems = reminderItems.filter { ids.contains($0.key) }
        flagMeetups = flagMeetups.filter { ids.contains($0.key) }
        armReminders()
        for g in groups { if let full = try? await api.group(g.id) { meetupsSeen(full, runs: runs) } }
    }

    /// Signed out or the account deleted: no reminders are left.
    func forgetReminders() {
        reminderItems = [:]
        flagMeetups = [:]
        armReminders()
    }

    /// The meetups that would remind now, for the question before the phone's own (U01).
    func dueReminderIds() -> [String] { Reminders.dueIds(reminderItems.values.flatMap { $0 }) }

    /// A meetup's reminder turned on or off: the scheduled ones follow.
    func remindersChanged() { if !fake { armReminders() } }

    private func armReminders() {
        if let d = try? JSONEncoder().encode(reminderItems) { UserDefaults.standard.set(d, forKey: "group.reminders") }
        Reminders.sync(meetups: reminderItems.values.flatMap { $0 })
    }

    /// The station's name as the meeting point gives it ("158744075b": the bottom station of Goodaura).
    static func stationName(_ id: String, _ runs: RunsAndLifts?) -> String {
        let top = id.hasSuffix("t")
        guard let lift = runs?.lifts.first(where: { $0.id == String(id.dropLast()) }) else { return id }
        let n = "\u{2068}\(lift.name)\u{2069}"
        return top ? S.meetWhereTopStation(lifts: n) : S.meetWhereBottomStation(lifts: n)
    }

    /// An invite link of the site that opens here (A-31): `/j/<token>` or `/join/<code>`, also `#join/<code>`: the code or token,
    /// which the shell opens as the invitation sheet.
    static func inviteCode(for url: URL) -> String? {
        let s = url.absoluteString
        if let code = InviteCode.fromLink(s) { return code }
        if let f = url.fragment, f.hasPrefix("join/") {
            let c = InviteCode.clean(String(f.dropFirst(5)))
            if InviteCode.isCode(c) { return c }
        }
        return nil
    }
}

/// The session only on this phone, in the Keychain (this device only, after the first unlock: never synced to iCloud).
final class KeychainSessionStore: SessionStore, @unchecked Sendable {
    private let lock = NSLock()
    private let account = "session"
    private let service = "io.github.pini236.skiapp.server"

    private var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: account]
    }

    func load() -> Session? {
        lock.withLock {
            var q = query
            q[kSecReturnData as String] = true
            q[kSecMatchLimit as String] = kSecMatchLimitOne
            var out: AnyObject?
            guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let d = out as? Data else { return nil }
            return try? JSONDecoder().decode(Session.self, from: d)
        }
    }

    func save(_ s: Session?) {
        lock.withLock {
            SecItemDelete(query as CFDictionary)
            guard let s, let d = try? JSONEncoder().encode(s) else { return }
            var q = query
            q[kSecValueData as String] = d
            q[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            SecItemAdd(q as CFDictionary, nil)
        }
    }
}

/// The real WebSocket for Realtime (the system's, no library), as Android's OkHttpSockets.
struct WebSocketFactory: SocketFactory {
    func open(_ url: String, _ listener: SocketListener) -> Socket {
        let task = URLSession.shared.webSocketTask(with: URL(string: url)!)
        let s = WebSocket(task: task, listener: listener)
        s.start()
        return s
    }
}

final class WebSocket: Socket, @unchecked Sendable {
    private let task: URLSessionWebSocketTask
    private let listener: SocketListener
    private let lock = NSLock()
    private var closed = false

    init(task: URLSessionWebSocketTask, listener: SocketListener) { self.task = task; self.listener = listener }

    func start() {
        task.resume()
        // the socket opens with its first exchange; a ping both checks it and says "open"
        task.sendPing { [weak self] err in
            guard let self else { return }
            if err != nil { self.end() } else { self.listener.onOpen(); self.receive() }
        }
    }

    private func receive() {
        task.receive { [weak self] r in
            guard let self else { return }
            switch r {
            case .success(.string(let t)): self.listener.onMessage(t); self.receive()
            case .success(.data(let d)): self.listener.onMessage(String(decoding: d, as: UTF8.self)); self.receive()
            case .success: self.receive()
            case .failure: self.end()
            }
        }
    }

    private func end() {
        let first = lock.withLock { () -> Bool in defer { closed = true }; return !closed }
        if first { listener.onClosed() }
    }

    func send(_ text: String) { task.send(.string(text)) { [weak self] e in if e != nil { self?.task.cancel(); self?.end() } } }

    func close() {
        lock.withLock { closed = true }
        task.cancel(with: .normalClosure, reason: nil)
    }
}
