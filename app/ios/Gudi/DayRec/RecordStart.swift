import CoreLocation
import GudiDomain
import SwiftUI

/// Every start of a recording goes through here: the card with the line on what is saved with us comes first until it is
/// accepted (boards DD70 to DD89; the rules are GudiDomain's `Disclosure`), then the recorder starts as before. Each host of
/// the card (the mountain, the recording screen) has one of its own. The recorder knows nothing of it.
@MainActor @Observable
final class RecordStart {
    /// The acceptance on this phone, in a folder that stays out of the backup.
    nonisolated static let store = DisclosureStore(dir: FileManager.default
        .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Disclosure", isDirectory: true))

    private(set) var card: Disclosure.Card?
    /// The last card, still drawn while its sheet goes down.
    private(set) var shown: Disclosure.Card?
    private(set) var single = false
    /// The card is for going on with a cut day, not for a new one.
    @ObservationIgnored private var cut = false
    @ObservationIgnored private weak var recorder: DayRecorder?

    private static var location: CLAuthorizationStatus { CLLocationManager().authorizationStatus }
    private static var locationAllowed: Bool { [.authorizedWhenInUse, .authorizedAlways].contains(location) }

    /// At launch, before anything can ask for location: whether the card at the app's opening is owed (an update).
    static func launched() { store.launched(locationAllowed: locationAllowed) }

    /// The tap on "record".
    func begin(_ rec: DayRecorder, oneDescent: Bool = false) { begin(rec, oneDescent: oneDescent, cut: false) }

    private func begin(_ rec: DayRecorder, oneDescent: Bool, cut: Bool) {
        guard !rec.recording, card == nil else { return }
        self.cut = cut
        recorder = rec
        single = oneDescent
        // refused location has its own window, and no recording to speak of
        guard DayRecorder.canRecordInBackground, ![.denied, .restricted].contains(Self.location),
              let c = Disclosure.beforeRecording(Self.store.accepted(), locationAllowed: Self.locationAllowed) else { return go(rec) }
        card = c
        shown = c
    }

    /// Going on with a day that was cut; when the phone must be asked for location again, the card comes first, as at a start.
    func resume(_ rec: DayRecorder) {
        rec.resume()
        guard rec.state == .asking else { return }
        rec.cancelAsk()
        begin(rec, oneDescent: rec.runMode == "run", cut: true)
    }

    /// The updated app opened and nothing else is over the mountain.
    func opened() {
        guard card == nil else { return }
        card = .open
        shown = .open
    }

    /// A button of the card. Only `accept` (the accept button) is an acceptance; without it the recording starts all the
    /// same, and stays on the phone.
    func answer(accept: Bool, oneDescent: Bool, _ rec: DayRecorder?) {
        guard let c = card else { return } // answered already (a second touch while it closes)
        card = nil
        if accept { Self.store.accept(at: Int64(Date().timeIntervalSince1970 * 1000)) }
        Self.store.answered()
        guard c != .open, let rec else { return }
        single = oneDescent
        go(rec)
    }

    /// Closed without a button (a swipe, a touch outside, the escape action, "not now"): nothing starts; it comes again at
    /// the next start.
    func close() {
        guard let c = card else { return }
        card = nil
        Self.store.answered()
        if cut, c != .open { recorder?.offerAgain() }
    }

    private func go(_ rec: DayRecorder) {
        if cut { rec.resume() } else { rec.start(oneDescent: single) }
        if rec.state == .asking { rec.ask() } // the card was here already: straight to the system's question
    }
}
