import SwiftUI

/// The screenshots' QA screens that are not part of the app's navigation (DEBUG builds only; Release has none). A part
/// that needs one adds ONE line to `overlay` below and nothing else in `AppModel` or `GudiApp` (the architect's seam, before
/// the shell, I3, takes the root). The route is the `-qaRoute` launch argument, `<name>[:<arg>][+flag=value...]`; flags are
/// read from `UserDefaults` `qa.<flag>` (set by `AppModel`).
enum QARoutes {
    #if DEBUG
    private static var route: String { UserDefaults.standard.string(forKey: "qaRoute") ?? "" }
    private static var name: String { route.split(separator: "+").first.map(String.init)?.split(separator: ":").first.map(String.init) ?? "" }
    private static var arg: String { route.split(separator: "+").first.map(String.init)?.split(separator: ":", maxSplits: 1).dropFirst().first.map(String.init) ?? "" }

    @ViewBuilder static func overlay(snow: Color) -> some View {
        switch name {
        case "kit": KitSheet().background(snow)
        case "stage": StageQAScreen(light: arg)
        case "live": LiveQAScreen(light: arg)
        case "trip": TripQAScreen(kind: arg)
        case "people": PeopleQAScreen(arg: arg)
        case "people-gate": GroupGate().background(snow)
        case "people-join": Invitation(code: arg)
        case "people-invite": InviteView(groupId: arg)
        case "people-me": MeView()
        case "people-lifts": PeopleLiftsQAScreen(kind: "lifts", arg: arg)
        case "people-lift": PeopleLiftsQAScreen(kind: "lift", arg: arg)
        case "people-station": PeopleLiftsQAScreen(kind: "station", arg: arg)
        case "people-signin": SignInPanel(onDone: {})
        case "runs": RunsQAScreen(arg: arg)
        case "dayrec": DayRecQAScreen(arg: arg)
        case "story": StoryQAScreen(arg: arg)
        case "dayrec3": DayRec3QAScreen(arg: arg)
        case "dateday": DateDayQAScreen(arg: arg)
        default: EmptyView()
        }
    }
    #else
    @ViewBuilder static func overlay(snow: Color) -> some View { EmptyView() }
    #endif
}
