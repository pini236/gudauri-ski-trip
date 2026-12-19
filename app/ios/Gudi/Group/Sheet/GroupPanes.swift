import SwiftUI
import UIKit
import GudiDomain

// The four panes of the group sheet (R03 to R06). Behaviour is the old page's (reminders, swipe to delete, the same
// flight, approvals, two taps for red actions); the look is the redesign's.

// MARK: - Meetups (R03)

struct MeetupsPane: View {
    let g: TripGroup
    let onOpen: (GroupMeetup) -> Void
    let onNew: () -> Void
    let onDelete: (GroupMeetup) -> Void
    @Environment(AppModel.self) private var model
    @Environment(\.gudi) private var c
    @Environment(\.ski) private var ski
    @State private var flips = 0
    @State private var armed: String?
    @State private var notifOff = false

    private static let gudauri = TimeZone(secondsFromGMT: 4 * 3600)!
    private func remindOn(_ id: String) -> Bool { _ = flips; return Reminders.isOn(id) }

    var body: some View {
        var cal = Calendar(identifier: .gregorian); cal.timeZone = Self.gudauri
        let now = Date()
        let list = PeopleRules.upcoming(g.meetups, now: now)
        let next = list.first { $0.at > now }
        let rest = list.filter { $0.id != next?.id }
        return VStack(alignment: .leading, spacing: 12) {
            if list.isEmpty { GudiText(S.appGNoMeetups, 14, 400).foregroundStyle(c.ink2) }
            if let next { nextBox(next, now: now, cal: cal) }
            if !rest.isEmpty {
                VStack(spacing: 0) { ForEach(rest) { m in row(m, now: now, cal: cal); if m.id != rest.last?.id { PeopleDivider() } } }
            }
            Button(action: onNew) { GudiText(S.appGNewMeetup, 16, 600).frame(maxWidth: .infinity) }.buttonStyle(GudiButtonStyle(kind: .primary))
            GudiText(S.appGMeetupsOffline, 12.5, 400).foregroundStyle(c.ink2)
        }
        .task(id: armed) { if armed != nil { try? await Task.sleep(for: .seconds(4)); armed = nil } }
        .task { notifOff = await ReminderPermission.isOff() }
    }

    private func hhmm(_ m: GroupMeetup, _ cal: Calendar) -> String {
        let t = cal.dateComponents([.hour, .minute], from: m.at)
        return String(format: "%02d:%02d", t.hour!, t.minute!)
    }

