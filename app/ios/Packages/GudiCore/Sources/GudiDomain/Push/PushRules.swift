import Foundation

/// Push to a group admin on a join request (docs/ARCHITECTURE.md M-16; canvas page `push`, PU1 to PU15;
/// design/handoff/2026-12-16-join-request-push/README.md): the rules behind the ask, the in-app count and the alert, apart
/// from how they are drawn. No UIKit, no SwiftUI, no system calls: the app hands in what it knows.
public enum PushRules {
    // MARK: the count (Round 2, PU11 to PU15)

    /// One group as the count sees it: am I its admin, and how many requests wait on it.
    public struct GroupPending: Sendable, Equatable {
        public var groupId: String, admin: Bool, pending: Int
        public init(groupId: String, admin: Bool, pending: Int) { self.groupId = groupId; self.admin = admin; self.pending = pending }
    }

    /// The one number for the dock's menu button, the group tile and (per group) the Members tab: the requests waiting in
    /// the groups I run. A group I am only a member of never counts (its requests are not mine to decide, and the server
    /// does not show them to me anyway). It means "waiting for you", not "unread": opening a screen does not clear it.
    public static func pendingForAdmin(_ groups: [GroupPending]) -> Int {
        groups.reduce(0) { $0 + ($1.admin ? max($1.pending, 0) : 0) }
    }

    /// The count on the dock and the tile icon: nothing for 0, the number up to 9, "9+" from 10 (`app.push_dot_more`).
    public static func badge(_ n: Int, more: String = "9+") -> String? {
        guard n > 0 else { return nil }
        return n > 9 ? more : String(n)
    }

    /// The group tile's line for an admin: a meetup now stays first, then the requests, then today's line (PU6, PU13).
    public enum TileLine: Sendable, Equatable { case meetNow(String), requests(Int), rest(String) }

    public static func tileLine(meetNow: String?, pending: Int, rest: String) -> TileLine {
        if let m = meetNow, !m.isEmpty { return .meetNow(m) }
        if pending > 0 { return .requests(pending) }
        return .rest(rest)
    }

    /// Q2 on PU00 (approved): a group with requests waiting opens on Members for its admin, from anywhere; else the
    /// usual opening tab (`PeopleRules.openingTab`).
    public static func openingTab(usual: String, admin: Bool, pending: Int) -> String {
        admin && pending > 0 ? "members" : usual
    }

    // MARK: the ask (PU1 to PU3); the shared cases are in tools/fixtures/push-rules.json

    /// What the phone's notification permission is, in the app's own words (so the rules need no UserNotifications).
    public enum Permission: String, Sendable { case notDetermined, denied, granted }

    /// Our own question so far: never shown, "not now", or yes (or already allowed when it would have come).
    public enum Asked: String, Sendable { case never, skipped, yes }

    /// What to do right after an admin decides a request.
    public enum Ask: Sendable, Equatable {
        /// Our sheet (PU1), then the system's question on its yes.
        case sheet
        /// The phone already allows notifications: no sheet, the token registers quietly, `notif_permission` = `already`.
        case already
        /// The phone said no before (to the reminders): no sheet (its yes could not reach the system's question); the
        /// person is treated as "not now", so the blocked row (PU3) shows. Nothing is measured: no ask was shown.
        case blocked
        /// Nothing now (asked before, or not an admin).
        case none
    }

    /// PU1: only for an admin, once, right after their first approve or decline; never again on its own.
    public static func askAfterDecision(admin: Bool, asked: Asked, permission: Permission) -> Ask {
        guard admin, asked == .never else { return .none }
        switch permission {
        case .granted: return .already
        case .notDetermined: return .sheet
        case .denied: return .blocked
        }
    }

    /// The row at the bottom of the requests box (PU2 quiet, PU3 blocked). Only after our question came up (never before
    /// the admin's first decision); blocked when the system said no; nothing when it is on.
    public enum Row: String, Sendable, Equatable { case none, quiet, blocked }

