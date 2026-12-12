import SwiftUI
import GudiDomain

/// The invitation (R02): which group, the people in it as small circles, your name, and in. After "ask to join" the sheet
/// is replaced by the waiting card (kept after closing: the pending request is read again on open); "I'm already in the
/// group" turns it into the list of names to pick from (an admin approves); a code that no longer works shows the reason
/// and a way back to the boxes. A guest gets an anonymous identity first, without being asked. Calls and messages are the
/// old invitation's. Not wired to the shell yet (QA route `people-join`).
struct Invitation: View {
    let code: String
    var onBack: () -> Void = {}
    var onRetype: () -> Void = {}
    var onJoined: (String) -> Void = { _ in }

    @Environment(\.gudi) private var c
    @Environment(\.ski) private var ski
    @State private var preview: InvitePreview?
    @State private var result: JoinStatus?
    @State private var name = ""
    @State private var reclaim = false
    @State private var pick: String?
    @State private var load = GRunner()
    @State private var r = GRunner()
    @State private var stop: (() -> Void)?
    private var api: GroupAPI { GroupService.shared.api }

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(colors: [c.ink.opacity(0.88), c.ink.opacity(0.55)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Button(action: onBack) { Image(systemName: "chevron.backward").foregroundStyle(c.onInk).frame(width: 44, height: 44).flipsForRightToLeftLayoutDirection(true) }
                        .accessibilityLabel(S.appGBack)
                    Spacer()
                }
                .padding(.horizontal, 8)
                top
                Spacer(minLength: 0)
                ScrollView { bottom.padding(20) }
                    .frame(maxHeight: 420)
                    .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(c.paper).ignoresSafeArea(edges: .bottom))
            }
        }
        .task {
            name = api.me()?.name ?? ""
            load.run {
                if api.me() == nil { _ = try await api.signInGuest(); Telemetry.shared.event("sign_in", ["method": "guest"]) }
                let p = try await api.preview(code)
                preview = p
                if p.alreadyMember, let g = p.groupId { joined(g) }
                if let g = p.groupId, (try? await api.pendingRequests())?.contains(g) == true { result = .pending; watchApproval(g) }
            }
        }
        .onDisappear { stop?() }
    }

    // MARK: the top: the group

    @ViewBuilder private var top: some View {
        VStack(spacing: 10) {
            if let p = preview, p.status == .ok {
                GudiText(S.appGInvitedTo, 15, 500).foregroundStyle(c.onInk.opacity(0.9))
                GudiText(p.name, p.name.count > 16 ? 34 : 44, 700).foregroundStyle(c.onInk).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.7)
                if let a = p.startsOn, let b = p.endsOn {
                    GudiText(S.appTripRange(from: shortDate(a), to: shortDate(max(a, b))), 15, 500).foregroundStyle(c.onInk.opacity(0.9)).environment(\.layoutDirection, .leftToRight)
                }
                // an invitation that needs approval gives no names (the server does not send them before the admin lets you in)
                if !p.requiresApproval, !p.members.isEmpty {
                    PersonStack(people: p.members.map { (id: $0.0, name: $0.1) }, ring: c.ink)
                }
                GudiText(S.appGMembers(count: p.members.count), 12.5, 700).foregroundStyle(c.onInk)
                    .padding(.horizontal, 12).frame(height: 28).background(Capsule().fill(c.onInk.opacity(0.18)))
            } else if load.error != nil {
                GudiText(errorText(load.error!), 15, 700).foregroundStyle(c.onInk)
            } else if preview == nil {
                SkeletonBar(width: 200, height: 40)
            }
        }
        .padding(.top, 24).padding(.horizontal, 24)
    }

    // MARK: the sheet

    @ViewBuilder private var bottom: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let p = preview {
                if p.status != .ok {
                    let limited = p.status == .rate_limited
                    GudiText(limited ? S.appGTooManyTries : S.appGBadCode, 17, 700).foregroundStyle(c.ink)
                    GudiText(limited ? S.appGTooManyTriesSub : S.appGBadCodeSub, 14, 400).foregroundStyle(c.ink2)
                    primary(S.appGRetype, enabled: true, onRetype)
                } else if result == .pending {
                    GudiText(S.joinPendingTitle, 17, 700).foregroundStyle(c.ink)
                    GudiText(S.joinStPending, 14, 400).foregroundStyle(c.ink2)
                    PeopleLink(text: S.joinCancelRequest) { r.run { if let g = p.groupId { try await api.cancelRequest(g) }; onBack() } }
                } else if reclaim {
                    reclaimList(p)
                } else {
                    GudiText(S.appGYourName, 17, 700).foregroundStyle(c.ink)
                    PeopleField(label: S.appGYourName, text: $name, hint: S.appGYourNameHint)
                    let ok = !name.trimmingCharacters(in: .whitespaces).isEmpty && !r.busy
                    primary(p.requiresApproval ? S.appGAskToJoin : S.appGEnter, enabled: ok) { join(p) }
                    failure
                    if !p.requiresApproval, !p.members.isEmpty { PeopleLink(text: S.appGAlreadyIn) { reclaim = true; result = nil } }
                    GudiText(S.appJoinLaterNote, 12.5, 400).foregroundStyle(c.ink2)
                }
                GErrorLine(runner: r)
            } else if load.error == nil {
                SkeletonBar(height: 52)
            }
        }
    }

    private func primary(_ t: String, enabled: Bool, _ a: @escaping () -> Void) -> some View {
        Button(action: a) { GudiText(t, 16, 600).frame(maxWidth: .infinity) }
            .buttonStyle(GudiButtonStyle(kind: .primary)).opacity(enabled ? 1 : 0.45).disabled(!enabled)
    }

    @ViewBuilder private var failure: some View {
        switch result {
        case .group_full?: GudiText(S.appGFull, 14.5, 700).foregroundStyle(c.red)
        case .invalid_code?: GudiText(S.appGBadCode, 14.5, 700).foregroundStyle(c.red); GudiText(S.appGBadCodeSub, 12.5, 400).foregroundStyle(c.ink2)
        case .rate_limited?: GudiText(S.appGTooManyTries, 14.5, 700).foregroundStyle(c.red); GudiText(S.appGTooManyTriesSub, 12.5, 400).foregroundStyle(c.ink2)
        default: EmptyView()
        }
    }

    // "I'm already in the group": the names, one to pick; an admin approves; a name that belongs to an account signs in instead
    @ViewBuilder private func reclaimList(_ p: InvitePreview) -> some View {
        GudiText(S.appGReclaimIntro(group: p.name), 14, 400).foregroundStyle(c.ink2)
        VStack(spacing: 0) {
            ForEach(p.members.indices, id: \.self) { i in
                let m = p.members[i], sel = pick == m.0
                Button { pick = m.0; Fx.shared.select() } label: {
                    PeopleRow(title: m.1, lead: { PersonCircle(userId: m.0, name: m.1) }) {
                        Image(systemName: sel ? "checkmark.circle.fill" : "circle").font(.system(size: 22)).foregroundStyle(sel ? c.acc : c.line)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain).accessibilityAddTraits(sel ? .isSelected : [])
                PeopleDivider()
            }
        }
        switch result {
        case .pending?:
            GudiText(S.joinStPending, 14, 400).foregroundStyle(c.ink2)
        case .sign_in_instead?:
            GudiText(S.appGSignInInstead, 15, 700).foregroundStyle(c.ink)
            PeopleLink(text: S.joinSignInBtn) { r.run { try await SignIn.run("apple", model: model); if let g = p.groupId { joined(g) } } }
        default:
            primary(S.appGSendRequest, enabled: pick != nil && !r.busy) { sendReclaim(p) }
            let words: String? = switch result {
            case .no_such_member?: S.joinStNoSuchMember
            case .invalid_code?: S.joinStInvalidCode
            case .rate_limited?: S.joinStRateLimited
            case .group_full?: S.joinStGroupFull
            default: nil
            }
            if let words { GudiText(words, 14.5, 700).foregroundStyle(c.red) }
        }
    }

    @Environment(AppModel.self) private var model

    private func join(_ p: InvitePreview) {
        r.run {
            let j = try await api.join(code, myName: name)
            result = j.status
            if j.status == .joined { Telemetry.shared.event("group_join", ["via": InviteCode.via(code)]) }
            if j.status == .pending, let g = p.groupId { watchApproval(g) }
            if j.status == .joined || j.status == .already_member, let g = j.groupId { joined(g) }
        }
    }

    private func sendReclaim(_ p: InvitePreview) {
        guard let m = pick else { return }
        r.run {
            let j = try await api.reclaim(code, memberId: m)
            result = j.status
            if j.status == .already_member, let g = j.groupId { joined(g) }
            if j.status == .pending, let g = p.groupId { watchApproval(g) }
        }
    }

    private func joined(_ g: String) { Fx.shared.success(); onJoined(g) }

    // waiting for an admin: the approval opens the group, live
    private func watchApproval(_ g: String) {
        stop?()
        stop = api.watchMine { approved in if approved.contains(g) { Telemetry.shared.event("group_join", ["via": InviteCode.via(code)]); joined(g) } }
    }
}
