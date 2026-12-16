import SwiftUI
import GudiDomain

/// The box at the top of the group sheet (GL1, GL2, GL12). Not on the map: the faces of those on it, `3 על ההר עכשיו`, their names,
/// and the share button (`app.loc_join`, the same card). On the map: `אני ועוד 3 על ההר`, `עד 16 בינו׳`, `פתיחה על ההר` and `עצירה`.
struct LiveGroupBox: View {
    let groupId: String
    let onCard: () -> Void
    let onOpen: () -> Void
    @Environment(\.gudi) private var g
    @State private var busy = false
    private var live: LiveLoc { LiveLoc.shared }

    var body: some View {
        let on = live.onMap(groupId)
        let state = live.mine[groupId]?.state(Date())
        VStack(alignment: .leading, spacing: 10) {
            if state == .active || state == .paused {
                HStack(spacing: 10) {
                    PersonStack(people: on.map { (id: $0.userId, name: $0.name) }, ring: g.surf)
                    VStack(alignment: .leading, spacing: 2) {
                        GudiText(S.appLocMeAnd(n: String(on.count)), 15, 700).foregroundStyle(g.ink)
                        if let u = live.mine[groupId]?.consentUntil {
                            GudiText(S.appLocUntil(date: shortDateText(Day(epochDay: Int((u.timeIntervalSince1970 / 86_400).rounded(.down))), Strings.shared.lang)), 12.5, 400)
                                .foregroundStyle(g.ink2)
                        }
                    }
                    Spacer(minLength: 0)
                }
                HStack(spacing: 8) {
                    button(S.appLocOpenMountain, filled: true, action: onOpen)
                    button(state == .paused ? S.appLocResume : S.appLocPause, filled: false) {
                        guard !busy else { return }
                        busy = true
                        Task { try? await live.setPaused(state != .paused); busy = false }
                    }
                }
            } else {
                HStack(spacing: 10) {
                    if !on.isEmpty { PersonStack(people: on.map { (id: $0.userId, name: $0.name) }, ring: g.surf) }
                    VStack(alignment: .leading, spacing: 2) {
                        if !on.isEmpty {
                            GudiText(S.appLocOnMountain(n: String(on.count)), 15, 700).foregroundStyle(g.ink)
                            GudiText(on.map { $0.name.split(separator: " ").first.map(String.init) ?? $0.name }.joined(separator: ", "), 12.5, 400)
                                .foregroundStyle(g.ink2).lineLimit(2)
                        } else {
                            GudiText(S.appLocCardTitle, 15, 700).foregroundStyle(g.ink)
                        }
                    }
                    Spacer(minLength: 0)
                }
                button(S.appLocJoin, filled: true, action: onCard)
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(g.bg))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(g.line, lineWidth: 1))
        .padding(.horizontal, 16).padding(.bottom, 6)
        .accessibilityElement(children: .contain)
    }

    private func button(_ t: String, filled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            GudiText(t, 14.5, 700).foregroundStyle(filled ? g.onAcc : g.ink).padding(.horizontal, 14).frame(maxWidth: .infinity, minHeight: 44)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(filled ? g.acc : g.surf))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(filled ? .clear : g.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}
