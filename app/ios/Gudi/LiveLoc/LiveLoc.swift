import SwiftUI
import CoreLocation
import GudiData
import GudiDomain

/// Group live location on iPhone (docs/ARCHITECTURE.md M-15, M-14; design/handoff/2026-12-15-group-location): my shares, the
/// points the server returned, the pill's state, and the one sender. As Android's live location model.
///
/// - **The app never decides who sees whom:** it draws what the server returned (`live_positions`), named from my groups.
/// - **Only in the foreground, only with the pill on screen** (no-go 3): the gate (`LiveGate`) opens the location feed, the
///   sending and the 15 s reading; closed, nothing is sent or read, and "where am I" stays on the phone (no-go 8).
/// - Nothing about a position is logged or measured (no-go 6): the only events are `loc_share_start {groups_count}` and
///   `loc_share_stop {reason}`.
@MainActor
@Observable
final class LiveLoc {
    static let shared = LiveLoc()

    /// The pill's one line under its words, at most one at a time.
    enum Line: Equatable {
        case none, noPerm, offline, outside
        /// A new member, once (GL6): their user id (the circle's colour) and name.
        case joined(String, String)
    }

    /// A member drawn on the mountain or listed: name, the returned point, and the group it came through.
    struct Person: Identifiable, Equatable {
        let id: String
        let name: String
        let point: LivePoint
        let group: String
    }

    private(set) var mine: [String: LiveShareRow] = [:]
    private(set) var shares: [String: [LiveShareRow]] = [:]
    private(set) var groups: [TripGroup] = []
    private(set) var points: [LivePoint] = []
    private(set) var blocked: Set<String> = []
    /// The groups whose shares the last read returned (the card never guesses from an unread group).
    private(set) var sharesRead: Set<String> = []
    private(set) var line: Line = .none
    /// A new member's one-time line is up under the pill.
    var joinedLine: Bool { if case .joined = line { true } else { false } }
    /// A once-only line for the top pill (trip over, left a group); the shell shows it and clears it.
    var notice: String?
    /// My last reading while sharing, in memory only, for "1.6 km from you".
    private(set) var myFix: (lat: Double, lon: Double)?
    /// The group whose people the mode shows (two groups: one at a time, GL9).
    var modeGroup: String?
    /// Server time is the points' clock; this is the phone's, ticked by the reading loop so ages move.
    private(set) var now = Date()

    var pillOnScreen = false { didSet { if pillOnScreen != oldValue { gateChanged() } } }
    var foreground = true { didSet { if foreground != oldValue { gateChanged() } } }

    private var server: LiveServer { GroupService.shared.liveServer }
    private let sender: LiveSender
    @ObservationIgnored private weak var location: WhereAmI?
    @ObservationIgnored private var poll: Task<Void, Never>?
    @ObservationIgnored private var refreshing = false

    private init() { sender = LiveSender(server: GroupService.shared.liveServer) }

    // MARK: what the screens read

    private var meId: String? { GroupService.shared.api.me()?.userId }
    /// The groups where my share is active.
    var activeGroups: [String] { LiveShare.activeGroups(Array(mine.values), now: Date()) }
    /// The pill shows while I have a share that has not ended (active or paused).
    var hasPill: Bool { mine.values.contains { $0.state(Date()) != .consent_ended } }
    /// Every share of mine that has not ended is paused (one pause for all, GL3).
    var paused: Bool { hasPill && activeGroups.isEmpty }
    var gate: LiveGate { LiveGate(active: !activeGroups.isEmpty, pillOnScreen: pillOnScreen, foreground: foreground) }

    func groupName(_ id: String) -> String { groups.first { $0.id == id }?.name ?? "" }

    /// The pill's words: "משותף עם גודאורי 2027", or "משותף עם 2 קבוצות".
    var pillText: String {
        let live = paused ? mine.values.filter { $0.state(Date()) == .paused }.map(\.groupId) : activeGroups
        if live.count == 1 { return S.appLocPill(group: "\u{2068}\(groupName(live[0]))\u{2069}") }
        return S.appLocPillN(n: String(live.count))
    }

