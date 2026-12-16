import SwiftUI
import GudiDomain

/// "Me" (R09 with an account, R10 as a guest or with nobody): the name the groups see, my groups, settings, language and
/// about (opened by the callbacks: the settings and language screens are another part's), the ways in, signing out and
/// deleting the account (two taps, then a confirmation page). Sign-in (R08) is the sheet `SignInPanel` below. Calls are
/// the old account screen's. Not wired to the shell yet (QA route `people-me`).
struct MeView: View {
    var onBack: () -> Void = {}
    var onOpenGroup: (String) -> Void = { _ in }
    var onSettings: () -> Void = {}
    var onLanguage: () -> Void = {}
    var onAbout: () -> Void = {}
    var onSignedOut: () -> Void = {}
    /// Where "create a group" goes; nil: the old pushed screen.
    var onCreateGroup: (() -> Void)? = nil

    @Environment(AppModel.self) private var model
    @Environment(\.gudi) private var c
    @Environment(\.ski) private var ski
    @State private var me: Me?
    @State private var groups: [MyGroup]?
    @State private var changes = 0
    @State private var naming = false
    @State private var name = ""
    @State private var ways = false
    @State private var signIn = false
    @State private var delete = false
    @State private var armed = false
    @State private var stop: (() -> Void)?
    @State private var r = GRunner()
    private var api: GroupAPI { GroupService.shared.api }

    var body: some View {
        ZStack(alignment: .top) {
            c.bg.ignoresSafeArea()
            if delete { deletePage } else {
                VStack(spacing: 0) {
                    HStack {
                        Button(action: onBack) { Image(systemName: "chevron.backward").foregroundStyle(c.ink).frame(width: 44, height: 44).flipsForRightToLeftLayoutDirection(true) }
                            .accessibilityLabel(S.appGBack)
                        GudiText(S.appMeTitle, 21, 700).foregroundStyle(c.ink)
                        Spacer()
                    }
                    .padding(.horizontal, 8)
                    ScrollView { content.padding(.horizontal, 12).padding(.bottom, 24) }
                }
            }
        }
        .sheet(isPresented: $signIn) {
            SignInPanel { signIn = false; me = api.me(); changes += 1 }
                .environment(\.ski, ski).environment(model).presentationDetents([.medium, .large])
        }
        .onAppear { me = api.me(); stop = api.watchMine { _ in changes += 1 } }
        .onDisappear { stop?() }
        .task(id: "\(changes)-\(me?.userId ?? "")") { groups = (try? await api.myGroupRows()) ?? groups }
        .task(id: armed) { if armed { try? await Task.sleep(for: .seconds(4)); armed = false } }
    }

    private var kind: PeopleRules.MeKind { PeopleRules.meKind(me, groups: groups?.count ?? 0) }

    @ViewBuilder private var content: some View {
        VStack(spacing: 20) {
            head
            if kind == .guest { guestBox } else if kind == .nobody { box { signInRow } }
            if kind != .nobody || groups?.isEmpty == false { groupsBox }
            box {
                navRow(S.aboutSettings, S.appMeSettingsSub, "slider.horizontal.3", onSettings); PeopleDivider()
                navRow(S.aboutLanguage, nil, "globe", onLanguage, end: ski.type.lang.name); PeopleDivider()
                navRow(S.appAboutTitle, S.appMeAboutSub, "info.circle", onAbout)
            }
            if kind == .account { accountBox }
            if kind == .account { GudiText(S.acctSyncNote, 12.5, 400).foregroundStyle(c.ink2).padding(.horizontal, 8) }
            if kind == .nobody { GudiText(S.appANotSignedIn, 12.5, 400).foregroundStyle(c.ink2).padding(.horizontal, 8) }
            GErrorLine(runner: r)
        }
    }

    private func box<V: View>(@ViewBuilder _ body: () -> V) -> some View {
        VStack(spacing: 0) { body() }.padding(.horizontal, 16).padding(.vertical, 4).glassSurface(radius: 22)
    }

    // MARK: head

