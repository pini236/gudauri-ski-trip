import SwiftUI
import UIKit
import UserNotifications
import GudiDomain

/// Push to a group admin on a join request (docs/ARCHITECTURE.md M-16; canvas page `push`, PU1 to PU15). APNs direct, no
/// Firebase: the system hands the device token to `PushAppDelegate`, which hands it here; the token goes to the server
/// (`register_push_token`) on every start while notifications are allowed and someone who runs a group is signed in, and
/// back (`unregister_push_token`) on sign-out and when notifications are turned off. The token is never logged or measured.
///
/// Also the in-app count (Round 2): the requests waiting in the groups I run, for the dock's menu button, the menu's group
/// tile and the Members tab. It works with no push, no keys and for an admin who said no.
@MainActor @Observable
final class PushCenter {
    static let shared = PushCenter()

    /// The phone's notification permission as last read.
    private(set) var permission: PushRules.Permission = .notDetermined
    /// Requests waiting, per group I run (a group I only belong to is not here).
    private(set) var pending: [String: Int] = [:]
    /// PU1 is up (the group sheet shows it).
    var asking = false
    /// A tapped alert: the shell opens this group on Members, with the box's ring (PU5).
    var openGroup: String?
    /// The group whose requests box rings once when it shows (set by a tapped alert, cleared by the box).
    var ringGroup: String?

    var total: Int { PushRules.pendingForAdmin(pending.map { PushRules.GroupPending(groupId: $0.key, admin: true, pending: $0.value) }) }
    /// The first group with requests waiting (the group tile opens it on Members).
    var firstPendingGroup: String? { pending.filter { $0.value > 0 }.keys.sorted().first }
    var runsAGroup: Bool { !pending.isEmpty }

    private let tokens: PushTokens
    /// Our own question so far (PushRules.Asked), kept on the phone.
    private(set) var asked: PushRules.Asked = PushRules.Asked(rawValue: UserDefaults.standard.string(forKey: "push.asked") ?? "") ?? .never
    private func setAsked(_ a: PushRules.Asked) { asked = a; UserDefaults.standard.set(a.rawValue, forKey: Self.askedKey) }
    /// The requests box's row (PU2, PU3).
    func row(admin: Bool) -> PushRules.Row { PushRules.row(admin: admin, asked: asked, permission: permission) }
    private static let tokenKey = "push.token", askedKey = "push.asked"

    private init() {
        #if DEBUG
        let env = PushRules.env(debug: true)
        #else
        let env = PushRules.env(debug: false)
        #endif
        tokens = PushTokens(client: ServicePushClient(), env: env, saved: UserDefaults.standard.string(forKey: Self.tokenKey),
                            save: Self.saveToken)
    }

    /// Built outside the main actor: the actor calls it from its own executor.
    nonisolated static func saveToken(_ t: String?) {
        if let t { UserDefaults.standard.set(t, forKey: "push.token") } else { UserDefaults.standard.removeObject(forKey: "push.token") }
    }

    // MARK: start, token

    /// On every start and return to the app: the permission, the count, and (allowed, signed in, running a group) a fresh
    /// token request. Notifications turned off in the settings: the server forgets this phone.
    func refresh() async {
        permission = await Self.readPermission()
        await refreshPending()
        if permission == .denied { await tokens.forget(); return }
        if PushRules.register(hasToken: true, permission: permission, asked: asked, adminAny: runsAGroup), signedIn, !GroupService.shared.fake {
            UIApplication.shared.registerForRemoteNotifications()
        }
    }

    /// The count from the server (kept as it was when there is no answer).
    func refreshPending() async {
        guard signedIn else { pending = [:]; return }
        if let list = try? await GroupService.shared.api.adminPending() {
            pending = Dictionary(list.map { ($0.groupId, $0.pending) }, uniquingKeysWith: { a, _ in a })
        }
    }

