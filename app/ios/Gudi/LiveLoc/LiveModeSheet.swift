import SwiftUI
import GudiData
import GudiDomain

/// The group on the mountain (GL7 to GL10, GL14, GL15): the meetup mode's pattern. A tap on the pill opens it over the live mountain.
/// The head `גודאורי 2027 · 4 על ההר` with X; with two groups, a chip per group (one group on the map at a time, GL9); the list by
/// distance (`ליד Kudebi · עכשיו`, `1.6 ק״מ`), a stale member grey with `המיקום לא התעדכן · לפני 4 דק׳`; one quiet line for those not
/// on the map (no names). A tap on a row (or a circle) opens the person's card: `שנינו על המפה`, `מפגש כאן` (the existing meetup flow
/// at their nearest station) and the three dots: hide from each other (two taps), report (an email, never a position).
struct LiveModeSheet: View {
    @Bindable var live: LiveLoc
    var chosen: String?
    let onChoose: (String?) -> Void
    let onBoth: () -> Void
    let onMeet: (String) -> Void
    let onClose: () -> Void
    /// The sharing sheet (`GL27`), from one row at the top (two groups or more).
    var onShares: () -> Void = {}
    @Environment(\.gudi) private var g
    @Environment(\.openURL) private var openURL
    @State private var menu = false
    @State private var report = false
    @State private var hideArmed = false
    @State private var reason = 0
    @State private var alsoHide = true

    private var groupId: String? { live.modeGroup ?? live.activeGroups.first ?? live.groups.first?.id }
    private var group: TripGroup? { groupId.flatMap { id in live.groups.first { $0.id == id } } }

    /// The people of the group shown, nearest first (by distance from me; without my reading, by name).
    private var rows: [LiveLoc.Person] {
        let ps = live.people.filter { $0.group == groupId }
        guard let me = live.myFix else { return ps.sorted { $0.name < $1.name } }
        return ps.sorted { LiveShare.metres(me.lat, me.lon, $0.point.lat, $0.point.lon) < LiveShare.metres(me.lat, me.lon, $1.point.lat, $1.point.lon) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            head
            if live.groups.count >= 2 && chosen == nil {
                Button(action: onShares) {
                    HStack(spacing: 6) {
                        GudiText(S.appLocSheetSub(n: String(live.activeGroups.count), m: String(live.groups.count)), 12.5, 400).foregroundStyle(g.ink2)
                        GudiText(S.appLocChange, 12.5, 700).foregroundStyle(g.acc)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 16).frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            if live.groups.filter({ live.mine[$0.id]?.state(Date()) == .active }).count > 1 { groupChips }
            if let id = chosen, let p = live.people.first(where: { $0.id == id }) {
                card(p)
            } else {
                list
            }
        }
        .background(g.surf)
        .confirmationDialog("", isPresented: $menu, titleVisibility: .hidden) {
            if let id = chosen, let p = live.people.first(where: { $0.id == id }) {
                Button(S.appLocHide(name: p.name), role: .destructive) { hideArmed = true }
                Button(S.appLocReport(name: p.name)) { report = true }
                Button(S.commonClose, role: .cancel) {}
            }
        }
    }

    // MARK: head

    private var head: some View {
        let n = rows.count + 1
        return HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                GudiText(S.appLocModeTitle, 17, 700).foregroundStyle(g.ink).lineLimit(1).accessibilityAddTraits(.isHeader)
                if let gr = group {
                    GudiText(S.appLocModeBar(group: "\u{2068}\(gr.name)\u{2069}", n: String(n)), 13, 500).foregroundStyle(g.ink2).lineLimit(1)
                }
            }
            Spacer(minLength: 0)
            Button(action: onClose) { Image(systemName: "xmark").font(.system(size: 15, weight: .bold)).foregroundStyle(g.ink).frame(width: 44, height: 44) }
                .buttonStyle(.plain).accessibilityLabel(S.commonClose)
        }
        .padding(.leading, 16).padding(.trailing, 6).padding(.top, 10)
    }

