import SwiftUI
import UIKit

/// About in the new shell (ledger I-9/I-11), as Android's `AboutScreen` (`LivePeople.kt`): name, version and "unofficial", the
/// builder, where the data comes from (with the credits the licences ask for), privacy, support and the licences page.
/// Replaces the old `AboutScreen` page; the settings are in `SettingsPane`.
struct AboutPane: View {
    var onBack: () -> Void

    @Environment(\.gudi) private var c
    @Environment(\.ski) private var ski
    @Environment(\.openURL) private var openURL
    @State private var licenses = false

    var body: some View {
        ZStack(alignment: .top) {
            c.bg.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Button(action: onBack) { Image(systemName: "chevron.backward").foregroundStyle(c.ink).frame(width: 44, height: 44).flipsForRightToLeftLayoutDirection(true) }
                        .accessibilityLabel(S.appGBack)
                    GudiText(S.appAboutTitle, 21, 700).foregroundStyle(c.ink)
                    Spacer()
                }
                .padding(.horizontal, 8)
                ScrollView {
                    VStack(spacing: 20) {
                        VStack(spacing: 4) {
                            GudiText("Gudi", 44, 700).foregroundStyle(c.ink)
                            GudiText(S.appAboutVersion(v: Self.version), 13.5, 400).foregroundStyle(c.ink2)
                                // hidden: marks this phone as internal for the measurement (is_internal), no visible text
                                .onLongPressGesture(minimumDuration: 1.5) {
                                    Telemetry.isInternal.toggle()
                                    UINotificationFeedbackGenerator().notificationOccurred(Telemetry.isInternal ? .success : .warning)
                                }
                            GudiText(S.aboutUnofficial, 13.5, 400).foregroundStyle(c.ink2).multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        box {
                            link(S.aboutBuilderName, S.aboutWho, "GitHub", "https://github.com/pini236")
                        }
                        box {
                            GudiText(S.appAboutDataTitle, 12.5, 700).foregroundStyle(c.ink2).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 12).padding(.bottom, 4)
                            link(S.aboutCreditOsmLabel, "© " + S.aboutCreditOsmLink + " · ODbL", nil, "https://www.openstreetmap.org/copyright"); PeopleDivider()
                            link(S.aboutCreditTerrainLabel, S.aboutCreditTerrain, nil, nil); PeopleDivider()
                            link(S.aboutCreditWeatherLabel, "Open-Meteo · CC BY 4.0", nil, "https://open-meteo.com/"); PeopleDivider()
                            link(S.aboutCreditTearLabel, S.aboutCreditLicensed(link: S.aboutCreditTearLink, license: "CC BY 4.0"), nil, "https://freesound.org/people/everythingsounds/sounds/198233/"); PeopleDivider()
                            link(S.aboutCreditCardsLabel, S.aboutCreditLicensed(link: "Kenney", license: "CC0"), nil, "https://kenney.nl/assets/casino-audio"); PeopleDivider()
                            link(S.aboutCreditFontsLabel, S.appAboutFonts, nil, nil); PeopleDivider()
                            link(S.aboutCreditVideosLabel, S.appAboutCreditVideos, nil, nil)
                            GudiText(S.aboutCreditMta, 12.5, 400).foregroundStyle(c.ink2).frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 10)
                        }
                        box {
                            row(S.appAboutPrivacy, S.appRecSavedNote) { openURL(Site.privacy(ski.type.lang)) }; PeopleDivider()
                            row(S.aboutSupport, nil) { openURL(Site.support(ski.type.lang)) }; PeopleDivider()
                            row(S.appLicensesRow, S.appLicensesSub) { licenses = true }
                        }
                    }
                    .padding(.horizontal, 12).padding(.bottom, 24)
                }
            }
        }
        .sheet(isPresented: $licenses) {
            NavigationStack { LicensesScreen().background(ski.colors.snow) }
                .environment(\.ski, ski)
        }
        #if DEBUG
        .task { if UserDefaults.standard.string(forKey: "qaRoute")?.hasSuffix(":licenses") == true { try? await Task.sleep(for: .seconds(1.2)); licenses = true } }
        #endif
    }

    private func box<V: View>(@ViewBuilder _ body: () -> V) -> some View {
        VStack(spacing: 0) { body() }.padding(.horizontal, 16).padding(.vertical, 4).glassSurface(radius: 22)
    }

    private func link(_ title: String, _ sub: String, _ end: String?, _ url: String?) -> some View {
        Button { if let url, let u = URL(string: url) { openURL(u) } } label: {
            PeopleRow(title: title, sub: sub, lead: { EmptyView() }) {
                if let end { GudiText(end, 13.5, 400).foregroundStyle(c.ink2) }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain).disabled(url == nil)
    }

    private func row(_ title: String, _ sub: String?, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            PeopleRow(title: title, sub: sub, lead: { EmptyView() }) {
                Image(systemName: "chevron.forward").font(.system(size: 13, weight: .semibold)).foregroundStyle(c.ink2).flipsForRightToLeftLayoutDirection(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// "0.1 (123)": the version and the build (the build number never resets, R-8).
    static var version: String {
        let i = Bundle.main.infoDictionary
        return "\(i?["CFBundleShortVersionString"] as? String ?? "?") (\(i?["CFBundleVersion"] as? String ?? "?"))"
    }
}

/// The hairline the licences page uses.
struct AboutRule: View {
    @Environment(\.ski) private var ski
    var body: some View { Rectangle().fill(ski.colors.rule).frame(height: 1) }
}
