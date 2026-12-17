import SwiftUI
import GudiDomain

/// What the shell remembers while it is on the screen: the menu, the hints, the far card. The hint progress is kept on the
/// phone only (`UserDefaults`), nothing is measured (A-102).
@MainActor
@Observable
final class ShellState {
    var menuOpen = false
    /// The far card's place while it shows (from "where am I" found outside the model).
    var far: FarSeen?
    /// A moment of the live model ("live for a moment", Z05): why it is up (`kobi`, `food`, `film`), nil when the user's own choice
    /// decides. The entry views of later parts (the run card's film, the food map) set it and clear it when the moment ends.
    var temp: String?
    /// One sheet at a time over the mountain (the menu is `menuOpen`; it closes before any of these opens).
    var sheet: ShellSheet?
    /// The floating layers of the runs part (I4): the shelf, a chosen run's card, a station's low sheet. Only one is up.
    var shelf = false
    /// The food screen (I7) is up: the top pill, the switch, the Kobi tag and the dock are gone, the live model runs for the whole screen.
    var food = false
    /// Which screen rides the food screen's state (canvas page `svc`): 0 food, 1 useful places, 2 the cameras mode.
    var svc = 0
    /// Group live location: the member chosen on the mountain or in the list (GL8); nil: none.
    var liveChosen: String?
    var run: String?
    var runFull = false
    /// The view before the shelf or a station's sheet opened, so closing without a pick flies back to it (Android's `layerFrom`).
    @ObservationIgnored var layerFrom: Any?
    /// The film over a run (the live camera follows the dot; the card owns the strip).
    let film = ShellFilm()
    /// The shelf's opening flight (A-121): the clock and the button's and panel's rectangles.
    let flight = ShellFlight()
    /// QA only: the card opens riding at this fraction of the line.
    var qaRide: Float?
    var station: String?
    /// The shelf's middle card's run, at once while dragging (L-2): the name pill and the edge chip follow it; the camera waits for the settle.
    var shelfMid: String?
    /// New this season (WN): the shelf's lens (nil: the ordinary sorts) and the WN item whose card is up (an approximate run or a new lift).
    var wnLens: WnLens?
    var wnCard: String?
    /// WN2: the one-time discovery card is up
    var wnDiscover = false
    /// round 5: the "new this season" tour (the cover, six stops, the end)
    let wnTour = WnTourState()
    /// the discovery card's tour button: the tour plays as soon as its lens opens
    var wnTourAuto = false
    /// QA scenes and tests: go to a tour stop (0 the cover, 1 to 6, 7 the end) by hand, or play from it, or hold on it
    var wnTourGo: WnTourGo?
    struct WnTourGo: Equatable { let stop: Int; var play = false; var hold = false }
    /// qa only (scenes `wntapreal`, `wntapnew`): where the scene's tap landed, drawn as a ring for the screenshot
    var qaTap: CGPoint?
    /// qa only (the tour scenes): each settled stop's framing measured on the screen (`WnFrameCheck`), drawn for the screenshot
    var qaFrame: String?
    /// QA only (tour parity 2): the tour's pace on the readout (the CI artifact holds no app log): live hand-over, camera ms per stop
    var qaPace: String?
    /// What the picture asked of the live model (a Kobi-side run from the shelf, a lift beyond the ridge), done when it is up (L-2, L-3).
    var handOver: StageHandOver?
    /// The finish sheet of the ski day.
    var finishSheet = false
    /// The end of a day on the shell: the no-descent sheet (nothing saved) or the run-done card of a one-descent measurement.
    var dayEnd: ShellDayEnd.End?
    /// QA only: a made-up running day, so the shots show the recording pill without a recorder.
    var recQA: Date?
    /// QA only: a made-up meetup so the shots show a flag.
    var flagQA: [MeetFlags.In] = []
    /// Bumped by Settings' "show the hints again".
    var again = 0

    struct FarSeen: Equatable, Identifiable { let lat: Double, lon: Double; let at: Date; var id: Date { at } }

    nonisolated static func next(_ key: String) -> Int { UserDefaults.standard.object(forKey: key) as? Int ?? 0 }
    nonisolated static func setNext(_ key: String, _ n: Int) { UserDefaults.standard.set(n, forKey: key) }

    /// Both sequences forgotten (Settings row, A-077); the shell restarts the mountain's after Settings closes.
    nonisolated static func clearHints() {
        UserDefaults.standard.removeObject(forKey: HintRules.mountainKey)
        UserDefaults.standard.removeObject(forKey: HintRules.menuKey)
        UserDefaults.standard.removeObject(forKey: "hint.stage_rotate")
        NotificationCenter.default.post(name: .hintsAgain, object: nil)
    }
}

extension Notification.Name { static let hintsAgain = Notification.Name("gudi.hintsAgain") }

/// The sheets the shell opens from its buttons and tiles (I3 session 3): ski pass, the pre-season sheet, the trip pass, "me", the group
/// (its page, or the gate with no group), an invitation and the invite page.
enum ShellSheet: Hashable, Identifiable {
    case skipass, season, trip, tripForm, newGroup, me, gate, lifts, settings, weather, about
    case lift(String)
    case group(String)
    case invite(String)
    case invitation(String)
    /// Group live location: ONE card for the listed groups (round 3, GL22), `asked` when a group was switched on by hand, then
    /// `next` ("invite:<id>", "group:<id>", or nil to close); the group on the mountain (GL7); the sharing sheet (GL27).
    case liveCard([String], asked: String?, next: String?)
    case liveMode
    case liveShares
    var id: String {
        switch self {
        case .skipass: "skipass"
        case .season: "season"
        case .trip: "trip"
        case .tripForm: "tripForm"
        case .newGroup: "newGroup"
        case .me: "me"
        case .settings: "settings"
        case .about: "about"
        case .gate: "gate"
        case .lifts, .weather: "now"
        case .lift(let n): "lift:" + n
        case .group(let g): "group:" + g
        case .invite(let g): "invite:" + g
        case .invitation(let c): "invitation:" + c
        case .liveCard(let g, _, _): "liveCard:" + g.joined(separator: ",")
        case .liveShares: "liveShares"
        case .liveMode: "liveMode"
        }
    }
}