    /// The people to draw: every returned point but mine and the blocked, named from my groups (a point of someone not in a
    /// group I share in is not drawn; the server would not return it).
    var people: [Person] {
        guard !paused else { return [] }
        let me = meId
        var out: [Person] = []
        for p in points where p.userId != me && !blocked.contains(p.userId) {
            let inMode = modeGroup.flatMap { gid in groups.first { $0.id == gid } }
            let candidates = inMode.map { [$0] } ?? groups
            guard let g = candidates.first(where: { g in g.members.contains { $0.userId == p.userId } && shares[g.id]?.contains { $0.userId == p.userId } == true }),
                  let m = g.members.first(where: { $0.userId == p.userId }) else { continue }
            out.append(Person(id: p.userId, name: m.name, point: p, group: g.id))
        }
        return out
    }

    func age(_ p: LivePoint) -> Double { max(0, now.timeIntervalSince(p.updatedAt)) }

    /// Members of a group who are on the map now (an active share), me excluded.
    func onMap(_ groupId: String) -> [Member] {
        guard let g = groups.first(where: { $0.id == groupId }) else { return [] }
        let on = Set((shares[groupId] ?? []).filter { $0.state(Date()) == .active }.map(\.userId))
        return g.members.filter { !$0.me && on.contains($0.userId) && !blocked.contains($0.userId) }
    }

    /// The groups ONE card asks about now (round 3, GL22): every group whose shares were read, the trip not over, no share
    /// or its consent ended, and no "not now" or decline on this phone that still holds (LiveAsk.groups).
    func cardGroups(only: String? = nil) -> [String] {
        LiveAsk.groups(cardInputs(only: only), marks: Self.marks, now: Date())
    }

    /// The card's rows as the rules read them (in my groups' order).
    func cardInputs(only: String? = nil) -> [LiveAsk.Group] {
        groups.filter { only == nil || $0.id == only }.map {
            LiveAsk.Group(id: $0.id, mine: mine[$0.id], read: sharesRead.contains($0.id), tripOver: LiveAsk.tripEnded($0.endsOn, now: Date()))
        }
    }

    // MARK: the shell's hooks

    func attach(_ w: WhereAmI) {
        location = w
        w.shareFeed = { [weak self] lat, lon, acc in self?.feed(lat: lat, lon: lon, acc: acc) }
        gateChanged()
    }

    func permissionChanged() { updatePermLine(); gateChanged() }

    /// Read my groups and the shares again (on the shell's start, the return to the foreground, after a yes, a pause).
    func refresh() async {
        guard !refreshing else { return }
        refreshing = true
        defer { refreshing = false }
        let api = GroupService.shared.api
        guard let me = api.me() else { clear(); return }
        guard let list = try? await api.myGroups() else { return }
        var full: [TripGroup] = []
        for s in list {
            if let g = api.watch(s.id).now.group { full.append(g) } else if let g = try? await api.group(s.id) { full.append(g) }
        }
        let before = mine
        let knownIds = groups.reduce(into: [String: Set<String>]()) { $0[$1.id] = Set($1.members.map(\.userId)) }
        for g in groups { lastNames[g.id] = g.name }
        groups = full
        guard let rows = try? await server.shares(full.map(\.id)) else { gateChanged(); return }
        var byGroup: [String: [LiveShareRow]] = [:]
        for r in rows { byGroup[r.groupId, default: []].append(r) }
        shares = byGroup
        sharesRead = Set(full.map(\.id))
        mine = Dictionary(rows.filter { $0.userId == me.userId }.map { ($0.groupId, $0) }, uniquingKeysWith: { a, _ in a })
        blocked = Set((try? await server.blocks()) ?? [])
        let nowD = Date()
        // the consent ended while I shared: one line, then the card again on the next look at the group (GL13)
        for (gid, r) in before where r.state(nowD) == .active && mine[gid]?.state(nowD) != .active {
            if mine[gid] == nil {
                if !full.contains(where: { $0.id == gid }) { notice = S.appLocLeftGroup(group: "\u{2068}\(knownName(gid))\u{2069}"); stopEvent("left_group") }
            } else if mine[gid]?.state(nowD) == .consent_ended {
                notice = S.appLocTripOver; stopEvent("trip_ended")
            }
        }
        // a new member in a group I share in: one line on the pill, a notice and not a question (GL6, M-15)
        for g in full where mine[g.id]?.state(nowD) == .active {
            guard let old = knownIds[g.id] else { continue }
            if let n = g.members.first(where: { !old.contains($0.userId) && !$0.me }) { line = .joined(n.userId, n.name) }
        }
        updatePermLine()
        gateChanged()
    }