    private func nextBox(_ m: GroupMeetup, now: Date, cal: Calendar) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                GudiText(S.appGrpNextMeetup, 12.5, 700).foregroundStyle(c.ink2)
                Spacer()
                GudiText(S.appGIn(time: inWords(m.at.timeIntervalSince(now))), 14, 700).foregroundStyle(c.acc)
            }
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                GudiNumber(hhmm(m, cal), 40).environment(\.layoutDirection, .leftToRight)
                GudiText(stationName(m.station), 17, 700).foregroundStyle(c.ink)
            }
            if let by = m.byName { GudiText(S.appGSetBy(name: "\u{2068}\(by)\u{2069}"), 12.5, 400).foregroundStyle(c.ink2) }
            if let n = m.note { GudiText(n, 12.5, 400).foregroundStyle(c.ink2) }
            if m.at.timeIntervalSince(now) > Double(MeetReminders.beforeMin * 60) {
                let on = remindOn(m.id)
                Button { toggle(m, on) } label: {
                    HStack(spacing: 8) {
                        Image(systemName: on ? "bell.fill" : "bell").foregroundStyle(on ? c.acc : c.ink2).accessibilityHidden(true)
                        GudiText(S.appGRemind, 14, 500).foregroundStyle(c.ink)
                        Spacer()
                        Toggle("", isOn: .constant(on)).labelsHidden().allowsHitTesting(false).tint(c.acc)
                    }
                    .frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(S.appGRemind).accessibilityValue(on ? S.appOn : S.appOff).accessibilityAddTraits(.isToggle)
                if on && notifOff { NotifOffRow() }
            }
        }
        .padding(16)
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(c.line, lineWidth: 1))
        .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .onTapGesture { onOpen(m) }
        .accessibilityAddTraits(.isButton)
    }

    private func row(_ m: GroupMeetup, now: Date, cal: Calendar) -> some View {
        let parts = cal.dateComponents([.year, .month, .day], from: m.at)
        let day = Day(parts.year!, parts.month!, parts.day!)!
        let today = Day.gOf(now)
        let when = day == today ? S.appGrpToday : day.epochDay == today.epochDay + 1 ? S.appGrpTomorrow : shortDate(day)
        return HStack(spacing: 0) {
            Button { onOpen(m) } label: {
                VStack(alignment: .leading, spacing: 2) {
                    GudiText(stationName(m.station), 15.5, 700).foregroundStyle(c.ink).lineLimit(2).multilineTextAlignment(.leading)
                    GudiText("\(when) \u{00B7} \(hhmm(m, cal))", 13.5, 500).foregroundStyle(c.ink2).environment(\.layoutDirection, .leftToRight)
                    if let by = m.byName { GudiText(S.appGSetBy(name: "\u{2068}\(by)\u{2069}"), 12.5, 400).foregroundStyle(c.ink2) }
                }
                .frame(maxWidth: .infinity, minHeight: 54, alignment: .leading).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            BellButton(on: remindOn(m.id), label: S.appGRemind) { toggle(m, remindOn(m.id)) }
            // delete: the red word after a first tap (the same two taps as the other red actions); VoiceOver gets an action too
            Button { if armed == m.id { armed = nil; onDelete(m) } else { armed = m.id; Fx.shared.tick() } } label: {
                if armed == m.id { GudiText(S.tripDeleteConfirm, 12, 700).foregroundStyle(c.red).padding(.horizontal, 6).frame(minHeight: 44) }
                else { Image(systemName: "trash").foregroundStyle(c.ink2).frame(width: 44, height: 44) }
            }
            .buttonStyle(.plain).accessibilityLabel(S.appGMeetupDelete)
        }
        // the swipe to the end side shows the same red word (swipe-to-delete is kept)
        .gesture(DragGesture(minimumDistance: 24).onEnded { v in
            let toEnd = ski.type.lang.rtl ? v.translation.width > 60 : v.translation.width < -60
            if toEnd, abs(v.translation.height) < 30 { armed = m.id; Fx.shared.tick() }
        })
    }

    private func toggle(_ m: GroupMeetup, _ on: Bool) {
        Reminders.set(m.id, on: !on); flips += 1; Fx.shared.tick(); GroupService.shared.remindersChanged()
    }

    private func stationName(_ id: String) -> String {
        let top = id.hasSuffix("t")
        guard let lift = model.runs?.lifts.first(where: { $0.id == String(id.dropLast()) }) else { return id }
        let n = "\u{2068}\(lift.name)\u{2069}"
        return top ? S.meetWhereTopStation(lifts: n) : S.meetWhereBottomStation(lifts: n)
    }

    private func inWords(_ seconds: TimeInterval) -> String {
        let m = max(1, Int(seconds / 60))
        let f = DateComponentsFormatter(); f.unitsStyle = .full
        var cal = Calendar.current; cal.locale = Locale(identifier: ski.type.lang.rawValue); f.calendar = cal
        if m < 60 { f.allowedUnits = [.minute]; return f.string(from: TimeInterval(m * 60)) ?? "" }
        if m < 24 * 60 { f.allowedUnits = [.hour, .minute]; return f.string(from: TimeInterval(m * 60)) ?? "" }
        f.allowedUnits = [.day]
        return f.string(from: TimeInterval(((m + 24 * 60 - 1) / (24 * 60)) * 86400)) ?? ""
    }
}

// MARK: - Flights (R04)

struct FlightsPane: View {
    let g: TripGroup
    let myTrip: Trip?
    let onSame: () -> Void
    let onSameAs: (String) -> Void
    let onShowMine: () -> Void
    let onFillFor: (String) -> Void
    @Environment(\.gudi) private var c
    @State private var ret = false
    @State private var open: GFlightKey?

