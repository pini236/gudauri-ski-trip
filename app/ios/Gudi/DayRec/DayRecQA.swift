import SwiftUI
import GudiDomain

#if DEBUG
/// The I8 QA screens (DEBUG only, reached from `QARoutes`): `dayrec:<state>` with the states of `qa/shots/dayrec.txt`. Each draws
/// a screen from made-up values over a plain backdrop (the mountain is the shell's stage). Empty outside the dayrec build.
struct DayRecQAScreen: View {
    let arg: String
    @Environment(\.ski) private var ski

    #if DAYREC
    private let nums = LiveDayNumbers(descents: 5, dropM: 2140, distM: 11_800, topKmh: 67.7)
    private let none = LiveDayNumbers(descents: 0, dropM: 0, distM: 0, topKmh: nil)

    var body: some View {
        let c = ski.colors
        ZStack(alignment: .bottom) {
            LinearGradient(colors: [c.snow, c.paper, c.glacier.opacity(0.4)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            VStack { top; Spacer() }.padding(.top, 8)
            content.padding(.bottom, 12)
        }
        .foregroundStyle(c.ink)
    }

    @ViewBuilder private var top: some View {
        switch arg {
        case "myday-empty", "myday", "noride", "noride-old", "records", "records-empty", "dock", "dock-rec", "dock-wait": EmptyView()
        default: RecordingPill(elapsed: "1:24:07", oneDescent: arg == "rundone")
        }
    }

    @ViewBuilder private var content: some View {
        let c = ski.colors
        switch arg {
        case "standing": StandingSheet(numbers: nums, onSee: {}, onFinish: {})
        case "walking": StandingSheet(walking: true, numbers: none, onSee: {}, onFinish: {})
        case "nearlift": NearLiftSheet(liftName: "Tatra 2", standMin: 3, rideMin: 6, riseM: 410, open: true, numbers: nums, onSee: {}, onFinish: {})
        case "nearlift-noreport": NearLiftSheet(liftName: "Sadzele", standMin: 1, rideMin: 9, riseM: 520, open: nil, numbers: nums, onSee: {}, onFinish: {})
        case "break": BreakCard(minutes: 12).frame(maxHeight: .infinity)
        case "descent": VStack { Spacer(); GudiNumber("67", 120); GudiText(S.appRecUnit, 16); Spacer().frame(height: 24); HoldToFinish(onFinish: {}).padding(.horizontal, 24) }
        case "rundone": RunDoneCard(runName: "Tatra 2", kmh: 68, minutes: 3, km: 1.9, avgKmh: 41, dropM: 410, why: .lift("Tatra 2"), onAgain: {}, onFilm: {}, onShare: {})
        case "dock": RecordDockButton(elapsed: nil, action: {})
        case "dock-wait": RecordDockButton(elapsed: "", action: {})
        case "dock-rec": RecordDockButton(elapsed: "1:24:07", action: {})
        case "noride": NoDescentEnd(elapsed: "0:42", endClock: "10:42", located: true, inResort: false, onBack: {}, onSample: {}).background(c.snow)
        case "noride-old": NoDescentEnd(notSaved: false, elapsed: "12:30", endClock: "10:42", located: false, inResort: nil, onBack: {}, onSample: {}).background(c.snow)
        case "myday-empty": MyDaysList(trip: nil, days: [], recordsCount: 0, onDay: { _ in }, onSample: {}, onRecords: {}, onRecord: {}).background(c.snow)
        case "myday": MyDaysList(trip: TripCardValues(days: 3, descents: 21, dropM: 8420, km: 46.3), days: [
            DayCardValues(start: 3, dateText: "14 Jan", hoursText: "09:12 \u{2013} 15:40", descents: 9, dropM: 3650, maxKmh: 68.9, tag: .record),
            DayCardValues(start: 2, dateText: "13 Jan", hoursText: "09:30 \u{2013} 12:05", descents: 4, dropM: 1530, maxKmh: 51.2, tag: .cut),
            DayCardValues(start: 1, dateText: "12 Jan", hoursText: "10:00 \u{2013} 16:10", descents: 8, dropM: 3240, maxKmh: 57.4, tag: .none)],
            recordsCount: 3, onDay: { _ in }, onSample: {}, onRecords: {}, onRecord: {}).background(c.snow)
        case "records": RecordsSheet(rows: [DayRecord(id: "max_kmh", title: "A personal speed best", value: "68 km/h"), DayRecord(id: "drop_m", title: "Your biggest day", value: "3650 m")])
        case "records-empty": RecordsSheet(rows: [])
        default: EmptyView()
        }
    }
    #else
    var body: some View { EmptyView() }
    #endif
}
#endif
