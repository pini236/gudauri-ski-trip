import SwiftUI
import GudiData
import GudiDomain

/// The group as a sheet over the mountain (R03 to R06): the head with the invite button, four tabs, the offline and
/// waiting lines, and one pane per tab. The data, the offline copy and the live updates are today's (`GroupWatch`);
/// only the look is the redesign's. While the first read is on the way the sheet shows skeleton rows, never "no group".
/// Not wired into the shell yet (the shell owner does that); reachable by the QA route `people`.
struct GroupSheet: View {
    let groupId: String
    var initialTab: GroupTab? = nil
    var onInvite: () -> Void = {}
    var onClose: () -> Void = {}
    /// Group live location (GL1, GL12): the card for this group, and the group on the mountain.
    var onLiveCard: () -> Void = {}
    var onLiveOpen: () -> Void = {}
    var onLiveShares: () -> Void = {}

    @Environment(AppModel.self) private var model
    @Environment(\.ski) private var ski
    @State private var shown = Shown(group: nil)
    @State private var watch: GroupWatch?
    @State private var tab: GroupTab = .meetups
    @State private var picked = false
    @State private var r = GRunner()
    @State private var sheet: PaneSheet?
    @State private var forMember: String?
    private var api: GroupAPI { GroupService.shared.api }

    enum PaneSheet: String, Identifiable { case same, fill, edit; var id: String { rawValue } }

