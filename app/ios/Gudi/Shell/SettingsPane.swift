import SwiftUI
import GudiDomain

/// The settings pane of the new shell (ledger I-9, I-10, I-11), as Android's `SettingsScreen` (`LivePeople.kt`, `PLayer.Settings`):
/// sound and haptics, display, language (opens `LangSheet`), usage reporting with "what is collected" (the privacy page), and
/// "show the hints again" and the reset of the game bests. About is its own row in the Me sheet and stays the old screen for now.
struct SettingsPane: View {
    var onBack: () -> Void
    var onLanguage: () -> Void
    var onHintsAgain: () -> Void
    /// Group live location: the sharing sheet (`GL27`), shown while I am in a group.
    var onLiveShares: (() -> Void)? = nil

    @Environment(\.gudi) private var c
    @Environment(\.ski) private var ski
    @Environment(\.openURL) private var openURL
    @AppStorage("sound") private var sound = true
    @AppStorage("haptics") private var haptics = true
    @AppStorage("dayNight") private var modeRaw = DayNight.Mode.auto.rawValue
    @AppStorage("lang") private var langRaw = ""
    @State private var analytics = Telemetry.enabled
    @State private var armed = false
    @State private var done = false

    private var mode: DayNight.Mode { DayNight.Mode(rawValue: modeRaw) ?? .auto }

    var body: some View {
        ZStack(alignment: .top) {
            c.bg.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Button(action: onBack) { Image(systemName: "chevron.backward").foregroundStyle(c.ink).frame(width: 44, height: 44).flipsForRightToLeftLayoutDirection(true) }
                        .accessibilityLabel(S.appGBack)
                    GudiText(S.aboutSettings, 21, 700).foregroundStyle(c.ink)
                    Spacer()
                }
                .padding(.horizontal, 8)
                ScrollView {
                    VStack(spacing: 20) {
                        box {
                            toggle(S.aboutSound, S.aboutSoundSub, "speaker.wave.2", $sound, "sound"); PeopleDivider()
                            toggle(S.aboutHaptics, nil, "iphone.radiowaves.left.and.right", $haptics, "haptics")
                        }
                        box { display }
                        box {
                            Button(action: onLanguage) {
                                PeopleRow(title: S.aboutLanguage, sub: langRaw.isEmpty ? S.appSetLangAuto : nil, lead: { icon("globe") }) {
                                    HStack(spacing: 6) {
                                        GudiText(ski.type.lang.name, 13.5, 400).foregroundStyle(c.ink2)
                                        Image(systemName: "chevron.forward").font(.system(size: 13, weight: .semibold)).foregroundStyle(c.ink2).flipsForRightToLeftLayoutDirection(true)
                                    }
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                        if let onLiveShares, !LiveLoc.shared.groups.isEmpty {
                            box {
                                Button(action: onLiveShares) {
                                    PeopleRow(title: S.appLocSheetTitle, sub: S.appLocSheetSub(n: String(LiveLoc.shared.activeGroups.count), m: String(LiveLoc.shared.groups.count)),
                                              lead: { icon("location") }) {
                                        Image(systemName: "chevron.forward").font(.system(size: 13, weight: .semibold)).foregroundStyle(c.ink2).flipsForRightToLeftLayoutDirection(true)
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        box {
                            toggle(S.aboutAnalytics, analytics ? S.aboutAnalyticsOn : S.aboutAnalyticsOff, "chart.bar", $analytics, nil); PeopleDivider()
                            Button { openURL(Site.privacy(ski.type.lang)) } label: {
                                PeopleRow(title: S.aboutAnalyticsWhat, lead: { EmptyView() }) {
                                    Image(systemName: "chevron.forward").font(.system(size: 13, weight: .semibold)).foregroundStyle(c.ink2).flipsForRightToLeftLayoutDirection(true)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                        box {
                            Button(action: onHintsAgain) {
                                PeopleRow(title: S.appHintsAgain, lead: { icon("lightbulb") }) { EmptyView() }.contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            PeopleDivider()
                            Button(action: reset) {
                                PeopleRow(title: done ? S.aboutResetDone : armed ? S.aboutResetConfirm : S.aboutReset, danger: armed, lead: { EmptyView() }) { EmptyView() }
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 12).padding(.bottom, 24)
                }
            }
        }
        .onAppear { analytics = Telemetry.enabled }
        .onChange(of: analytics) { _, v in if v != Telemetry.enabled { Telemetry.shared.setEnabled(v) } }
        .task(id: armed) { if armed { try? await Task.sleep(for: .seconds(4)); armed = false } }
    }

    private var display: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                icon("circle.lefthalf.filled")
                GudiText(S.aboutDisplay, 15.5, 500).foregroundStyle(c.ink)
            }
            if mode == .auto { GudiText(S.appSetDisplayAuto, 12.5, 400).foregroundStyle(c.ink2) }
            HStack(spacing: 0) {
                ForEach([(DayNight.Mode.auto, S.daynightModeAuto), (.day, S.daynightModeDay), (.night, S.daynightModeNight)], id: \.0) { m, label in
                    let on = m == mode
                    Button {
                        modeRaw = m.rawValue
                        Telemetry.shared.event("theme_set", ["mode": m.rawValue])
                    } label: {
                        GudiText(label, 13.5, 700).foregroundStyle(on ? c.onAcc : c.ink)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(Capsule().fill(on ? c.acc : .clear))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            .background(Capsule().fill(c.line))
        }
        .padding(.vertical, 10)
    }

    private func toggle(_ title: String, _ sub: String?, _ symbol: String, _ on: Binding<Bool>, _ key: String?) -> some View {
        Toggle(isOn: on) {
            HStack(spacing: 12) {
                icon(symbol)
                VStack(alignment: .leading, spacing: 2) {
                    GudiText(title, 15.5, 500).foregroundStyle(c.ink)
                    if let sub { GudiText(sub, 12.5, 400).foregroundStyle(c.ink2) }
                }
            }
        }
        .tint(c.good)
        .frame(minHeight: 54)
        .onChange(of: on.wrappedValue) { _, v in if let key { Telemetry.shared.event("settings_change", ["setting": key, "on": v]) } }
    }

    private func icon(_ name: String) -> some View {
        Image(systemName: name).font(.system(size: 18)).foregroundStyle(c.ink).frame(width: 36, height: 36).background(Circle().fill(c.line)).accessibilityHidden(true)
    }

    private func box<V: View>(@ViewBuilder _ body: () -> V) -> some View {
        VStack(spacing: 0) { body() }.padding(.horizontal, 16).padding(.vertical, 4).glassSurface(radius: 22)
    }

    private func reset() {
        if armed { armed = false; done = true; Bests.reset(); Telemetry.shared.event("best_reset"); Fx.shared.click(0.8) }
        else { armed = true; done = false; Fx.shared.tick(0.5) }
    }
}
