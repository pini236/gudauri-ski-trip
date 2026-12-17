import SwiftUI
import GudiDomain

/// `שיתוף מיקום` (round 2 and 3, `GL27`): one sheet with a switch per group. Off = `live_share_pause {group_id, paused: true}`;
/// on for a paused group = resume; on for a group never agreed, declined or ended opens that group's own card, never a silent
/// consent (LiveAsk.switchAction). Under the rows: `עצירה בכל הקבוצות`. Reached from the group page line, the group mode sheet
/// and settings.
struct LiveSharesSheet: View {
    @Bindable var live: LiveLoc
    let onCard: (String) -> Void
    let onClose: () -> Void
    @Environment(\.gudi) private var g
    @State private var busy: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        GudiText(S.appLocSheetTitle, 22, 700).foregroundStyle(g.ink).accessibilityAddTraits(.isHeader)
                        GudiText(S.appLocSheetSub(n: String(live.activeGroups.count), m: String(live.groups.count)), 13, 400).foregroundStyle(g.ink2)
                    }
                    Spacer(minLength: 0)
                    Button(action: onClose) { Image(systemName: "xmark").font(.system(size: 15, weight: .bold)).foregroundStyle(g.ink).frame(width: 44, height: 44) }
                        .buttonStyle(.plain).accessibilityLabel(S.commonClose)
                }
                .padding(.bottom, 12)
                ForEach(live.groups, id: \.id) { gr in
                    row(gr)
                    PeopleDivider()
                }
                if !live.activeGroups.isEmpty {
                    Button {
                        guard busy == nil else { return }
                        busy = "*"
                        Task { try? await live.setPaused(true); busy = nil }
                    } label: {
                        GudiText(S.appLocPauseAll, 15, 700).foregroundStyle(g.ink).frame(maxWidth: .infinity, minHeight: 48)
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(g.lineStrong, lineWidth: 1.5))
                    }
                    .buttonStyle(.plain).padding(.top, 16)
                }
            }
            .padding(.horizontal, 20).padding(.top, 24).padding(.bottom, 24)
        }
    }

    private func row(_ gr: TripGroup) -> some View {
        let mine = live.mine[gr.id]
        let now = Date()
        let state = mine?.state(now)
        let sub: String = {
            switch state {
            case .active: return mine?.consentUntil.map { S.appLocUntil(date: shortDateText(Day(epochDay: Int(($0.timeIntervalSince1970 / 86_400).rounded(.down))), Strings.shared.lang)) } ?? ""
            case .paused: return S.appLocPaused
            default: return S.appLocNotShared
            }
        }()
        let others = gr.members.filter { !$0.me }
        let isOn = Binding<Bool>(
            get: { LiveAsk.switchOn(mine: live.mine[gr.id], now: Date()) },
            set: { v in flip(gr.id, on: v) })
        return HStack(spacing: 12) {
            HStack(spacing: -6) {
                ForEach(others.prefix(3), id: \.userId) { m in PersonCircle(userId: m.userId, name: m.name, size: 24, ring: g.surf) }
            }
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                GudiText("\u{2068}\(gr.name)\u{2069}", 15.5, 600).foregroundStyle(g.ink).lineLimit(1)
                GudiText(sub, 12.5, 400).foregroundStyle(g.ink2)
            }
            Spacer(minLength: 0)
            Toggle("", isOn: isOn).labelsHidden().tint(g.acc).disabled(busy != nil)
        }
        .frame(minHeight: 60)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(gr.name), \(sub)")
    }

    private func flip(_ id: String, on: Bool) {
        switch LiveAsk.switchAction(mine: live.mine[id], on: on, now: Date()) {
        case .card: onCard(id)
        case .pause, .resume:
            busy = id
            Task { try? await live.setPaused(id, !on); busy = nil }
        case .none: break
        }
    }
}
