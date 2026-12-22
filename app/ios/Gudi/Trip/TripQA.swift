import SwiftUI
import GudiDomain

#if DEBUG
/// The I5 screens behind QA routes (`-qaRoute trip:<kind>`, DEBUG builds only), until the shell owner places them:
/// `skipass[:child|:days7|:long]`, `season`, `weather`, `card`, `pickers`. The data is the app's own (prices from the
/// bundle, the QA trip), so the shots show what a phone shows.
struct TripQAScreen: View {
    let kind: String
    @Environment(AppModel.self) private var app
    @Environment(\.ski) private var ski

    var body: some View {
        let g = GudiColors(night: ski.colors.dark)
        let today = app.seasonToday(app.clock(Date()))
        ZStack {
            LinearGradient(colors: [g.bg, g.paper], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
                .onAppear { GameChrome.shared.covered = kind != "form" }
            switch kind.split(separator: ":").first.map(String.init) ?? "" {
            case "skipass": LiveSkipassView(prices: app.prices, trip: app.trip, today: today, onBack: {}, qa: kind.split(separator: ":").dropFirst().first.map(String.init))
            case "season":
                VStack { Spacer(); LiveSeasonSheet(open: app.season?.open ?? Day(2026, 12, 20)!, opening: app.opening(app.clock(Date())), late: app.lateOpen(app.clock(Date())) != nil, trip: app.trip, prices: app.prices, today: today, onTrip: {}, onSkipass: {}) }
            case "weather": WeatherIconSheet()
            case "card": LiveTripPassView(trip: app.trip, now: LocalMoment.now(app.clock(Date())), onForm: {})
            case "pickers": TripPickersQA()
            case "place": LivePlaceSheet(title: S.appTripPlaceFrom, current: "TLV · " + airportCity("TLV"), first: ["TLV"]) { _ in }
            case "flight": LiveFlightSheet(current: "6H 897") { _ in }
            case "form": TripFormScreen(live: true)
            default: EmptyView()
            }
        }
        .gudiColors(night: ski.colors.dark)
    }
}

private struct WeatherIconSheet: View {
    @Environment(\.gudi) private var g
    var body: some View {
        let all: [TopPill.Cond] = [.sun, .clear, .moon, .cloud, .snow, .wind, .fog, .rain]
        VStack(spacing: 24) {
            ForEach(all, id: \.rawValue) { c in
                HStack(spacing: 16) {
                    WeatherIcon(cond: c, size: 36)
                    WeatherIcon(cond: c, size: 18)
                    GudiText(c.rawValue, 14, 500).foregroundStyle(g.ink)
                }
            }
        }
        .padding(.top, 80)
    }
}
#endif

#if DEBUG
/// The two native pickers of the new design, one above the other as they are in their sheets (the date, then the wheel).
struct TripPickersQA: View {
    var body: some View {
        VStack(spacing: 0) {
            LiveDateSheet(title: S.appPassOut + " · " + S.appTripDate, initial: Day(2027, 1, 10), open: nil, min: Day(2026, 12, 1), max: Day(2027, 4, 30)) { _ in }
            LiveTimeSheet(title: S.appPassOut + " · " + S.ticketDeparts, initial: ClockTime(16, 0)) { _ in }
        }
    }
}
#endif