    var body: some View {
        var legs: [GFlightKey: [(Leg, Member)]] = [:]
        for m in g.members {
            guard let t = m.trip else { continue }
            legs[GFlightKey.of(t.out, ret: false), default: []].append((t.out, m))
            if let r = t.ret { legs[GFlightKey.of(r, ret: true), default: []].append((r, m)) }
        }
        func dep(_ k: GFlightKey) -> Int { legs[k]?.first?.0.departs?.minutes ?? 9999 }
        let keys = legs.keys.filter { $0.ret == ret }.sorted { $0.date != $1.date ? $0.date < $1.date : dep($0) < dep($1) }
        let me = g.me
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                pill(S.appPassOut, !ret) { ret = false }
                pill(S.appPassRet, ret) { ret = true }
                Spacer()
                if let k = keys.first { GudiText(shortDate(k.date), 12.5, 400).foregroundStyle(c.ink2) }
            }
            if me != nil, me?.trip == nil {
                if myTrip != nil {
                    Button(action: onShowMine) { GudiText(S.appGShowMine, 15, 600).frame(maxWidth: .infinity) }.buttonStyle(GudiButtonStyle(kind: .secondary))
                } else if g.members.contains(where: { $0.trip != nil }) {
                    Button(action: onSame) { GudiText(S.groupAddMyTrip, 15, 600).frame(maxWidth: .infinity) }.buttonStyle(GudiButtonStyle(kind: .secondary))
                }
            }
            if keys.isEmpty { GudiText(S.groupNoFlights, 14, 400).foregroundStyle(c.ink2) }
            ForEach(keys, id: \.self) { key in card(key, legs[key]!) }
            ForEach(g.members.filter { $0.trip == nil }) { m in
                PeopleRow(title: m.name + (m.me ? " " + S.appGMeSuffix : ""), sub: S.groupNoFlight, lead: { PersonCircle(userId: m.userId, name: m.name) }) {
                    if !m.me && g.admin {
                        Button { onFillFor(m.userId) } label: { GudiText(S.appGFillFor, 14.5, 700).foregroundStyle(c.acc).frame(minHeight: 44) }.buttonStyle(.plain)
                    }
                }
            }
            GudiText(S.appGFlightsPrivate, 12.5, 400).foregroundStyle(c.ink2)
        }
    }

    private func pill(_ t: String, _ on: Bool, _ a: @escaping () -> Void) -> some View {
        Button { Fx.shared.select(); a() } label: {
            GudiText(t, 14, 700).foregroundStyle(on ? c.onInk : c.ink).padding(.horizontal, 16).frame(minHeight: 44)
                .background(Capsule().fill(on ? c.ink : Color.clear)).overlay(Capsule().stroke(on ? Color.clear : c.line, lineWidth: 1))
        }
        .buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : [])
    }

    /// The small flight card (`mp`): from at the start side, to at the end side, the plane facing on; the stub holds the circles.
    private func card(_ key: GFlightKey, _ rows: [(Leg, Member)]) -> some View {
        let leg = rows[0].0
        let mine = rows.contains { $0.1.me }
        let people = rows.map { (id: $0.1.userId, name: $0.1.name) }
        return VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    GudiNumber(leg.fromCode ?? leg.fromCity, 30)
                    Image(systemName: "airplane").foregroundStyle(c.acc).flipsForRightToLeftLayoutDirection(true).accessibilityHidden(true)
                    GudiNumber(leg.toCode ?? leg.toCity, 30)
                    Spacer()
                    VStack(alignment: .trailing, spacing: 0) {
                        GudiText(S.ticketFlight, 11.5, 400).foregroundStyle(c.ink2)
                        GudiText(leg.flight, 14, 700).foregroundStyle(c.ink).environment(\.layoutDirection, .leftToRight)
                    }
                }
                if let d = leg.departs { GudiText(leg.arrives.map { S.appGDepArr(dep: d.text, arr: $0.text) } ?? d.text, 12, 400).foregroundStyle(c.ink2) }
            }
            .padding(.horizontal, 14).padding(.top, 12).padding(.bottom, 10)
            Rectangle().fill(Color.clear).frame(height: 2)
                .overlay(Line().stroke(c.line, style: StrokeStyle(lineWidth: 2, dash: [6, 4])))
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    PersonStack(people: people, ring: c.paper)
                    GudiText(rows.count == 1 ? rows[0].1.name : S.appGrpOnFlightN(count: rows.count), 12.5, 500).foregroundStyle(c.ink2)
                    Spacer()
                    if mine { HStack(spacing: 4) { Image(systemName: "checkmark"); GudiText(S.groupYou, 12.5, 700) }.foregroundStyle(c.good) }
                    else if !key.ret, let tid = rows[0].1.tripId {
                        Button { onSameAs(tid) } label: { GudiText(S.appGSameFlight, 14, 700).foregroundStyle(c.acc).frame(minHeight: 44) }.buttonStyle(.plain)
                    }
                }
                if open == key { ForEach(rows.indices, id: \.self) { GudiText(rows[$0].1.name + (rows[$0].1.me ? " " + S.appGMeSuffix : ""), 13.5, 500).foregroundStyle(c.ink) } }
                if rows.contains(where: { $0.1.enteredByAdmin != nil }) {
                    GudiText(S.groupEnteredByAdmin, 12.5, 400).foregroundStyle(c.ink2)
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 6).frame(minHeight: 48)
        }
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(c.paper))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(c.line, lineWidth: 1))
        .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .onTapGesture { open = open == key ? nil : key }
        .accessibilityElement(children: .contain)
    }
}

