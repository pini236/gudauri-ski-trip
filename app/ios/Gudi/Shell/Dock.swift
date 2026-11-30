import SwiftUI

/// A-101, A-102, A-120: the bottom bar. 64 high, radius 32, glass: the menu button (an ink pill, grid icon and "תפריט", 48 high),
/// the runs button that fills the middle, and the record button. It sits above the home indicator. Every icon-only button shows its
/// name on a long press (B10). The runs and record entries open the existing screens until the shelf (I4) and the ski day (I8) land.
struct Dock: View {
    let runsCount: Int
    let recording: Bool
    let onMenu: () -> Void
    let onRuns: () -> Void
    let onRecord: () -> Void
    @Environment(\.gudi) private var g

    var body: some View {
        HStack(spacing: 8) {
            Button(action: onMenu) {
                HStack(spacing: 8) {
                    Image(systemName: "square.grid.2x2").font(.system(size: 18, weight: .semibold))
                    GudiText(S.appDockMenu, 16, 700).lineLimit(1)
                }
                .foregroundStyle(g.onInk)
                .padding(.horizontal, 18).frame(height: 48)
                .background(Capsule().fill(g.ink))
            }
            .buttonStyle(.plain)
            .nameHold(S.appDockMenu, action: onMenu)
            .hintTarget("menu")
            .accessibilityLabel(S.appSrDockVillage)

            Button(action: onRuns) {
                HStack(spacing: 8) {
                    Image(systemName: "figure.skiing.downhill").font(.system(size: 18, weight: .semibold))
                    GudiText(S.appRunsButton, 16, 600).lineLimit(1)
                    if runsCount > 0 { GudiNumber("\(runsCount)", 15, weight: 600).foregroundStyle(g.ink2) }
                }
                .foregroundStyle(g.ink)
                .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(S.appSrDockFind)
            .hintTarget("find")

            Button(action: onRecord) {
                ZStack {
                    Circle().fill(recording ? Color.red : g.acc)
                    Circle().fill(.white).frame(width: 14, height: 14)
                }
                .frame(width: 48, height: 48)
            }
            .buttonStyle(.plain)
            .nameHold(S.appRecSign, action: onRecord)
            .accessibilityLabel(S.appSrDockRec)
            .hintTarget("rec")
        }
        .padding(.horizontal, 8)
        .frame(height: 64)
        .glassSurface(radius: 32)
    }
}