    @ObservationIgnored private var lastNames: [String: String] = [:]
    private func knownName(_ gid: String) -> String { lastNames[gid] ?? "" }

    private func clear() {
        mine = [:]; shares = [:]; sharesRead = []; groups = []; points = []; blocked = []; line = .none
        gateChanged()
    }

    // MARK: actions

    /// The card's press (round 3, condition 3): one `live_share_consent` per checked group, each its own call and result;
    /// the unchecked are declined on the phone only (no call). Returns the groups that failed, with the last error code.
    /// Then the system's when-in-use question once, if anything took.
    func consent(_ ids: [String], declined: [String]) async -> (failed: Set<String>, code: String?) {
        var failed: Set<String> = [], code: String?
        for id in ids {
            do { _ = try await server.consent(id); Self.clearMarks(id) }
            catch { failed.insert(id); code = (error as? ServerError)?.code ?? "offline" }
        }
        let at = Date()
        for id in declined { UserDefaults.standard.set(at.timeIntervalSince1970, forKey: "live.declined." + id) }
        await refresh()
        let took = ids.count - failed.count
        if took > 0 { Telemetry.shared.event("loc_share_start", ["groups_count": max(1, activeGroups.count)]) }
        // the system's when-in-use question once, after the card closes (all took); with a failure the card stays (GL25)
        if took > 0 && failed.isEmpty { location?.askForSharing() }
        return (failed, code)
    }

    /// The card closed after a partial failure (`סגירה`): what took still shares, so the system's question now.
    func askIfSharing() { if !activeGroups.isEmpty { location?.askForSharing() } }

    /// "Not now" (condition 5): nothing is called; a mark on the phone keeps these groups off the card for this trip. The
    /// group page box and the sharing sheet still offer sharing.
    func notNow(_ ids: [String]) {
        let at = Date().timeIntervalSince1970
        for id in ids { UserDefaults.standard.set(at, forKey: "live.notnow." + id) }
    }

    /// The sharing sheet's switch (GL27) for one group: pause or resume there; a group never agreed opens its card instead
    /// (the caller does that; never a silent consent).
    func setPaused(_ groupId: String, _ p: Bool) async throws {
        _ = try await server.pause(groupId, paused: p)
        if p, activeGroups.count <= 1 { stopEvent("paused") } else if !p { Telemetry.shared.event("loc_share_start", ["groups_count": max(1, activeGroups.count + 1)]) }
        await refresh()
    }

    /// The pill's one pause for every group (GL3); resume skips shares whose consent ended (the server's rule).
    func setPaused(_ p: Bool) async throws {
        _ = try await server.pause(nil, paused: p)
        if p { points = []; stopEvent("paused") } else { Telemetry.shared.event("loc_share_start", ["groups_count": max(1, mine.count)]) }
        await refresh()
    }

    /// "Hide from each other" (GL14): both ways, every group, enforced by the server.
    func block(_ userId: String) async throws {
        try await server.block(userId)
        points.removeAll { $0.userId == userId }
        await refresh()
    }

