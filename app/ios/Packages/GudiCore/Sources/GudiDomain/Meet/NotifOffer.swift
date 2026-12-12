import Foundation

/// U01: how often our sheet offers the reminders before the phone's own question (design/handoff edges, section 3): at
/// most twice, once per meetup; as Android's `NotifOffer`. Cases are in the test.
public enum NotifOffer {
    public static let max = 2

    /// The meetup to offer for, given those ahead with a reminder on, the ids already offered for, and how many offers so far.
    public static func next(meetups: [String], offered: Set<String>, count: Int) -> String? {
        count >= max ? nil : meetups.first { !offered.contains($0) }
    }
}