private struct Line: Shape {
    func path(in r: CGRect) -> Path { var p = Path(); p.move(to: CGPoint(x: r.minX, y: r.midY)); p.addLine(to: CGPoint(x: r.maxX, y: r.midY)); return p }
}

// MARK: - Scores (R05)

struct ScoresPane: View {
    let g: TripGroup
    @Environment(\.gudi) private var c
    @State private var game = GroupService.games[0]
    @State private var rows: [GroupScore]?
    @State private var r = GRunner()

    private func name(_ k: String) -> String {
        switch k { case "descent": S.gamesDescentName; case "school": S.gamesSchoolName; case "fresh": S.gamesFreshName
        case "snowball": S.gamesSnowballName; default: S.gamesMergeName }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(GroupService.games, id: \.self) { k in
                        let on = k == game
                        Button { Fx.shared.select(); game = k } label: {
                            GudiText(name(k), 14, 700).foregroundStyle(on ? c.onInk : c.ink).padding(.horizontal, 14).frame(minHeight: 44)
                                .background(Capsule().fill(on ? c.ink : Color.clear)).overlay(Capsule().stroke(on ? Color.clear : c.line, lineWidth: 1))
                        }
                        .buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
            }
            if let list = rows {
                if list.isEmpty { GudiText(S.appGNoScores, 14, 400).foregroundStyle(c.ink2) }
                else {
                    let places = PeopleRules.places(list.map(\.best))
                    VStack(spacing: 0) {
                        ForEach(Array(list.enumerated()), id: \.offset) { i, s in
                            HStack(spacing: 12) {
                                GudiNumber("\(places[i])", 23).foregroundStyle(c.ink).frame(width: 30)
                                PersonCircle(userId: s.userId, name: s.name, size: 28)
                                GudiText(s.name + (s.me ? " " + S.appGMeSuffix : ""), 15.5, s.me ? 700 : 500).foregroundStyle(c.ink)
                                Spacer(minLength: 0)
                                GudiNumber(s.best.formatted(), 25).foregroundStyle(c.ink).environment(\.layoutDirection, .leftToRight)
                            }
                            .padding(.horizontal, 8).frame(minHeight: 54)
                            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(s.me ? c.acc.opacity(0.12) : Color.clear))
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
            } else if r.error != nil { GErrorLine(runner: r) } else {
                ForEach(0..<3, id: \.self) { _ in SkeletonBar(height: 44) }
            }
            GudiText(S.appGScoresNote, 12.5, 400).foregroundStyle(c.ink2)
        }
        .task(id: game) { rows = nil; r.run { rows = try await GroupService.shared.api.leaderboard(g.id, game: game) } }
    }
}

// MARK: - Members (R06)

struct MembersPane: View {
    let g: TripGroup
    let r: GRunner
    let reload: () async -> Void
    let onEdit: () -> Void
    let onLeft: () -> Void
    let onFill: (Member) -> Void
    @Environment(\.gudi) private var c
    @State private var armed: String?
    @State private var removing: Member?
    /// Push (PU5, PU14): the box's 1.2 s ring after a tapped alert, the requests I decided myself, and the line that another
    /// admin already handled one.
    @State private var ringOn = false
    @State private var decided: Set<String> = []
    @State private var handled = false
    @AccessibilityFocusState private var boxFocus: Bool
    @Environment(\.accessibilityReduceMotion) private var still
    private var api: GroupAPI { GroupService.shared.api }
    private var pushRow: PushRules.Row { PushCenter.shared.row(admin: g.admin) }