    public static func row(admin: Bool, asked: Asked, permission: Permission) -> Row {
        guard admin, asked != .never else { return .none }
        if permission == .denied { return .blocked }
        if asked == .yes && permission == .granted { return .none }
        return .quiet
    }

    /// Whether this phone's token goes to the server now: the system gave one, the phone allows, and the person said yes
    /// (or the phone already allowed when they became an admin who had not been asked).
    public static func register(hasToken: Bool, permission: Permission, asked: Asked, adminAny: Bool) -> Bool {
        guard hasToken, permission == .granted else { return false }
        switch asked {
        case .yes: return true
        case .skipped: return false
        case .never: return adminAny
        }
    }

    /// `notif_permission`'s `state` (docs/GROWTH.md): the system's answer after our yes, or our own outcome.
    public static func eventState(asked permission: Permission?, skipped: Bool) -> String {
        if skipped { return "skipped" }
        switch permission {
        case .granted?: return "granted"
        case .denied?: return "denied"
        default: return "already"
        }
    }

    // MARK: the token (M-16 c) and the alert (b)

    /// The APNs device token as the server wants it: lower-case hex, 64 to 200 characters.
    public static func hex(_ token: Data) -> String { token.map { String(format: "%02x", $0) }.joined() }

    public static func validHex(_ s: String) -> Bool {
        (64...200).contains(s.count) && s.allSatisfy { ("0"..."9").contains($0) || ("a"..."f").contains($0) }
    }

    /// `sandbox` only for a development build (the debug configuration's `aps-environment` = development); TestFlight and
    /// the store are `prod`.
    public static func env(debug: Bool) -> String { debug ? "sandbox" : "prod" }

    /// The key the server sends as `aps.alert.loc-key`; the app's Localizable.strings carry its text in each language.
    public static let locKey = "push_join_request"

    /// The group a tapped alert is about: the payload's `group_id`, only when it is a uuid (nothing else may travel).
    public static func groupId(_ userInfo: [AnyHashable: Any]) -> String? {
        // the iPhone payload has no type (APNs: aps + group_id); a typed one must be a join request (the Android data shape)
        if let type = userInfo["type"] as? String, type != "join_request" { return nil }
        guard let id = userInfo["group_id"] as? String, UUID(uuidString: id) != nil else { return nil }
        return id.lowercased()
    }
}

/// The client side of `register_push_token` and `unregister_push_token` (server/CONTRACT.md, "Push to group admins").
public protocol PushTokenClient: Sendable {
    func register(token: String, env: String) async throws
    func unregister(token: String) async throws
}

/// The token's life on this phone: registered on every start while the permission is granted and someone is signed in,
/// unregistered on sign-out and when the alert is turned off. Remembers the last token it registered (never logged, never
/// measured) so a sign-out can take it back after the session is gone from the phone.
public actor PushTokens {
    public typealias Store = @Sendable (String?) -> Void
    private let client: PushTokenClient
    private let env: String
    private var registered: String?
    private let save: Store

    public init(client: PushTokenClient, env: String, saved: String?, save: @escaping Store) {
        self.client = client; self.env = env; registered = saved; self.save = save
    }

    public var current: String? { registered }

    /// A token from the system (on every start once the permission is granted). Signed-in only; a guest with no session sends
    /// nothing. Returns whether it was sent.
    @discardableResult
    public func got(_ token: String, signedIn: Bool, granted: Bool) async -> Bool {
        guard signedIn, granted, PushRules.validHex(token) else { return false }
        do { try await client.register(token: token, env: env) } catch { return false }
        if let old = registered, old != token { try? await client.unregister(token: old) }
        registered = token; save(token)
        return true
    }

    /// Sign-out, or the alert turned off: the server forgets this phone. Call before the session is dropped.
    public func forget() async {
        guard let t = registered else { return }
        try? await client.unregister(token: t)
        registered = nil; save(nil)
    }
}
