import SwiftUI
import UIKit
import GudiDomain

/// PU1: the reminders' ask sheet with the push texts, and a preview of the alert itself (the exact words the phone will show),
/// read by a screen reader as one image.
struct PushAskSheet: View {
    @Environment(\.gudi) private var g

    var body: some View {
        ScrollView {
            NotifAskSheet(onGo: { Task { await PushCenter.shared.turnOn() } }, onLater: { PushCenter.shared.notNow() },
                          title: S.appPushAskTitle, text: S.appPushAskText, go: S.appPushAskGo, after: S.appPushAskAfter,
                          preview: AnyView(preview))
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    /// A lock-screen banner, drawn plain: the app icon, the title and the body.
    private var preview: some View {
        let label: String = S.appPushAskPreviewA11y(text: S.appPushTitle + ". " + S.appPushBody)
        return HStack(alignment: .top, spacing: 10) {
            appIcon
            previewText
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(g.line.opacity(0.6)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityAddTraits(.isImage)
    }

    private var appIcon: some View {
        let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
        return shape.fill(g.acc).frame(width: 34, height: 34)
            .overlay(Image(systemName: "mountain.2.fill").font(.system(size: 15)).foregroundStyle(Color.white))
    }

    private var previewText: some View {
        VStack(alignment: .leading, spacing: 2) {
            GudiText(S.appPushTitle, 14, 700).foregroundStyle(g.ink)
            GudiText(S.appPushBody, 13.5, 400).foregroundStyle(g.ink2)
        }
    }
}

/// PU2 and PU3: the row at the bottom of the requests box for an admin while push is not on. "Off · turn on" goes straight to
/// the system's question; "off in the phone" opens the app's notification settings.
struct PushRow: View {
    let row: PushRules.Row
    @Environment(\.gudi) private var g

    var body: some View {
        switch row {
        case .none: EmptyView()
        case .off:
            Button { Task { await PushCenter.shared.turnOn() } } label: {
                line(icon: "bell", title: S.appPushRow, sub: S.appPushRowOff, action: S.appPushRowOn)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(S.appPushRowA11y)
            .accessibilityAddTraits(.isButton)
        case .blocked:
            Button { ReminderPermission.openSettings() } label: {
                line(icon: "bell.slash", title: S.appNotifOff, sub: S.appPushBlockedSub, action: S.locDeniedActionPhone)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(S.appNotifOff + ". " + S.locDeniedActionPhone)
            .accessibilityAddTraits(.isButton)
        }
    }

    private func line(icon: String, title: String, sub: String, action: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).foregroundStyle(g.ink2).frame(width: 24)
            VStack(alignment: .leading, spacing: 1) {
                GudiText(title, 14, 500).foregroundStyle(g.ink)
                GudiText(sub, 12.5, 400).foregroundStyle(g.ink2)
            }
            Spacer(minLength: 0)
            GudiText(action, 14.5, 700).foregroundStyle(g.acc)
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }
}

/// The count (Round 2): 22 pt, accent, ringed in the surface's colour, never red; "9+" from 10. Hidden from the screen reader
/// (the button or tile says it in words). Appears with a 150 ms scale; no animation with Reduce Motion.
struct PushCount: View {
    let n: Int
    var ring: Color
    @Environment(\.gudi) private var g
    @Environment(\.accessibilityReduceMotion) private var still
    @ScaledMetric(relativeTo: .caption) private var size: CGFloat = 22

    var body: some View {
        if let text = PushRules.badge(n, more: S.appPushDotMore) {
            GudiNumber(text, 12.5, weight: 700)
                .foregroundStyle(g.onAcc)
                .padding(.horizontal, text.count > 1 ? 5 : 0)
                .frame(minWidth: size, minHeight: size)
                .background(Capsule().fill(g.acc))
                .overlay(Capsule().stroke(ring, lineWidth: 2))
                .transition(still ? .identity : .scale.animation(.easeOut(duration: 0.15)))
                .accessibilityHidden(true)
        }
    }
}
