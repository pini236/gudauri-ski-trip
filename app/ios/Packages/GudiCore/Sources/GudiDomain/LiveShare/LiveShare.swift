import Foundation

/// Group live location (docs/ARCHITECTURE.md M-15, M-14; server/CONTRACT.md, "Live location"): the phone's side of the
/// rules, held by tools/fixtures/live-share.json (`points`, `states`, `share_states`; rules in tools/liveshare/rules.js).
///
/// **The app never decides who sees whom:** it draws what the server returned. What lives here is only what the phone
/// sends (rounded on the phone, nothing else), how a returned point is drawn by its age, and my share's state.
public enum LiveShare {
    /// The Gudauri box in 1e-4 degrees: the terrain bounds plus 1 km (the server refuses a point outside it too).
    public static let latMinE4 = 424_310, latMaxE4 = 425_890, lonMinE4 = 443_878, lonMaxE4 = 445_922
    public static let staleS = 60.0, goneS = 600.0, accMaxM = 200.0, rateS = 5.0
    /// Reading the points while the map with the pill is on screen; sending: every 15 s when moved more than 20 m, else 60 s.
    public static let pollS = 15.0, sendMovedS = 15.0, sendStillS = 60.0, movedM = 20.0
    /// A member's circle moves in 300 ms; with reduced motion a cut with a 150 ms fade.
    public static let moveMs = 300, fadeMs = 150

    public enum Skip: String, Sendable, Equatable { case poor_accuracy, outside_area }

    /// What one reading becomes before it may leave the phone.
    public enum Point: Sendable, Equatable {
        case send(latE4: Int, lonE4: Int, accM: Int)
        case skip(Skip)
    }

    /// Degrees to 1e-4 (about 11 m; half up, as `Math.round`), accuracy up to the next 10 m (at least 10). Worse than
    /// 200 m, or outside the box: nothing is sent. No heading, speed, altitude or time ever leaves with it.
    public static func point(lat: Double, lon: Double, acc: Double) -> Point {
        guard acc >= 0, acc <= accMaxM else { return .skip(.poor_accuracy) }
        let la = Int((lat * 1e4 + 0.5).rounded(.down)), lo = Int((lon * 1e4 + 0.5).rounded(.down))
        guard inside(latE4: la, lonE4: lo) else { return .skip(.outside_area) }
        return .send(latE4: la, lonE4: lo, accM: max(10, Int((acc / 10).rounded(.up)) * 10))
    }

    public static func inside(latE4: Int, lonE4: Int) -> Bool {
        latE4 >= latMinE4 && latE4 <= latMaxE4 && lonE4 >= lonMinE4 && lonE4 <= lonMaxE4
    }

    /// How a returned point is drawn by its age: live up to 60 s, then "last seen N min ago" (whole minutes, at least
    /// 1); from 10 minutes it is off the map (the server stops returning it too; kept in the list only).
    public enum Age: Sendable, Equatable {
        case live
        case lastSeen(minutes: Int)
        case gone
    }

    public static func age(_ seconds: Double) -> Age {
        if seconds >= goneS { return .gone }
        if seconds <= staleS { return .live }
        return .lastSeen(minutes: max(1, Int((seconds / 60).rounded(.down))))
    }

    /// My share in one group, as the app shows it (from live_shares). consent_ended (also when the 60-day cap ended it
    /// before a distant trip) wins over paused: then the group's card again; nothing carries to the next trip.
    public enum ShareState: String, Sendable, Equatable { case active, paused, consent_ended }

    public static func shareState(paused: Bool, until: Date?, now: Date) -> ShareState {
        guard let until, until > now else { return .consent_ended }
        return paused ? .paused : .active
    }

    /// Ground distance in metres (haversine; enough for "moved more than 20 m" and the list's "1.6 km").
    public static func metres(_ lat1: Double, _ lon1: Double, _ lat2: Double, _ lon2: Double) -> Double {
        let r = 6_371_000.0, d2r = Double.pi / 180
        let dLat = (lat2 - lat1) * d2r, dLon = (lon2 - lon1) * d2r
        let a = sin(dLat / 2) * sin(dLat / 2) + cos(lat1 * d2r) * cos(lat2 * d2r) * sin(dLon / 2) * sin(dLon / 2)
        return 2 * r * asin(min(1, sqrt(a)))
    }

    /// The last point that went out, to pace the next one.
    public struct Sent: Sendable, Equatable {
        public var latE4: Int, lonE4: Int, at: Date
        public init(latE4: Int, lonE4: Int, at: Date) { self.latE4 = latE4; self.lonE4 = lonE4; self.at = at }
    }

