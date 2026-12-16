import SwiftUI
import UIKit

/// A-101, A-102, A-120: the bottom bar. 64 high, radius 32, glass: the menu button (an ink pill, grid icon and "תפריט", 48 high),
/// the runs button that fills the middle, and the record button. It sits above the home indicator. Every icon-only button shows its
/// name on a long press (B10). The runs and record entries open the existing screens until the shelf (I4) and the ski day (I8) land.
struct Dock: View {
    let runsCount: Int
    let recording: Bool
    let onMenu: () -> Void
    let onRuns: () -> Void
    let onRecord: () -> Void
    /// The ski day's own record button; nil keeps the plain one.
    var recordView: AnyView? = nil
    /// The runs button with the hero-picture window (I4's `RunsButton`); nil keeps the plain one.
    var runsView: AnyView? = nil
    /// Push, Round 2 (PU11, PU12): requests waiting in the groups I run, a count at the menu button's top end corner.
    var menuCount = 0
    @Environment(\.gudi) private var g
    @Environment(\.dynamicTypeSize) private var dts
    @ScaledMetric(relativeTo: .body) private var scaledTap: CGFloat = 48
    /// The touch targets grow with the text but stay a thumb, not a plate (at most 64).
    private var tap: CGFloat { min(scaledTap, 64) }

    var body: some View {
        HStack(spacing: 8) {
            Button(action: onMenu) {
                HStack(spacing: 8) {
                    Image(systemName: "square.grid.2x2").font(.system(size: 18, weight: .semibold))
                    // the big sizes keep the grid icon (the label is the button's name for a screen reader and its long-press name)
                    if !dts.isAccessibilitySize { GudiText(S.appDockMenu, 16, 700).lineLimit(1).minimumScaleFactor(0.8) }
                }
                .foregroundStyle(g.onInk)
                .padding(.horizontal, 18).frame(height: tap)
                .background(Capsule().fill(g.ink))
            }
            .buttonStyle(.plain)
            .overlay(alignment: .topTrailing) { PushCount(n: menuCount, ring: g.surf).offset(y: -6) }
            .nameHold(S.appDockMenu, action: onMenu)
            .hintTarget("menu")
            .accessibilityLabel(menuCount > 0 ? S.appPushDotA11y(count: menuCount) : S.appSrDockVillage)
            .onChange(of: menuCount) { old, new in
                // one polite announcement when requests appear while the screen is open
                if old == 0 && new > 0 { UIAccessibility.post(notification: .announcement, argument: S.appPushDotA11y(count: new)) }
            }

            if let runsView { runsView.accessibilityLabel(S.appSrDockFind).hintTarget("find") } else {
            Button(action: onRuns) {
                HStack(spacing: 8) {
                    Image(systemName: "figure.skiing.downhill").font(.system(size: 18, weight: .semibold))
                    // the big sizes keep the icon and the count (the label is the button's name for a screen reader)
                    if !dts.isAccessibilitySize { GudiText(S.appRunsButton, 16, 600).lineLimit(1) }
                    if runsCount > 0 { GudiNumber("\(runsCount)", 15, weight: 600).foregroundStyle(g.ink2) }
                }
                .foregroundStyle(g.ink)
                .frame(maxWidth: .infinity, minHeight: tap)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(S.appSrDockFind)
            .hintTarget("find")
            }

            if let recordView { recordView.nameHold(S.appRecSign, action: onRecord).hintTarget("rec") } else {
            Button(action: onRecord) {
                ZStack {
                    Circle().fill(recording ? Color.red : g.acc)
                    Circle().fill(.white).frame(width: 14, height: 14)
                }
                .frame(width: tap, height: tap)
            }
            .buttonStyle(.plain)
            .nameHold(S.appRecSign, action: onRecord)
            .accessibilityLabel(S.appSrDockRec)
            .hintTarget("rec")
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 8)
        .frame(minHeight: 64)
        .glassSurface(radius: 32)
    }
}
