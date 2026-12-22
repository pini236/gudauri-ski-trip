import SwiftUI
import GudiDomain

/// The pill on the mountain (GL5, GL3, GL6, GL13): always on screen while the app sends. My blue dot, `משותף עם <group>`, and the
/// pause at its end; paused: outlined, `השיתוף עצור` with `המשך`. Under it at most one line: a new member (once), no permission
/// (dashed, `הגדרות`), no signal (grey dashed), outside the area. The chip row's look (`LiveShelf.Chip` chosen: ink by day, light
/// at night). Its appearing and going is what opens and closes the gate (no-go 3).
struct LivePill: View {
    @Bindable var live: LiveLoc
    let night: Bool
    let onOpen: () -> Void
    let onSettings: () -> Void
    private let g = GudiColors.chrome
    @State private var busy = false

    var body: some View {
        let dashed = live.line == .noPerm || live.line == .offline
        let paused = live.paused
        let fg = Color.white
        let text = paused ? S.appLocPaused : live.line == .offline ? S.appLocOffline : live.line == .noPerm ? S.appLocNoPerm : live.pillText
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 0) {
                Button(action: onOpen) {
                    HStack(spacing: 8) {
                        Circle().fill(dashed || paused ? g.ink2 : Enamel.you).frame(width: 10, height: 10)
                            .overlay(Circle().stroke(.white, lineWidth: 2))
                        GudiText(text, 13, 700).foregroundStyle(fg).lineLimit(1).truncationMode(.middle)
                    }
                    .padding(.leading, 12).padding(.trailing, 8).frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.press)
                .accessibilityLabel(S.appLocPillA11y(text: text))
                Rectangle().fill(Enamel.wire).frame(width: 2)
                endButton(fg: fg, paused: paused)
            }
            .frame(height: 36)
            .enamel(radius: 11)
            .overlay { if dashed { RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(Enamel.petrol, style: StrokeStyle(lineWidth: 2, dash: [5, 5])).allowsHitTesting(false) } }
            .fixedSize()
            lineUnder
        }
        .onAppear { live.pillOnScreen = true }
        .onDisappear { live.pillOnScreen = false }
    }

    @ViewBuilder private func endButton(fg: Color, paused: Bool) -> some View {
        if live.line == .noPerm {
            Button(action: onSettings) { GudiText(S.appLocSettings, 13, 700).foregroundStyle(g.acc).padding(.horizontal, 12).frame(minHeight: 44) }
                .buttonStyle(.press)
        } else {
            Button {
                guard !busy else { return }
                busy = true; Fx.shared.tick(0.4)
                Task { try? await live.setPaused(!paused); busy = false }
            } label: {
                Group {
                    if paused { GudiText(S.appLocResume, 13, 700).foregroundStyle(g.acc).padding(.horizontal, 12) }
                    else { Image(systemName: "pause.fill").font(.system(size: 13, weight: .bold)).foregroundStyle(fg).frame(width: 40) }
                }
                .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(.press)
            .accessibilityLabel(paused ? S.appLocResume : S.appLocPauseA11y)
        }
    }

    @ViewBuilder private var lineUnder: some View {
        switch live.line {
        case .joined(let id, let name):
            // round 3 (GL6): one line under the pill, not the pill's words: the newcomer's circle, the sentence (up to two lines)
            HStack(alignment: .center, spacing: 8) {
                PersonCircle(userId: id, name: name, size: 22).accessibilityHidden(true)
                GudiText(S.appLocJoined(name: "\u{2068}\(name)\u{2069}"), 12.5, 500).foregroundStyle(g.ink)
                    .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                Button { live.dismissLine() } label: { Image(systemName: "xmark").font(.system(size: 11, weight: .bold)).foregroundStyle(g.ink2).frame(width: 44, height: 36) }
                    .buttonStyle(.press).accessibilityLabel(S.commonClose)
            }
            .padding(.leading, 6).padding(.vertical, 2)
            .frame(maxWidth: 300, alignment: .leading)
            .enamel(radius: 11)
            .accessibilityElement(children: .combine)
            .onAppear { UIAccessibility.post(notification: .announcement, argument: S.appLocJoined(name: name)) }
        case .outside:
            GudiText(S.appLocOutside, 12.5, 500).foregroundStyle(g.ink).padding(.horizontal, 12).padding(.vertical, 6)
                .enamel(radius: 11)
        default:
            EmptyView()
        }
    }
}