    /// The group sheet knows its own requests at once (Realtime): it keeps the count in step with it.
    func seen(groupId: String, admin: Bool, requests: Int) {
        if admin { if pending[groupId] != requests { pending[groupId] = requests } } else if pending[groupId] != nil { pending[groupId] = nil }
    }

    /// From `PushAppDelegate`: the system gave this phone a token.
    func gotToken(_ hex: String) async {
        await tokens.got(hex, signedIn: signedIn, granted: PushRules.register(hasToken: true, permission: permission, asked: asked, adminAny: runsAGroup))
    }

    /// Sign-out or account deletion, before the session goes: the server forgets the token, the phone the count.
    func forget() async {
        await tokens.forget()
        asking = false
        pending = [:]
    }

    private var signedIn: Bool { GroupService.shared.api.me() != nil }

    // MARK: the ask (PU1 to PU3)

    /// The permission alone (the requests box reads it when it shows, for its row).
    func checkPermission() async { permission = await Self.readPermission() }

    /// Right after an admin approves or declines a request: once, our sheet (or nothing when already allowed).
    func afterDecision(admin: Bool) async {
        permission = await Self.readPermission()
        switch PushRules.askAfterDecision(admin: admin, asked: asked, permission: permission) {
        case .sheet: asking = true
        case .already:
            setAsked(.yes)
            Telemetry.shared.event("notif_permission", ["state": "already"])
            if !GroupService.shared.fake { UIApplication.shared.registerForRemoteNotifications() }
        case .blocked: setAsked(.skipped)
        case .none: break
        }
    }

    /// PU1's "turn on alerts", or PU2's "turn on": the phone's own question, then the token.
    func turnOn() async {
        asking = false
        setAsked(.yes)
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        permission = await Self.readPermission()
        Telemetry.shared.event("notif_permission", ["state": PushRules.eventState(asked: permission, skipped: false)])
        if permission == .granted, !GroupService.shared.fake { UIApplication.shared.registerForRemoteNotifications() }
    }

    /// PU1's "not now": never asked again on its own; the quiet row stays (PU2).
    func notNow() {
        asking = false
        setAsked(.skipped)
        Telemetry.shared.event("notif_permission", ["state": "skipped"])
    }

    // MARK: the tap (PU5)

    func open(_ groupId: String) {
        ringGroup = groupId
        openGroup = groupId
        Task { await refreshPending() }
    }

    private static func readPermission() async -> PushRules.Permission {
        #if DEBUG
        switch UserDefaults.standard.string(forKey: "qa.push") {
        case "off": shared.asked = .skipped; return .notDetermined
        case "blocked": shared.asked = .skipped; return .denied
        case "ask", "ring": return .notDetermined
        case "on", "count": return .granted
        default: break
        }
        #endif
        switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
        case .authorized, .provisional, .ephemeral: return .granted
        case .denied: return .denied
        default: return .notDetermined
        }
    }
}

/// `register_push_token` and `unregister_push_token` through the app's one door to the server.
struct ServicePushClient: PushTokenClient {
    func register(token: String, env: String) async throws { try await Self.reg(token, env) }
    func unregister(token: String) async throws { try await Self.unreg(token) }
    @MainActor private static func reg(_ t: String, _ e: String) async throws { try await GroupService.shared.api.registerPushToken(t, env: e) }
    @MainActor private static func unreg(_ t: String) async throws { try await GroupService.shared.api.unregisterPushToken(t) }
}

/// The system's answer to `registerForRemoteNotifications` (UIKit calls these on the main thread). The token is passed on as
/// hex and never printed; a failure (no `aps-environment` in a simulator or an unsigned build) is ignored.
final class PushAppDelegate: NSObject, UIApplicationDelegate {
    /// The notification delegate is set at launch, so a tap that started the app (cold) is not lost; `Reminders.attach` then
    /// gives it the app model, and the push tap needs none (it goes through `PushCenter.open`).
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = Reminders.Delegate.shared
        return true
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        let hex = PushRules.hex(deviceToken)
        Task { @MainActor in await PushCenter.shared.gotToken(hex) }
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {}
}
