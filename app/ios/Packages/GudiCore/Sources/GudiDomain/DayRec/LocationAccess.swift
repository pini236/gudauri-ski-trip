extension DayRec {
    /// What the phone lets the app know of the place, for the measurement (docs/GROWTH.md; docs/ARCHITECTURE.md, follow-up 31):
    /// settings of the phone, never a place.
    public struct LocationAccess: Equatable, Sendable {
        public enum Auth: String, Sendable, CaseIterable {
            case always, whenInUse = "when_in_use", denied, restricted, notDetermined = "not_determined"
        }
        public var auth: Auth
        public var precise: Bool

        public init(_ auth: Auth, precise: Bool) { self.auth = auth; self.precise = precise }

        public var props: [String: any Sendable] { ["location_auth": auth.rawValue, "location_precise": precise] }

        /// Readings may come at all.
        public var allowed: Bool { auth == .always || auth == .whenInUse }

        /// Less than before: the permission went down (also from always to when in use), or the precision did.
        public func less(than before: LocationAccess) -> Bool { rank < before.rank || (before.precise && !precise) }
        private var rank: Int { auth == .always ? 2 : auth == .whenInUse ? 1 : 0 }

        /// `dayrec_perm`: a change while a day records, told once. The system also reports with no change (when the app
        /// starts to listen, for one); that, and anything outside a recording (`known` is nil), is not told.
        public static func change(_ known: inout LocationAccess?, to now: LocationAccess) -> Bool {
            guard let k = known, k != now else { return false }
            known = now
            return true
        }
    }
}