    var body: some View {
        let night = ski.colors.dark
        let g = GudiColors(night: night)
        VStack(alignment: .leading, spacing: 0) {
            head(g)
            if shown.group != nil, !GroupService.shared.fake || UserDefaults.standard.string(forKey: "qa.live") != nil {
                LiveGroupBox(groupId: groupId, onCard: onLiveCard, onOpen: onLiveOpen, onShares: onLiveShares)
            }
            tabs(g)
            notices(g)
            ScrollView {
                VStack(alignment: .leading, spacing: 12) { pane(g) }.padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 24)
            }
            // PU1: the push ask, once, right after an admin's first decision (closing it counts as "not now")
            .sheet(isPresented: Binding(get: { PushCenter.shared.asking }, set: { if !$0, PushCenter.shared.asking { PushCenter.shared.notNow() } })) {
                PushAskSheet().environment(\.ski, ski).gudiColors(night: night).presentationDetents([.medium, .large])
            }
        }
        .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(g.paper).ignoresSafeArea(edges: .bottom))
        .gudiColors(night: night)
        .gesture(DragGesture(minimumDistance: 30).onEnded { v in
            // a sideways swipe on the content moves between tabs; the start side is the first tab
            guard abs(v.translation.width) > abs(v.translation.height) * 1.5 else { return }
            let all = GroupTab.allCases, i = all.firstIndex(of: tab)!
            let rtl = ski.type.lang.rtl
            let forward = (v.translation.width < 0) != rtl
            let j = forward ? i + 1 : i - 1
            if all.indices.contains(j) { pick(all[j]) }
        })
        .task(id: groupId) {
            let w = api.watch(groupId)
            watch = w
            shown = w.now
            await w.open()
            for await s in w.states() {
                shown = s
                if let g = s.group {
                    GroupService.shared.meetupsSeen(g, runs: model.runs)
                    PushCenter.shared.seen(groupId: g.id, admin: g.admin, requests: g.requests.count)
                    Task { await LiveLoc.shared.refresh() }
                    if !picked {
                        // push (PU00 question 2, approved): a group with requests waiting opens on Members for its admin
                        let usual = PeopleRules.openingTab(start: g.startsOn, end: g.endsOn, today: Day.gOf(Date()))
                        let opening = PushCenter.shared.ringGroup == g.id ? "members" : PushRules.openingTab(usual: usual, admin: g.admin, pending: g.requests.count)
                        tab = initialTab ?? GroupTab(rawValue: opening) ?? .meetups; picked = true
                    }
                }
            }
        }
        .onDisappear { let w = watch; Task { await w?.close() } }
        .sheet(item: $sheet) { s in
            Group {
                switch s {
                case .same, .fill: if let g = shown.group { FlightPickSheet(g: g, fill: s == .fill, forMember: forMember, watch: watch) }
                case .edit: if let g = shown.group { EditGroupSheet(g: g, watch: watch) }
                }
            }
            .environment(\.ski, ski).environment(model).presentationDetents([.medium, .large])
        }
    }

    private func pick(_ t: GroupTab) { guard t != tab else { return }; Fx.shared.select(); tab = t }

    // MARK: head and tabs

    private func head(_ g: GudiColors) -> some View {
        let grp = shown.group
        return HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                if let grp {
                    Button { if grp.admin { sheet = .edit } } label: { GudiText(grp.name, 21, 700).foregroundStyle(g.ink).multilineTextAlignment(.leading) }
                        .buttonStyle(.plain).disabled(!grp.admin)
                    GudiText([S.appGMembers(count: grp.members.count), dates(grp)].compactMap { $0 }.joined(separator: " · "), 12.5, 400).foregroundStyle(g.ink2)
                } else {
                    SkeletonBar(width: 160, height: 21); SkeletonBar(width: 110, height: 12).padding(.top, 4)
                }
            }
            Spacer(minLength: 0)
            Button(action: onInvite) {
                HStack(spacing: 4) { Image(systemName: "plus").font(.system(size: 14, weight: .bold)); GudiText(S.appGInviteShort, 14, 700) }
                    .foregroundStyle(g.acc).frame(minHeight: 44)
            }
            .buttonStyle(.plain).disabled(grp == nil).accessibilityLabel(S.appGInviteTitle)
        }
        .padding(.horizontal, 16).padding(.top, 18).padding(.bottom, 6)
    }

    private func dates(_ grp: TripGroup) -> String? {
        guard let a = grp.startsOn, let b = grp.endsOn else { return nil }
        return "\u{2066}\(dayRange(a...max(a, b))).\(b.year)\u{2069}"
    }

    private func tabs(_ g: GudiColors) -> some View {
        let names: [GroupTab: String] = [.flights: S.appGTabFlights, .meetups: S.appGTabMeetups, .scores: S.groupTabScores, .members: S.appGTabMembers]
        return HStack(spacing: 4) {
            ForEach(GroupTab.allCases, id: \.self) { t in
                let on = t == tab
                // PU5: the Members tab carries the count of requests waiting, for an admin (after the label in reading order)
                let waiting = t == .members && shown.group?.admin == true ? shown.group?.requests.count ?? 0 : 0
                Button { pick(t) } label: {
                    HStack(spacing: 4) {
                        GudiText(names[t]!, 13.5, on ? 700 : 500).lineLimit(1).minimumScaleFactor(0.7)
                        if waiting > 0 { PushCount(n: waiting, ring: on ? g.ink : g.paper) }
                    }
                    .padding(.horizontal, 6)
                    .foregroundStyle(on ? g.onInk : g.ink).frame(maxWidth: .infinity, minHeight: 44)
                    .background(Capsule().fill(on ? g.ink : Color.clear))
                }
                .buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : [])
                .accessibilityLabel(waiting > 0 ? S.appPushTabA11y(count: waiting) : names[t]!)
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 4)
    }

    /// Under the tabs, one line at a time: no signal, changes waiting, a refusal until closed.
    @ViewBuilder private func notices(_ g: GudiColors) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            if shown.group != nil, shown.offline { GudiText(S.appGOffline(time: savedAt(shown.readAt)), 12.5, 400).foregroundStyle(g.ink2) }
            if shown.waiting { GudiText(S.appGWaiting, 12.5, 400).foregroundStyle(g.ink2) }
            if let code = shown.refused {
                HStack {
                    GudiText(S.appGRefused(reason: errorText(code)), 13, 700).foregroundStyle(g.red)
                    Spacer()
                    Button { Task { await watch?.clearRefused() } } label: { Image(systemName: "xmark").foregroundStyle(g.ink).frame(width: 44, height: 44) }
                        .accessibilityLabel(S.commonClose)
                }
            }
        }
        .padding(.horizontal, 16)
    }

    private func savedAt(_ ms: Int64?) -> String {
        guard let ms else { return "—" }
        let d = Date(timeIntervalSince1970: TimeInterval(ms) / 1000)
        let f = DateFormatter()
        f.dateFormat = Calendar.current.isDateInToday(d) ? "HH:mm" : "d.M HH:mm"
        return f.string(from: d)
    }

    // MARK: panes

    @ViewBuilder private func pane(_ g: GudiColors) -> some View {
        if let grp = shown.group {
            if shown.gone { GudiText(S.appGGone, 15, 500).foregroundStyle(g.ink2) }
            switch tab {
            case .meetups:
                MeetupsPane(g: grp, onOpen: { m in model.go(.meet(station: Meet.card(m.station, atMs: Int64(m.at.timeIntervalSince1970 * 1000)))) },
                            onNew: { model.go(.meet()) },
                            onDelete: { m in r.run { try await api.removeMeetup(grp.id, meetupId: m.id); await watch?.refresh() } })
            case .flights:
                FlightsPane(g: grp, myTrip: model.trip, onSame: { sheet = .same },
                            onSameAs: { tid in r.run { model.trip = try await api.sameFlight(grp.id, tripId: tid); await watch?.refresh() } },
                            onShowMine: { r.run { try await api.showMyTrip(grp.id, myName: grp.me?.name ?? "", trip: model.trip); await watch?.refresh() } },
                            onFillFor: { id in forMember = id; sheet = .fill })
            case .scores:
                ScoresPane(g: grp)
            case .members:
                MembersPane(g: grp, r: r, reload: { await watch?.refresh() }, onEdit: { sheet = .edit }, onLeft: { model.fromHome(nil) },
                            onFill: { m in forMember = m.userId; sheet = .fill })
            }
            GErrorLine(runner: r)
        } else if shown.gone {
            GudiText(S.appGGone, 15, 500).foregroundStyle(g.ink2)
            Button { model.fromHome(nil) } label: { GudiText(S.navHome, 14.5, 700).foregroundStyle(g.acc).frame(minHeight: 44) }
        } else if shown.offline {
            GudiText(S.appGOfflineNever, 14, 400).foregroundStyle(g.ink2)
        } else {
            // the first read: rows of the real size, so nothing jumps when the group arrives
            ForEach(0..<4, id: \.self) { _ in
                HStack(spacing: 12) { Circle().fill(g.line).frame(width: 36, height: 36); VStack(alignment: .leading, spacing: 6) { SkeletonBar(width: 150, height: 14); SkeletonBar(width: 90, height: 11) } }
                    .frame(minHeight: 54)
            }
        }
    }
}