    /// Whether a new point is due: the first one at once; then after 15 s when it moved more than 20 m, else after 60 s.
    public static func due(_ last: Sent?, latE4: Int, lonE4: Int, now: Date) -> Bool {
        guard let last else { return true }
        let dt = now.timeIntervalSince(last.at)
        if dt >= sendStillS { return true }
        guard dt >= sendMovedS else { return false }
        return metres(Double(last.latE4) / 1e4, Double(last.lonE4) / 1e4, Double(latE4) / 1e4, Double(lonE4) / 1e4) > movedM
    }
}

/// My share in one group (a live_shares row that is mine).
public struct LiveShareRow: Sendable, Equatable {
    public var userId: String, groupId: String
    public var consentUntil: Date?
    public var paused: Bool
    public init(userId: String, groupId: String, consentUntil: Date?, paused: Bool) {
        self.userId = userId; self.groupId = groupId; self.consentUntil = consentUntil; self.paused = paused
    }
    public func state(_ now: Date) -> LiveShare.ShareState { LiveShare.shareState(paused: paused, until: consentUntil, now: now) }
}

/// One point the server returned: whose, where (1e-4 degrees) and when it was written (the server's time).
public struct LivePoint: Sendable, Equatable, Identifiable {
    public var userId: String, latE4: Int, lonE4: Int, accM: Int
    public var updatedAt: Date
    public var id: String { userId }
    public var lat: Double { Double(latE4) / 1e4 }
    public var lon: Double { Double(lonE4) / 1e4 }
    public init(userId: String, latE4: Int, lonE4: Int, accM: Int, updatedAt: Date) {
        self.userId = userId; self.latE4 = latE4; self.lonE4 = lonE4; self.accM = accM; self.updatedAt = updatedAt
    }
}

extension LiveShare {
    /// The card (GL4) is due for a group when I have no share there, or its consent ended (rule 7: nothing carries to
    /// the next trip). Never on by default: the card is its own sheet, and "not now" (remembered per group on the phone
    /// until the consent would have ended) keeps the person in the group with nothing sent.
    public static func cardDue(mine: LiveShareRow?, now: Date) -> Bool {
        guard let mine else { return true }
        return mine.state(now) == .consent_ended
    }

    /// The pill's words for my shares: one group's name, or "N groups"; nil when nothing is active (no pill).
    public static func activeGroups(_ mine: [LiveShareRow], now: Date) -> [String] {
        mine.filter { $0.state(now) == .active }.map(\.groupId)
    }

    /// The consent's end date as the card says it ("עד 16 בינו׳"): the day after the trip, or 30 days without an end
    /// date, never more than 60 days (the server decides; this is only the card's preview of the same rule).
    public static func consentPreview(now: Date, endsOn: Day?) -> Date? {
        let day = 86_400.0
        let until: Date
        if let e = endsOn {
            until = Date(timeIntervalSince1970: Double(e.epochDay + 1) * day)
        } else {
            until = now.addingTimeInterval(30 * day)
        }
        if until <= now { return nil }
        return min(until, now.addingTimeInterval(60 * day))
    }
}

extension LiveShare {
    /// The list's place line for a member ("ליד Kudebi"): the nearest station of places.json within 600 m, by the first
    /// lift of its label ("Pirveli top / Soliko bottom" → "Pirveli"); nil when no station is that near.
    public static func placeName(lat: Double, lon: Double, stations: [PlaceStation]) -> String? {
        var best: (String, Double)?
        for s in stations {
            let d = metres(lat, lon, s.lat, s.lon)
            if d <= 600, best == nil || d < best!.1 { best = (s.label, d) }
        }
        guard let label = best?.0 else { return nil }
        var name = (label.split(separator: "/").first.map(String.init) ?? label).trimmingCharacters(in: .whitespaces)
        for end in [" bottom", " top", " conveyor"] where name.hasSuffix(end) { name = String(name.dropLast(end.count)) }
        name = name.trimmingCharacters(in: .whitespaces)
        return name.isEmpty ? nil : name
    }

    /// "1.6 km" / "350 m" as the list writes a distance (km with one decimal from 1 km).
    public static func distanceText(_ m: Double, km: String, mUnit: String) -> String {
        if m >= 1000 { return String(format: "%.1f", m / 1000) + " " + km }
        return "\(Int((m / 10).rounded()) * 10) " + mUnit
    }
}
