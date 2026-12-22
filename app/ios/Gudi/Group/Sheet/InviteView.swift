import SwiftUI
import GudiDomain

/// Inviting friends (R07): the group's name, the six big code boxes (a tap copies the code), WhatsApp, copy the link and
/// share; for admins the settings under them (admin approves every joiner, how long it is valid, replace the link: two
/// taps). No working invite: a line, and for admins a button for a new one. Calls and texts are the old screen's. Not wired
/// to the shell yet (QA route `people-invite`).
struct InviteView: View {
    let groupId: String
    var onBack: () -> Void = {}

    @Environment(\.gudi) private var c
    @Environment(\.openURL) private var openURL
    @State private var group: TripGroup?
    @State private var load = GRunner()
    @State private var r = GRunner()
    @State private var copied: String?
    @State private var armed = false
    private var api: GroupAPI { GroupService.shared.api }

    var body: some View {
        EnamelSheet(section: .group, title: group?.name ?? S.appGInviteTitle, sub: group == nil ? nil : S.appGInviteTitle, onBack: onBack) {
            ScrollView {
                VStack(spacing: 18) { top; sheet }.padding(.horizontal, 18).padding(.top, 18).padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
        }
        .task { load.run { group = try await api.group(groupId) } }
        .task(id: copied) { if copied != nil { try? await Task.sleep(for: .seconds(2)); copied = nil } }
        .task(id: armed) { if armed { try? await Task.sleep(for: .seconds(4)); armed = false } }
    }

    @ViewBuilder private var top: some View {
        VStack(spacing: 12) {
            if let g = group {
                if let inv = g.invite {
                    Button { UIPasteboard.general.string = inv.code; Fx.shared.tick(); copied = S.commonLinkCopied } label: {
                        HStack(spacing: 6) {
                            ForEach(Array(inv.code.enumerated()), id: \.offset) { _, ch in
                                GudiNumber(String(ch), 33).foregroundStyle(c.ink).frame(maxWidth: 52, minHeight: 64).plate(radius: 14)
                            }
                        }
                        .environment(\.layoutDirection, .leftToRight)
                    }
                    .buttonStyle(.press).accessibilityLabel(S.appGCodeAria(code: inv.code))
                    GudiText(copied ?? S.appGInviteHow, 13.5, 500).foregroundStyle(c.ink2)
                } else {
                    GudiText(S.groupNoInvite, 15, 500).foregroundStyle(c.ink)
                }
            } else if load.error == nil { SkeletonBar(width: 200, height: 40) }
        }
    }

    @ViewBuilder private var sheet: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let g = group {
                let inv = g.invite
                let text = inv.map { S.appGInviteMessage(group: g.name, link: InviteCode.shared($0.token), code: $0.code) }
                HStack(spacing: 10) {
                    Button {
                        if let t = text, let u = URL(string: "https://wa.me/?text=" + (t.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")) { openURL(u) }
                    } label: { GudiText(S.appGWhatsapp, 16, 600).frame(maxWidth: .infinity) }
                        .buttonStyle(GudiButtonStyle(kind: .primary)).disabled(text == nil).opacity(text == nil ? 0.45 : 1)
                    round("link", S.appGCopyLink) { if let inv { UIPasteboard.general.string = InviteCode.shared(inv.token); Fx.shared.tick(); copied = S.commonLinkCopied } }
                    if let text { ShareLink(item: text) { roundLabel("square.and.arrow.up") }.accessibilityLabel(S.appGShare) }
                }
                if g.admin { settings(g, inv) }
                GErrorLine(runner: r)
            } else if load.error != nil { GErrorLine(runner: load) } else { SkeletonBar(height: 52) }
        }
    }

    private func round(_ icon: String, _ label: String, _ a: @escaping () -> Void) -> some View {
        Button(action: a) { roundLabel(icon) }.buttonStyle(.press).accessibilityLabel(label)
    }
    private func roundLabel(_ icon: String) -> some View {
        Image(systemName: icon).font(.system(size: 18, weight: .semibold)).foregroundStyle(c.ink).frame(width: 52, height: 52).plate(radius: 16)
    }

    @ViewBuilder private func settings(_ g: TripGroup, _ inv: Invite?) -> some View {
        GudiText(S.appGInviteSettings, 12.5, 700).foregroundStyle(c.ink2).padding(.top, 8)
        if inv == nil {
            Button { r.run { _ = try await api.newInvite(groupId, requiresApproval: false); group = try await api.group(groupId) } } label: { GudiText(S.groupNewInvite, 16, 600).frame(maxWidth: .infinity) }
                .buttonStyle(GudiButtonStyle(kind: .primary))
        } else {
            let needs = inv?.requiresApproval == true
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    GudiText(S.appGManualTitle, 15.5, 500).foregroundStyle(c.ink)
                    GudiText(needs ? S.appGManualOn : S.appGManualOff, 12.5, 400).foregroundStyle(c.ink2)
                }
                Spacer()
                Toggle("", isOn: Binding(get: { needs }, set: { on in r.run { _ = try await api.newInvite(groupId, requiresApproval: on); group = try await api.group(groupId) } }))
                    .labelsHidden().tint(c.acc).disabled(r.busy)
            }
            .frame(minHeight: 54).accessibilityElement(children: .combine)
            // group live location (M-15): one line where an invite is shared, while it needs no approval
            if !needs { GudiText(S.appLocInviteHint, 12.5, 400).foregroundStyle(c.ink2) }
            PeopleDivider()
            VStack(alignment: .leading, spacing: 2) {
                GudiText(S.appGValid, 15.5, 500).foregroundStyle(c.ink)
                GudiText(g.endsOn.map { S.appGValidUntil(date: "\($0.day).\($0.month).\($0.year)") } ?? S.appGValid90, 12.5, 400).foregroundStyle(c.ink2)
            }
            .frame(minHeight: 54, alignment: .leading)
            PeopleDivider()
            Button {
                if armed { armed = false; r.run { _ = try await api.newInvite(groupId, requiresApproval: needs); group = try await api.group(groupId) } } else { armed = true; Fx.shared.tick() }
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    GudiText(armed ? S.tripDeleteConfirm : S.appGReplaceLink, 15.5, 700).foregroundStyle(c.red)
                    GudiText(S.appGReplaceNote, 12.5, 400).foregroundStyle(c.ink2)
                }
                .frame(maxWidth: .infinity, minHeight: 54, alignment: .leading).contentShape(Rectangle())
            }
            .buttonStyle(.press)
        }
    }
}
