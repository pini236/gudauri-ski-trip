import SwiftUI
import CoreLocation
import GudiDomain

/// NM1, NM3 (A-064, A-065): the card under the top pill when "where am I" finds the phone outside the model: an arrow toward Gudauri,
/// "Gudauri · 1,430 km from here" and the line under it. Six seconds or until a touch; announced once. No dot is ever drawn
/// outside the model. The arrow is a real direction: it never mirrors in right-to-left languages.
struct FarCard: View {
    let seen: ShellState.FarSeen
    let onGone: () -> Void
    @Environment(\.gudi) private var g
    @Environment(\.locale) private var locale
    @State private var heading = HeadingSource()

    var body: some View {
        let km = "\u{2066}" + FarRules.formatKm(FarRules.km(lat: seen.lat, lon: seen.lon), locale: locale) + "\u{2069}"
        let sr = S.appSrFar(resort: S.commonSiteName, km: km)
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(g.acc.opacity(0.12))
                Image(systemName: "location.north.fill").font(.system(size: 20)).foregroundStyle(g.acc)
                    .rotationEffect(.degrees(FarRules.arrow(bearing: FarRules.bearing(lat: seen.lat, lon: seen.lon), heading: heading.degrees)))
            }
            .frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 2) {
                GudiText(S.appFarTitle(resort: S.commonSiteName, km: km), 16, 700).foregroundStyle(g.ink)
                GudiText(S.appFarWhereSub, 13, 400).foregroundStyle(g.ink2)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10).padding(.vertical, 8)
        .frame(maxWidth: .infinity, minHeight: 60)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(g.surf))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(g.line, lineWidth: 1))
        .shadow(color: .black.opacity(0.12), radius: 10, y: 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(sr)
        .onAppear { heading.start(); UIAccessibility.post(notification: .announcement, argument: sr) }
        .onDisappear { heading.stop() }
        .task(id: seen) { try? await Task.sleep(for: .milliseconds(FarRules.cardMs)); onGone() }
    }
}

/// The compass heading while the card is shown (the system's heading, no extra permission asked here: with no heading the arrow points
/// to north-up). Nothing is kept.
@MainActor
@Observable
final class HeadingSource: NSObject, CLLocationManagerDelegate {
    var degrees: Double?
    @ObservationIgnored private let lm = CLLocationManager()

    func start() {
        guard CLLocationManager.headingAvailable() else { return }
        lm.delegate = self
        lm.startUpdatingHeading()
    }
    func stop() { lm.stopUpdatingHeading(); degrees = nil }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateHeading h: CLHeading) {
        let d = h.trueHeading >= 0 ? h.trueHeading : h.magneticHeading
        Task { @MainActor in self.degrees = d }
    }
}