    func dismissLine() { if case .joined = line { line = .none } }

    private func stopEvent(_ reason: String) { Telemetry.shared.event("loc_share_stop", ["reason": reason]) }

    // MARK: the gate, the reading loop and the sender

    private func gateChanged() {
        let g = gate
        location?.setSharing(g.open)
        if g.open {
            if poll == nil { poll = Task { await loop() } }
        } else {
            poll?.cancel(); poll = nil
            if !g.active { myFix = nil }
            let s = sender
            Task { await s.reset() }
        }
    }

    private func loop() async {
        while !Task.isCancelled {
            let g = gate
            if let p = await sender.read(gate: g) {
                points = p
                if line == .offline { line = .none }
            } else if g.open {
                if line == .none { line = .offline }
            }
            now = Date()
            try? await Task.sleep(for: .seconds(LiveShare.pollS))
        }
    }

    private func feed(lat: Double, lon: Double, acc: Double) {
        let g = gate
        guard g.open else { return }
        myFix = (lat, lon)
        let s = sender
        Task {
            let o = await s.offer(lat: lat, lon: lon, acc: acc, now: Date(), gate: g)
            switch o {
            case .skipped(.outside_area): line = .outside
            case .offline: if line == .none { line = .offline }
            case .sent: if line == .outside || line == .offline { line = .none }
            case .stop: await refresh()
            default: break
            }
        }
    }

    private func updatePermLine() {
        guard let w = location, hasPill else { return }
        switch w.permission {
        case .denied, .restricted: line = .noPerm
        default: if line == .noPerm { line = .none }
        }
    }

    // MARK: "not now" and declines, remembered on the phone per group (seconds since 1970)

    nonisolated static func marks(_ groupId: String) -> LiveAsk.Marks {
        let d = UserDefaults.standard
        func at(_ k: String) -> Date? { d.object(forKey: k) == nil ? nil : Date(timeIntervalSince1970: d.double(forKey: k)) }
        return LiveAsk.Marks(notNow: at("live.notnow." + groupId), declined: at("live.declined." + groupId))
    }

    static func clearMarks(_ groupId: String) {
        UserDefaults.standard.removeObject(forKey: "live.notnow." + groupId)
        UserDefaults.standard.removeObject(forKey: "live.declined." + groupId)
    }

    // MARK: QA

    /// The screenshots: fill from the stand-in at once, as if the map with the pill were on screen.
    func qaPrime() async {
        await refresh()
        if let p = try? await server.points() { points = p }
        if let s = UserDefaults.standard.string(forKey: "qa.live"), s.contains("joined"), let g = groups.first, let m = g.members.last(where: { !$0.me }) {
            line = .joined(m.userId, m.name)
        }
        if UserDefaults.standard.string(forKey: "qa.live")?.contains("noperm") == true { line = .noPerm }
        if UserDefaults.standard.string(forKey: "qa.live")?.contains("outside") == true { line = .outside }
        if UserDefaults.standard.string(forKey: "qa.live")?.contains("over") == true { notice = S.appLocTripOver }
        now = Date()
        if let me = points.first(where: { $0.userId == meId }) { myFix = (me.lat, me.lon) }
    }
}

/// The shell's hooks for group live location, apart from its long modifier chain: the first read, and the foreground only
/// (no-go 3): the gate closes at once when the app leaves, and the shares are read again on return.
struct LiveLocLife: ViewModifier {
    let live: LiveLoc
    let phase: ScenePhase
    private var qa: Bool { UserDefaults.standard.string(forKey: "qa.live") != nil }

    func body(content: Content) -> some View {
        content
            .task { if qa { await live.qaPrime() } else { await live.refresh() } }
            .onChange(of: phase, initial: true) { _, p in
                live.foreground = p == .active
                if p == .active, !qa { Task { await live.refresh() } }
            }
    }
}