    @ViewBuilder private var head: some View {
        let n = me?.name
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 14) {
                if let me, kind != .nobody { PersonCircle(userId: me.userId, name: n ?? "?", size: 64) }
                else { Circle().fill(c.line).frame(width: 64, height: 64).overlay(Image(systemName: "person").font(.system(size: 28)).foregroundStyle(c.ink2)).accessibilityHidden(true) }
                VStack(alignment: .leading, spacing: 2) {
                    GudiText(n ?? (kind == .nobody ? S.acctNoAccount : S.appANoName), 27, 700).foregroundStyle(c.ink)
                    GudiText(me?.apple == true ? S.acctSignedApple : me?.google == true ? S.acctSignedGoogle : kind == .account ? "" : S.acctSignedGuest, 13.5, 400).foregroundStyle(c.ink2)
                }
                Spacer(minLength: 0)
                if kind != .nobody {
                    Button { naming.toggle(); name = n ?? "" } label: { GudiText(S.appAChange, 14, 600).foregroundStyle(c.ink).padding(.horizontal, 14).frame(minHeight: 44) }
                        .buttonStyle(.plain).overlay(Capsule().stroke(c.line, lineWidth: 1))
                }
            }
            if naming {
                PeopleField(label: S.acctNameHint, text: $name)
                HStack(spacing: 8) {
                    Button { r.run { try await api.rename(name.trimmingCharacters(in: .whitespaces)); me = api.me(); naming = false } } label: { GudiText(S.appSave, 15, 600).frame(maxWidth: .infinity) }
                        .buttonStyle(GudiButtonStyle(kind: .primary)).disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                    Button { naming = false } label: { GudiText(S.appCancel, 15, 600).frame(maxWidth: .infinity) }.buttonStyle(GudiButtonStyle(kind: .secondary))
                }
            }
        }
        .padding(.horizontal, 4).padding(.top, 8)
    }

    // MARK: boxes

    @ViewBuilder private var guestBox: some View {
        VStack(alignment: .leading, spacing: 10) {
            GudiText(S.appGuestSaveTitle, 17, 700).foregroundStyle(c.ink)
            GudiText(S.appAGuestNote, 13.5, 400).foregroundStyle(c.ink2)
            GAppleButton(text: S.appASaveApple) { signInWith("apple") }
            if SignIn.googleReady || GroupService.shared.fake { GGoogleButton(text: S.appASaveGoogle) { signInWith("google") } }
        }
        .padding(16).glassSurface(radius: 22)
    }

    private var signInRow: some View { navRow(S.acctSigninTitle, nil, "person.badge.key", { signIn = true }) }

    @ViewBuilder private var groupsBox: some View {
        box {
            GudiText(S.acctMyGroups, 12.5, 700).foregroundStyle(c.ink2).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 10)
            if let gs = groups {
                if gs.isEmpty { GudiText(S.acctNoGroups, 14, 400).foregroundStyle(c.ink2).frame(minHeight: 54) }
                ForEach(gs) { g in
                    let sub = [g.members.map { S.groupMembersN(count: $0) }, g.admin ? S.acctRoleAdmin : nil].compactMap { $0 }.joined(separator: " · ")
                    Button { onOpenGroup(g.id) } label: {
                        PeopleRow(title: g.name, sub: sub.isEmpty ? nil : sub, lead: { PersonCircle(userId: g.id, name: g.name, group: true) }) {
                            Image(systemName: "chevron.forward").font(.system(size: 13, weight: .semibold)).foregroundStyle(c.ink2).flipsForRightToLeftLayoutDirection(true)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    PeopleDivider()
                }
                if gs.isEmpty { navRow(S.appGCreate, nil, "plus", { if let f = onCreateGroup { f() } else { model.go(.groups(.new)) } }) }
            } else { SkeletonBar(height: 40).padding(.vertical, 10) }
        }
    }

    @ViewBuilder private var accountBox: some View {
        box {
            Button { ways.toggle() } label: {
                PeopleRow(title: S.appAWaysIn, sub: waysSub, lead: { icon("key") }) { Image(systemName: ways ? "chevron.up" : "chevron.down").font(.system(size: 13, weight: .semibold)).foregroundStyle(c.ink2) }
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if ways {
                GudiText(S.appAWaysInSub, 12.5, 400).foregroundStyle(c.ink2).frame(maxWidth: .infinity, alignment: .leading)
                wayRow(S.appAApple, me?.apple == true, "apple")
                if SignIn.googleReady || me?.google == true || GroupService.shared.fake { wayRow(S.appAGoogle, me?.google == true, "google") }
            }
            PeopleDivider()
            Button { r.run { await PushCenter.shared.forget(); try await api.signOut(); Telemetry.shared.event("sign_out"); GroupService.shared.forgetReminders(); onSignedOut() } } label: {
                PeopleRow(title: S.appASignOut, lead: { icon("rectangle.portrait.and.arrow.right") }) { EmptyView() }.contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            PeopleDivider()
            Button { delete = true } label: {
                PeopleRow(title: S.appADelete, danger: true, lead: { icon("trash") }) { EmptyView() }.contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private var waysSub: String { "\(S.appAGoogle): \(me?.google == true ? S.acctConnected : S.appANotConnected) · \(S.appAApple): \(me?.apple == true ? S.acctConnected : S.appANotConnected)" }

    private func wayRow(_ name: String, _ on: Bool, _ provider: String) -> some View {
        PeopleRow(title: name, lead: { icon(provider == "apple" ? "applelogo" : "g.circle") }) {
            if on { GudiText(S.acctConnected, 13.5, 500).foregroundStyle(c.good) }
            else { Button { signInWith(provider) } label: { GudiText(S.appAConnect, 14.5, 700).foregroundStyle(c.acc).frame(minHeight: 44) }.buttonStyle(.plain) }
        }
    }

    private func icon(_ name: String) -> some View {
        Image(systemName: name).font(.system(size: 18)).foregroundStyle(c.ink).frame(width: 36, height: 36).background(Circle().fill(c.line)).accessibilityHidden(true)
    }

    private func navRow(_ title: String, _ sub: String?, _ symbol: String, _ action: @escaping () -> Void, end: String? = nil) -> some View {
        Button(action: action) {
            PeopleRow(title: title, sub: sub, lead: { icon(symbol) }) {
                HStack(spacing: 6) {
                    if let end { GudiText(end, 13.5, 400).foregroundStyle(c.ink2) }
                    Image(systemName: "chevron.forward").font(.system(size: 13, weight: .semibold)).foregroundStyle(c.ink2).flipsForRightToLeftLayoutDirection(true)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func signInWith(_ p: String) { r.run { try await SignIn.run(p, model: model); me = api.me(); changes += 1 } }

    // MARK: delete the account (App Store 5.1.1(v): in the app, two taps)

    private var deletePage: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Button { delete = false; armed = false } label: { Image(systemName: "chevron.backward").foregroundStyle(c.ink).frame(width: 44, height: 44).flipsForRightToLeftLayoutDirection(true) }
                    .accessibilityLabel(S.appGBack)
                Spacer()
            }
            GudiText(S.acctDeleteTitle, 21, 700).foregroundStyle(c.ink)
            GudiText(S.acctDeleteWhat, 15, 400).foregroundStyle(c.ink2)
            VStack(alignment: .leading, spacing: 8) {
                ForEach([S.acctDelete1, S.acctDelete2, S.acctDelete3], id: \.self) { t in
                    HStack(alignment: .top, spacing: 8) { Text("•").foregroundStyle(c.ink2); GudiText(t, 15, 400).foregroundStyle(c.ink) }
                }
            }
            GudiText(S.appADeleteNote(url: "gudauri-ski-trip.vercel.app/account"), 12.5, 400).foregroundStyle(c.ink2)
            Spacer()
            Button {
                if armed { r.run { await PushCenter.shared.forget(); try await api.deleteAccount(); Telemetry.shared.event("account_delete"); GroupService.shared.forgetReminders(); onSignedOut() } } else { armed = true; Fx.shared.tick() }
            } label: { GudiText(armed ? S.acctDeleteConfirm : S.acctDeleteNow, 16, 700).foregroundStyle(c.onRed).frame(maxWidth: .infinity, minHeight: 52) }
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(c.red))
            GErrorLine(runner: r)
        }
        .padding(16)
    }
}

/// Signing in (R08), a sheet over what asked for it: title, what signing in does not ask for as three icons, Apple then
/// Google (once its iOS client exists), "not now", and the line about what moves over. The whole screen is dimmed evenly.
struct SignInPanel: View {
    let onDone: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(\.gudi) private var c
    @Environment(\.openURL) private var openURL
    @Environment(\.ski) private var ski
    @State private var r = GRunner()
    @State private var busy: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            GudiText(S.acctSigninTitle, 21, 700).foregroundStyle(c.ink)
            GudiText(S.appSigninSub, 14, 400).foregroundStyle(c.ink2)
            HStack(alignment: .top, spacing: 0) { why("key.slash", S.acctWhyNoPassword); why("envelope.badge.shield.half.filled", S.acctWhyNoEmail); why("person", S.acctWhyNameOnly) }
            GAppleButton(text: busy == "apple" ? S.appLoading : S.acctApple) { go("apple") }.disabled(busy != nil).opacity(busy == "google" ? 0.45 : 1)
            if SignIn.googleReady || GroupService.shared.fake { GGoogleButton(text: busy == "google" ? S.appLoading : S.appAGoogleContinue) { go("google") }.disabled(busy != nil).opacity(busy == "apple" ? 0.45 : 1) }
            GErrorLine(runner: r)
            HStack { Spacer(); PeopleLink(text: S.appANotNow) { onDone() }; Spacer() }
            GudiText(S.appAMovesOver, 12.5, 400).foregroundStyle(c.ink2).frame(maxWidth: .infinity)
        }
        .padding(20)
        .background(c.paper.ignoresSafeArea())
        .environment(\.layoutDirection, ski.type.lang.rtl ? .rightToLeft : .leftToRight)
    }

    private func why(_ symbol: String, _ text: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: symbol).font(.system(size: 20)).foregroundStyle(c.ink).frame(width: 44, height: 44).background(Circle().fill(c.line)).accessibilityHidden(true)
            GudiText(text, 13, 500).foregroundStyle(c.ink).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity).accessibilityElement(children: .combine)
    }

    private func go(_ p: String) { busy = p; r.run { defer { busy = nil }; try await SignIn.run(p, model: model); onDone() } }
}
