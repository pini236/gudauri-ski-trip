import SwiftUI
import GudiDomain

/// The ski day's windows in the redesign (Android's `DayStart.kt` L01, `DayDialogs.kt` X01 and X02, `Far.kt` FarSheet):
/// the recording card with the line on what is saved with us (RecordStart.swift decides when), "the day was cut", "before recording" (blocked) and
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

/// The recording card (boards DD70 to DD89, Android's `DayStart` and `SavedCard`): what is saved with us, the way to the
/// policy, and the two answers. `.start` (before that L01) also says what the day records and which permission is enough, and
/// asks for all day or one descent. The line, the link and the buttons are a fixed foot; the rest scrolls above it when the
/// text is large (DD76, DD83).
struct RecordCardSheet: View {
    let card: Disclosure.Card
    var single = false
    /// A button that goes on: whether it accepts, and one descent.
    let onAnswer: (_ accept: Bool, _ oneDescent: Bool) -> Void
    let onClose: () -> Void
    @State private var one = false
    @State private var bodyHeight: CGFloat = 0
    @State private var footHeight: CGFloat = 0
    @State private var seenHeight: CGFloat = 0
    @Environment(\.gudi) private var g
    @Environment(\.colorScheme) private var scheme
    @Environment(\.openURL) private var openURL
    private let violet = Color(red: 0.486, green: 0.31, blue: 0.878)
    /// #7C4FE0 by day, #B99CFF at night.
    private var link: Color { scheme == .dark ? Color(red: 0.725, green: 0.612, blue: 1) : violet }
    private var scrolls: Bool { bodyHeight > seenHeight + 1 }

    var body: some View {
        VStack(spacing: 0) {
            Capsule().fill(g.line).frame(width: 38, height: 5).accessibilityHidden(true)
            ScrollView {
                top.padding(.vertical, 12).background(height { bodyHeight = $0 })
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(maxHeight: bodyHeight)
            .background(height { seenHeight = $0 })
            VStack(spacing: 0) {
                // the foot's edge, only while something scrolls under it
                Rectangle().fill(scrolls ? g.line : .clear).frame(height: 1).padding(.bottom, scrolls ? 10 : 0).accessibilityHidden(true)
                foot
            }
            .fixedSize(horizontal: false, vertical: true)
            .layoutPriority(1)
            .background(height { footHeight = $0 })
        }
        .padding(.horizontal, 18).padding(.top, 10).padding(.bottom, 18)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(g.surf)
        .onAppear { one = single }
        .escapeAction(onClose)
        // as tall as what is in it, up to the whole screen
        .presentationDetents([.height(bodyHeight + footHeight > 0 ? bodyHeight + footHeight + 33 : 420)])
    }

    @ViewBuilder private var top: some View {
        VStack(spacing: 12) {
            GudiText(card == .start ? S.appRecFirstTitle : S.appRecSign, 24, 700).foregroundStyle(g.ink)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading).accessibilityAddTraits(.isHeader)
            if card == .start {
                line(S.appRecFirstText, "iphone.gen3", bold: false)
                line(S.appRecPermOk, "mappin.and.ellipse", bold: true)
                HStack(spacing: 10) {
                    tile(false, S.appRecAll, S.appStartAllSub, "clock")
                    tile(true, S.appRecOne, S.appStartOneSub, "arrow.down.right")
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var foot: some View {
        VStack(alignment: .leading, spacing: 0) {
            GudiText(S.appRecSavedNote, 14, 400).foregroundStyle(g.ink).lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading)
            // opens in the browser; the card stays open under it
            Button { openURL(Site.privacy(Strings.shared.lang)) } label: {
                GudiText(S.appAboutPrivacy, 14, 700).foregroundStyle(link).underline().frame(minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain).accessibilityAddTraits(.isLink)
            Button { UIImpactFeedbackGenerator(style: .medium).impactOccurred(); onAnswer(true, one) } label: {
                HStack(spacing: 10) {
                    if card == .start {
                        Circle().fill(Color(red: 0.9, green: 0.2, blue: 0.18)).frame(width: 8, height: 8).padding(2).background(Circle().fill(.white))
                    }
                    GudiText(card == .start ? S.appRecFirstGo : S.appRecSavedOk, 16, 700).foregroundStyle(.white).multilineTextAlignment(.center)
                }
                .padding(.horizontal, 12).padding(.vertical, 6)
                .frame(maxWidth: .infinity, minHeight: 52).background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(violet))
            }
            .buttonStyle(.plain)
            if card == .open {
                Button(action: onClose) {
                    GudiText(S.appRecFirstLater, 15, 400).foregroundStyle(g.ink2).frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain).padding(.top, 6)
            } else {
                // the recording starts and nothing of it is sent (DD86)
                Button { UIImpactFeedbackGenerator(style: .light).impactOccurred(); onAnswer(false, one) } label: {
                    GudiText(S.appRecPhoneOnly, 16, 700).foregroundStyle(g.ink).multilineTextAlignment(.center)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(g.line, lineWidth: 1.5))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain).padding(.top, 10)
            }
        }
    }

    private func height(_ set: @escaping (CGFloat) -> Void) -> some View {
        GeometryReader { geo in Color.clear.onChange(of: geo.size.height, initial: true) { _, h in set(h) } }
    }

    private func line(_ t: String, _ icon: String, bold: Bool) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 16)).foregroundStyle(link)
                .frame(width: 34, height: 34).background(Circle().fill(violet.opacity(scheme == .dark ? 0.28 : 0.12))).accessibilityHidden(true)
            GudiText(t, 14, bold ? 700 : 400).foregroundStyle(g.ink).fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func tile(_ on: Bool, _ title: String, _ sub: String, _ icon: String) -> some View {
        let sel = one == on
        return Button { UIImpactFeedbackGenerator(style: .light).impactOccurred(); one = on } label: {
            VStack(alignment: .leading, spacing: 4) {
                Image(systemName: icon).font(.system(size: 18, weight: .semibold)).foregroundStyle(violet).frame(height: 22)
                GudiText(title, 16, 700).foregroundStyle(g.ink).multilineTextAlignment(.leading)
                GudiText(sub, 12.5, 400).foregroundStyle(g.ink2).multilineTextAlignment(.leading)
            }
            .padding(12).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(sel ? violet.opacity(0.08) : .clear))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(sel ? violet : g.line, lineWidth: 1.5))
            .contentShape(Rectangle())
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
