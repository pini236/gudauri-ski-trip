import SwiftUI
import UserNotifications
import GudiDomain

/// The reminders' question and the "off" state of the redesign (U01 and U03 of design/handoff/2026-11-23-redesign-edges):
/// our sheet explains before the system's question, at most twice and once per meetup (`NotifOffer`), and a reminder the
/// phone would not deliver (notifications off in the settings) shows a struck bell with the way to the settings. Nothing is
/// measured. The old `Reminders.sync` still asks the system by itself on the first due meetup; the shell owner turns that
/// off (skips its own request) when this flow is wired in.
@MainActor
enum ReminderPermission {
    private static let offeredKey = "notifOffered", countKey = "notifOffers"

    static func offered() -> Set<String> { Set(UserDefaults.standard.stringArray(forKey: offeredKey) ?? []) }
    static func count() -> Int { UserDefaults.standard.integer(forKey: countKey) }
    static func markOffered(_ id: String) {
        UserDefaults.standard.set(Array(offered().union([id])).sorted(), forKey: offeredKey)
        UserDefaults.standard.set(count() + 1, forKey: countKey)
    }

    /// The meetup (of those ahead with a reminder on) to offer for now, if the phone has not been asked yet.
    static func next(meetups: [String]) async -> String? {
        guard await status() == .notDetermined else { return nil }
        return NotifOffer.next(meetups: meetups, offered: offered(), count: count())
    }

    static func status() async -> UNAuthorizationStatus { await UNUserNotificationCenter.current().notificationSettings().authorizationStatus }

    /// "Notifications are off on the phone": denied in the settings.
    static func isOff() async -> Bool { await status() == .denied }

    /// The phone's own question, after our sheet's yes.
    static func ask() async { _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) }

    static func openSettings() {
        if let u = URL(string: UIApplication.openNotificationSettingsURLString) { UIApplication.shared.open(u) }
    }
}

/// U01: a bell, "remind you a quarter of an hour before?", one short line, "turn on reminders" and "not now", and a line
/// that the phone asks next.
struct NotifAskSheet: View {
    var onGo: () -> Void = {}
    var onLater: () -> Void = {}
    /// The push ask (PU1) reuses this sheet word for word in structure, with its own texts and a preview of the alert.
    var title: String? = nil
    var text: String? = nil
    var go: String? = nil
    var after: String? = nil
    var preview: AnyView? = nil
    @Environment(\.gudi) private var g

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "bell.fill").font(.system(size: 26)).foregroundStyle(g.acc).frame(width: 56, height: 56).background(Circle().fill(g.line)).accessibilityHidden(true)
            GudiText(title ?? S.appNotifAskTitle, 19, 700).foregroundStyle(g.ink).multilineTextAlignment(.center).accessibilityAddTraits(.isHeader)
            GudiText(text ?? S.appNotifAskText, 14.5, 400).foregroundStyle(g.ink2).multilineTextAlignment(.center)
            if let preview { preview }
            Button(action: onGo) { GudiText(go ?? S.appNotifAskGo, 16, 600).frame(maxWidth: .infinity) }.buttonStyle(GudiButtonStyle(kind: .primary))
            Button(action: onLater) { GudiText(S.appANotNow, 15, 600).foregroundStyle(g.ink).frame(maxWidth: .infinity, minHeight: 44) }.buttonStyle(.plain)
            GudiText(after ?? S.appNotifAskAfter, 12.5, 400).foregroundStyle(g.ink2).multilineTextAlignment(.center)
        }
        .padding(20)
    }
}

/// U03: under the next meetup's reminder row when the phone's notifications are off: a struck bell, what it means and a
/// link to the settings.
struct NotifOffRow: View {
    @Environment(\.gudi) private var g
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "bell.slash").foregroundStyle(g.ink2).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                GudiText(S.appNotifOff, 14, 500).foregroundStyle(g.ink)
                GudiText(S.appNotifOffSub, 12.5, 400).foregroundStyle(g.ink2)
            }
            Spacer(minLength: 0)
            Button { ReminderPermission.openSettings() } label: { GudiText(S.aboutSettings, 14.5, 700).foregroundStyle(g.acc).frame(minHeight: 44) }.buttonStyle(.plain)
        }
        .accessibilityElement(children: .combine)
    }
}
