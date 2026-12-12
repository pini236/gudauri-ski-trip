import SwiftUI
import GudiDomain

/// The ski day's windows in the redesign (Android's `DayStart.kt` L01, `DayDialogs.kt` X01 and X02, `Far.kt` FarSheet):
/// the first-time sheet before the system's location question, "the day was cut", "before recording" (blocked) and
/// "far from the mountain". Hosted by the shell as sheets; texts are the existing keys.

private struct DaySheetFrame<Content: View>: View {
    var handle = true
    @ViewBuilder let content: Content
    @Environment(\.gudi) private var g
    var body: some View {
        VStack(spacing: 12) {
            if handle { Capsule().fill(g.line).frame(width: 38, height: 5).accessibilityHidden(true) }
            content
        }
        .padding(.horizontal, 18).padding(.top, 10).padding(.bottom, 18)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(g.surf)
    }
}

private struct DayMain: View {
    let text: String
    var quiet = false
    let action: () -> Void
    @Environment(\.gudi) private var g
    var body: some View {
        Button(action: action) {
            GudiText(text, 16, 700).foregroundStyle(quiet ? g.ink : g.onAcc).multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(Capsule().fill(quiet ? Color.clear : g.acc))
                .overlay(Capsule().stroke(quiet ? g.line : Color.clear, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

private struct DayHead: View {
    let symbol: String
    var body: some View {
        Image(systemName: symbol).font(.system(size: 24, weight: .regular))
            .frame(width: 52, height: 52).background(Circle().fill(Color.primary.opacity(0.08))).accessibilityHidden(true)
    }
}

/// L01: what the day records, that it stays on the phone, which permission is enough, all day or one descent.
struct DayStartSheet: View {
    var single = false
    let onGo: (Bool) -> Void
    let onLater: () -> Void
    @State private var one = false
    @Environment(\.gudi) private var g
    private let violet = Color(red: 0.486, green: 0.31, blue: 0.878)

    var body: some View {
        DaySheetFrame {
            GudiText(S.appRecFirstTitle, 24, 700).foregroundStyle(g.ink).frame(maxWidth: .infinity, alignment: .leading).accessibilityAddTraits(.isHeader)
            line(S.appRecFirstText, "iphone.gen3", bold: false)
            line(S.appRecPermLocal, "lock", bold: true)
            line(S.appRecPermOk, "mappin.and.ellipse", bold: true)
            HStack(spacing: 10) {
                tile(false, S.appRecAll, S.appStartAllSub, "clock")
                tile(true, S.appRecOne, S.appStartOneSub, "arrow.down.right")
            }
            Button { UIImpactFeedbackGenerator(style: .medium).impactOccurred(); onGo(one) } label: {
                HStack(spacing: 10) {
                    Circle().fill(Color(red: 0.9, green: 0.2, blue: 0.18)).frame(width: 8, height: 8).padding(2).background(Circle().fill(.white))
                    GudiText(S.appRecFirstGo, 16, 700).foregroundStyle(.white)
                }
                .frame(maxWidth: .infinity, minHeight: 52).background(Capsule().fill(violet))
            }
            .buttonStyle(.plain)
            Button(action: onLater) { GudiText(S.appRecFirstLater, 15, 400).foregroundStyle(g.ink2).frame(maxWidth: .infinity, minHeight: 44) }
                .buttonStyle(.plain)
        }
        .onAppear { one = single }
    }

    private func line(_ t: String, _ icon: String, bold: Bool) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 16)).foregroundStyle(violet)
                .frame(width: 34, height: 34).background(Circle().fill(violet.opacity(0.12))).accessibilityHidden(true)
            GudiText(t, 14, bold ? 700 : 400).foregroundStyle(g.ink).frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func tile(_ on: Bool, _ title: String, _ sub: String, _ icon: String) -> some View {
        let sel = one == on
        return Button { UIImpactFeedbackGenerator(style: .light).impactOccurred(); one = on } label: {
            VStack(alignment: .leading, spacing: 4) {
                Image(systemName: icon).font(.system(size: 18, weight: .semibold)).foregroundStyle(violet)
                GudiText(title, 16, 700).foregroundStyle(g.ink)
                GudiText(sub, 12.5, 400).foregroundStyle(g.ink2).multilineTextAlignment(.leading)
            }
            .padding(12).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(sel ? violet.opacity(0.08) : .clear))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(sel ? violet : g.line, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(sel ? [.isSelected] : [])
    }
}

/// X02: what is in the way of recording, and the way to the settings.
struct DayBlockedSheet: View {
    let precise: Bool
    let onSettings: () -> Void
    @Environment(\.gudi) private var g
    var body: some View {
        DaySheetFrame {
            DayHead(symbol: "lock")
            GudiText(S.appRecPermTitle, 21, 700).foregroundStyle(g.ink).multilineTextAlignment(.center).accessibilityAddTraits(.isHeader)
            GudiText(precise ? S.appRecErrPrecise : S.appRecErrPerm, 14.5, 400).foregroundStyle(g.ink2).multilineTextAlignment(.center)
            DayMain(text: S.appRecSettings, action: onSettings)
        }
    }
}

/// X01: a day the phone cut short; go on with it, or close it. No handle, no swipe: both answers always seen.
struct DayCutSheet: View {
    let onResume: () -> Void
    let onClose: () -> Void
    @Environment(\.gudi) private var g
    var body: some View {
        DaySheetFrame(handle: false) {
            DayHead(symbol: "pause.circle")
            GudiText(S.appRecCutTitle, 21, 700).foregroundStyle(g.ink).multilineTextAlignment(.center).accessibilityAddTraits(.isHeader)
            GudiText(S.appRecCutText, 14.5, 400).foregroundStyle(g.ink2).multilineTextAlignment(.center)
            DayMain(text: S.appRecCutGo, action: onResume)
            DayMain(text: S.appRecCutClose, quiet: true, action: onClose)
        }
        .interactiveDismissDisabled()
    }
}

/// Far from the mountain, before the day starts: the sample day, or record anyway.
struct DayFarSheet: View {
    let lat: Double
    let lon: Double
    let onSample: () -> Void
    let onAnyway: () -> Void
    @Environment(\.gudi) private var g
    @Environment(\.locale) private var locale
    var body: some View {
        let km = "\u{2066}" + FarRules.formatKm(FarRules.km(lat: lat, lon: lon), locale: locale) + "\u{2069}"
        DaySheetFrame {
            Image(systemName: "location.north.fill").font(.system(size: 24)).foregroundStyle(g.acc)
                .rotationEffect(.degrees(FarRules.arrow(bearing: FarRules.bearing(lat: lat, lon: lon), heading: nil)))
                .frame(width: 56, height: 56).background(Circle().fill(g.acc.opacity(0.12))).accessibilityHidden(true)
            GudiText(S.appFarTitle(resort: S.commonSiteName, km: km), 21, 700).foregroundStyle(g.ink).multilineTextAlignment(.center).accessibilityAddTraits(.isHeader)
            GudiText(S.appFarRecSub, 13.5, 400).foregroundStyle(g.ink2).multilineTextAlignment(.center)
            DayMain(text: S.appFarSample, action: onSample)
            Button(action: onAnyway) { GudiText(S.appFarRecAnyway, 15, 700).foregroundStyle(g.acc).frame(maxWidth: .infinity, minHeight: 44) }.buttonStyle(.plain)
        }
    }
}