    private var groupChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(live.groups.filter { live.mine[$0.id]?.state(Date()) == .active }) { gr in
                    let on = gr.id == groupId
                    Button { Fx.shared.select(); live.modeGroup = gr.id; onChoose(nil) } label: {
                        GudiText(gr.name, 13, on ? 700 : 500).foregroundStyle(on ? g.onInk : g.ink).padding(.horizontal, 12).frame(minHeight: 36)
                            .background(Capsule().fill(on ? g.ink : g.surf)).overlay(Capsule().stroke(on ? .clear : g.line, lineWidth: 1))
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            .padding(.horizontal, 16)
        }
    }

    // MARK: the list

    private var list: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(rows) { p in
                    Button { Fx.shared.tick(0.3); onChoose(p.id) } label: { row(p) }.buttonStyle(.plain)
                    PeopleDivider()
                }
                let quiet = quietCount
                if quiet > 0 {
                    GudiText(S.appLocQuiet(count: quiet), 13, 400).foregroundStyle(g.ink2).padding(.top, 12)
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
        }
    }

    /// Members of the group not on the map (a count only, never names).
    private var quietCount: Int {
        guard let gr = group else { return 0 }
        let on = Set(rows.map(\.id))
        return gr.members.filter { !$0.me && !on.contains($0.userId) && !live.blocked.contains($0.userId) }.count
    }

    private func row(_ p: LiveLoc.Person) -> some View {
        let age = live.age(p.point)
        let stale = age > LiveShare.staleS
        let sub = stale ? [S.appLocStale, LiveText.ago(age)].joined(separator: " · ")
                        : [LiveText.place(p.point), LiveText.ago(age)].compactMap { $0 }.joined(separator: " · ")
        return HStack(spacing: 12) {
            PersonCircle(userId: p.id, name: p.name, size: 36).opacity(stale ? 0.5 : 1)
            VStack(alignment: .leading, spacing: 2) {
                GudiText(p.name, 15.5, 500).foregroundStyle(stale ? g.ink2 : g.ink)
                GudiText(sub, 12.5, 400).foregroundStyle(g.ink2)
            }
            Spacer(minLength: 0)
            if let d = LiveText.distance(live, p.point) { GudiText(d, 14, 700).foregroundStyle(stale ? g.ink2 : g.ink) }
        }
        .frame(minHeight: 54).contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(stale ? [p.name, S.appLocStale, LiveText.ago(age)].joined(separator: ", ")
                            : S.appLocMemberA11y(name: p.name, where: LiveText.place(p.point) ?? "", ago: LiveText.ago(age), dist: LiveText.distance(live, p.point) ?? ""))
        .accessibilityAddTraits(.isButton)
    }

    // MARK: the person's card

    @ViewBuilder private func card(_ p: LiveLoc.Person) -> some View {
        let age = live.age(p.point)
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                PersonCircle(userId: p.id, name: p.name, size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    GudiText(p.name, 19, 700).foregroundStyle(g.ink)
                    GudiText(age > LiveShare.staleS ? S.appLocStale : (LiveText.place(p.point) ?? S.appLocNow), 13, 400).foregroundStyle(g.ink2)
                }
                Spacer(minLength: 0)
                Button { Fx.shared.tick(0.3); menu = true } label: {
                    Image(systemName: "ellipsis").font(.system(size: 17, weight: .bold)).foregroundStyle(g.ink).frame(width: 44, height: 44)
                }
                .buttonStyle(.plain).accessibilityLabel(S.appLocReport(name: p.name))
            }
            HStack(alignment: .firstTextBaseline, spacing: 24) {
                if let d = LiveText.distance(live, p.point) { number(d, S.appLocFromYou) }
                number(LiveText.ago(age), S.appLocUpdated)
            }
            if hideArmed { hideConfirm(p) }
            HStack(spacing: 10) {
                big(S.appLocBoth, filled: false) { onBoth() }
                big(S.appLocMeetHere, filled: true) { if let s = nearestStation(p.point) { onMeet(s) } }
            }
            Button { onChoose(nil) } label: { Image(systemName: "chevron.backward").font(.system(size: 15, weight: .bold)).foregroundStyle(g.ink2).frame(width: 44, height: 44) }
                .buttonStyle(.plain).accessibilityLabel(S.appGBack)
        }
        .padding(.horizontal, 16).padding(.top, 10).padding(.bottom, 16)
        .sheet(isPresented: $report) { reportSheet(p).presentationDetents([.medium, .large]) }
    }

    private func number(_ v: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            GudiText(v, 26, 300).foregroundStyle(g.ink)
            GudiText(label, 12, 500).foregroundStyle(g.ink2)
        }
        .accessibilityElement(children: .combine)
    }

    private func big(_ t: String, filled: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            GudiText(t, 15, 700).foregroundStyle(filled ? g.onAcc : g.ink).frame(maxWidth: .infinity, minHeight: 46)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(filled ? g.acc : g.surf))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(filled ? .clear : g.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    /// `RedConfirm`: the first tap arms, the second hides both ways in every group.
    private func hideConfirm(_ p: LiveLoc.Person) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            GudiText(S.appLocHideSub, 13, 400).foregroundStyle(g.ink2)
            Button {
                Fx.shared.tick(0.6)
                Task { try? await live.block(p.id); hideArmed = false; onChoose(nil) }
            } label: {
                GudiText(S.appLocHideConfirm, 15, 700).foregroundStyle(g.onRed).frame(maxWidth: .infinity, minHeight: 46)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(g.red))
            }
            .buttonStyle(.plain)
        }
    }

    /// The meetup flow's station id at the member's nearest station (`<lift id>b` or `<lift id>t`).
    private func nearestStation(_ p: LivePoint) -> String? {
        let st = LiveText.stations.min { LiveShare.metres(p.lat, p.lon, $0.lat, $0.lon) < LiveShare.metres(p.lat, p.lon, $1.lat, $1.lon) }
        guard let e = st?.ends.first else { return nil }
        return e.liftId + (e.bottom ? "b" : "t")
    }

    // MARK: report (GL15)

    private func reportSheet(_ p: LiveLoc.Person) -> some View {
        let reasons = [S.appLocRHarass, S.appLocRUnknown, S.appLocROther]
        return VStack(alignment: .leading, spacing: 12) {
            GudiText(S.appLocReport(name: p.name), 19, 700).foregroundStyle(g.ink).padding(.top, 20)
            GudiText(S.appLocReportTitle, 14, 700).foregroundStyle(g.ink2)
            ForEach(reasons.indices, id: \.self) { i in
                Button { Fx.shared.select(); reason = i } label: {
                    HStack {
                        Image(systemName: reason == i ? "largecircle.fill.circle" : "circle").foregroundStyle(reason == i ? g.acc : g.ink2)
                        GudiText(reasons[i], 15, 500).foregroundStyle(g.ink)
                        Spacer(minLength: 0)
                    }
                    .frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain).accessibilityAddTraits(reason == i ? .isSelected : [])
            }
            Toggle(isOn: $alsoHide) { GudiText(S.appLocReportHide, 15, 500).foregroundStyle(g.ink) }.tint(g.acc).frame(minHeight: 44)
            GudiText(S.appLocReportSub(name: p.name), 12.5, 400).foregroundStyle(g.ink2)
            Button {
                if let u = Self.mail(name: p.name, group: group?.name ?? "", reason: reasons[reason]) { openURL(u) }
                if alsoHide { Task { try? await live.block(p.id) } }
                report = false; onChoose(nil)
            } label: {
                GudiText(S.appLocReportSend, 16, 700).foregroundStyle(g.onRed).frame(maxWidth: .infinity, minHeight: 50)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(g.red))
            }
            .buttonStyle(.plain)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .background(g.surf)
    }

    /// The email to the support address: the name, the group and the reason, never a position (M-14 section 4).
    static func mail(name: String, group: String, reason: String) -> URL? {
        var c = URLComponents()
        c.scheme = "mailto"
        c.path = "pinisagent@gmail.com"
        c.queryItems = [URLQueryItem(name: "subject", value: S.appLocReportMailSubject),
                        URLQueryItem(name: "body", value: "\(name)\n\(group)\n\(reason)")]
        return c.url
    }
}