    private func decide(_ q: JoinRequest, approve: Bool) {
        decided.insert(q.id)
        r.run {
            try await api.decide(q.id, approve: approve)
            await reload()
            // PU1: once, right after the admin's first approve or decline
            await PushCenter.shared.afterDecision(admin: g.admin)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // for an admin the box also shows with no request: the push row alone (PU2, PU3), or "already handled" (PU14)
            if g.admin && (!g.requests.isEmpty || pushRow != .none || handled) {
                VStack(alignment: .leading, spacing: 12) {
                    GudiText(S.appGRequests, 12.5, 700).foregroundStyle(c.ink2)
                    if handled && g.requests.isEmpty { GudiText(S.appPushHandled, 14, 500).foregroundStyle(c.ink2) }
                    ForEach(g.requests) { q in
                        VStack(alignment: .leading, spacing: 10) {
                            PeopleRow(title: q.reclaim ? S.appGRequestReclaim(name: "\u{2068}\(q.name)\u{2069}") : S.appGRequestJoin(name: "\u{2068}\(q.name)\u{2069}"),
                                      sub: q.reclaim ? S.appGRequestReclaimSub : S.appGRequestJoinSub, lead: { PersonCircle(userId: q.userId, name: q.name) }) { EmptyView() }
                            HStack(spacing: 8) {
                                Button { decide(q, approve: true) } label: { GudiText(S.groupApprove, 15, 600).frame(maxWidth: .infinity) }
                                    .buttonStyle(GudiButtonStyle(kind: .primary))
                                Button { decide(q, approve: false) } label: { GudiText(S.appGReject, 15, 600).frame(maxWidth: .infinity) }
                                    .buttonStyle(GudiButtonStyle(kind: .secondary))
                            }
                        }
                    }
                    if pushRow != .none { PushRow(row: pushRow) }
                }
                .padding(16).overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(ringOn ? c.acc : c.line, lineWidth: ringOn ? 3 : 1))
                .accessibilityElement(children: .contain)
                .accessibilityFocused($boxFocus)
            }
            let onMapIds = Set(LiveLoc.shared.onMap(g.id).map(\.userId))
            VStack(spacing: 0) {
                ForEach(g.members) { m in
                    // round 3 (GL12, GL40): the role tag beside the name, the short key; on the map: a pin and the line
                    let on = onMapIds.contains(m.userId)
                    PeopleRow(title: "\u{2068}\(m.name)\u{2069}" + (m.me ? " " + S.appGMeSuffix : ""), sub: on ? S.appLocPeopleOnMap : sub(m),
                              tag: m.role == .admin ? S.groupAdmin : nil, subPin: on,
                              lead: { PersonCircle(userId: m.userId, name: m.name) }) {
                        if g.admin && !m.me { menu(m) }
                    }
                    PeopleDivider()
                }
            }
            if !g.members.contains(where: { $0.role == .admin }) && api.me()?.registered == true {
                Button { r.run { try await api.claimAdmin(g.id); await reload() } } label: { GudiText(S.groupClaimAdmin, 14.5, 700).foregroundStyle(c.acc).frame(minHeight: 44) }.buttonStyle(.plain)
            }
            VStack(alignment: .leading, spacing: 0) {
                if g.admin { action(S.appGNameDates, danger: false, onEdit) }
                action(armed == "leave" ? S.groupLeaveConfirm : S.appGLeave, danger: true) {
                    if armed == "leave" { r.run { try await api.leave(g.id); Telemetry.shared.event("group_leave"); onLeft() } } else { armed = "leave"; Fx.shared.tick() }
                }
                if g.admin {
                    action(armed == "delete" ? S.groupDeleteConfirm : S.appGDelete, danger: true) {
                        if armed == "delete" { r.run { try await api.deleteGroup(g.id); onLeft() } } else { armed = "delete"; Fx.shared.tick() }
                    }
                }
            }
        }
        .task(id: armed) { if armed != nil { try? await Task.sleep(for: .seconds(4)); armed = nil } }
        .task(id: g.id) {
            await PushCenter.shared.checkPermission()
            // PU5: opened from the alert: a 1.2 s accent ring round the box; Reduce Motion or VoiceOver: no ring, focus on the box
            guard PushCenter.shared.ringGroup == g.id else { return }
            PushCenter.shared.ringGroup = nil
            if g.requests.isEmpty { handled = true }
            if still || UIAccessibility.isVoiceOverRunning { boxFocus = true; return }
            ringOn = true
            try? await Task.sleep(for: .milliseconds(1200))
            withAnimation(.easeOut(duration: 0.2)) { ringOn = false }
        }
        .onChange(of: g.requests.map(\.id)) { old, new in
            // PU14: a request left the box that I did not decide (another admin, or the requester cancelled)
            let gone = Set(old).subtracting(new).subtracting(decided)
            if !gone.isEmpty && new.isEmpty { handled = true } else if !new.isEmpty { handled = false }
        }
        .confirmationDialog(removing.map { S.groupRemoveConfirm(name: $0.name) } ?? "", isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }), titleVisibility: .visible) {
            if let m = removing { Button(S.appGRemove, role: .destructive) { r.run { try await api.removeMember(g.id, userId: m.userId); await reload() } } }
        }
    }

    /// The flight line under a name ("הלוך 10.1 · GD 201"), or that there is none.
    private func sub(_ m: Member) -> String {
        guard let t = m.trip else { return S.groupNoFlight }
        return S.appGrpFlightLine(leg: S.appPassOut, date: shortDate(t.out.date), flight: t.out.flight)
    }

    private func action(_ text: String, danger: Bool, _ a: @escaping () -> Void) -> some View {
        Button(action: a) { GudiText(text, 15, danger ? 700 : 500).foregroundStyle(danger ? c.red : c.ink).frame(maxWidth: .infinity, minHeight: 48, alignment: .leading) }
            .buttonStyle(.plain)
    }

    private func menu(_ m: Member) -> some View {
        Menu {
            if m.role == .member { Button(S.appGMakeAdmin) { r.run { try await api.setRole(g.id, userId: m.userId, role: .admin); await reload() } } }
            else { Button(S.appGUnmakeAdmin) { r.run { try await api.setRole(g.id, userId: m.userId, role: .member); await reload() } } }
            if m.trip == nil || m.enteredByAdmin != nil, g.members.contains(where: { $0.trip != nil }) { Button(S.groupFillTrip) { onFill(m) } }
            Button(S.appGRemove, role: .destructive) { removing = m }
        } label: { Image(systemName: "ellipsis").font(.system(size: 18, weight: .semibold)).foregroundStyle(c.ink2).frame(width: 44, height: 44) }
        .accessibilityLabel(S.appGActionsOn(name: m.name))
    }
}
