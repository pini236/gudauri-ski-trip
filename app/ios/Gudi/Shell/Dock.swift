import SwiftUI
import UIKit

/// The bottom bar (design/enamel, "Dock"): one enamel strip 64 high with the menu cell and the runs cell, and the record pin, 82 round,
/// standing out of its middle. It sits above the home indicator. Every icon-only button shows its name on a long press (B10).
struct Dock: View {
    let runsCount: Int
    let recording: Bool
    let onMenu: () -> Void
    let onRuns: () -> Void
    let onRecord: () -> Void
    /// The ski day's own record pin; nil keeps the plain one.
    var recordView: AnyView? = nil
    /// Push, Round 2 (PU11, PU12): requests waiting in the groups I run, a count at the menu cell's icon.
    var menuCount = 0
    @Environment(\.dynamicTypeSize) private var dts
    @ScaledMetric(relativeTo: .body) private var scaledTap: CGFloat = 64
    private var tall: CGFloat { min(max(scaledTap, 64), 80) }
    /// The pin with its two rings.
    static let pin: CGFloat = 96

    var body: some View {
        HStack(spacing: 0) {
            Button(action: onMenu) {
                HStack(spacing: 9) {
                    Image(systemName: "square.grid.2x2.fill").font(.system(size: 19, weight: .semibold))
                        .overlay(alignment: .topTrailing) { PushCount(n: menuCount, ring: Enamel.petrol).offset(x: 12, y: -13) }
                    // the big sizes keep the grid icon (the label is the button's name for a screen reader and its long-press name)
                    if !dts.isAccessibilitySize { GudiText(S.appDockMenu, 19, 700).lineLimit(1).minimumScaleFactor(0.7) }
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 6)
                .frame(maxWidth: .infinity, minHeight: tall)
                .contentShape(Rectangle())
            }
            .buttonStyle(.press)
            .nameHold(S.appDockMenu, action: onMenu)
            .hintTarget("menu")
            .accessibilityLabel(menuCount > 0 ? S.appPushDotA11y(count: menuCount) : S.appSrDockVillage)
            .onChange(of: menuCount) { old, new in
                // one polite announcement when requests appear while the screen is open
                if old == 0 && new > 0 { UIAccessibility.post(notification: .announcement, argument: S.appPushDotA11y(count: new)) }
            }

            Color.clear.frame(width: 90, height: 1)

            RunsButton(count: runsCount, tall: tall, action: onRuns)
                .hintTarget("find")
        }
        .frame(minHeight: tall)
        .enamel(radius: 22)
        .overlay {
            Group {
                if let recordView { recordView.nameHold(S.appRecSign, action: onRecord) } else {
                    RecordDockButton(elapsed: recording ? "" : nil, action: onRecord)
                        .nameHold(S.appRecSign, action: onRecord)
                        .accessibilityLabel(S.appSrDockRec)
                }
            }
            .hintTarget("rec")
            .offset(y: -5)
        }
    }
}
