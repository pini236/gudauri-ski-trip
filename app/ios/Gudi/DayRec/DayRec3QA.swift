import SwiftUI
import GudiDomain

#if DEBUG
/// The I8c QA screens (DEBUG only, reached from `QARoutes`): `dayrec3:<state>` with the states of `qa/shots/dayrec3.txt`.
/// The ridge opens the example day through the real loader. Empty outside the dayrec build.
struct DayRec3QAScreen: View {
    let arg: String
    #if DAYREC
    var body: some View {
        switch arg {
        case "ridge": DayRidgeLoader(start: 0, sample: true, onBack: {})
        case "ridge-strip": DayRidgeLoader(start: 0, sample: true, qaScrollTo: 50, onBack: {})
        case "mydays": SampleDaysList(empty: false)
        case "mydays-empty": SampleDaysList(empty: true)
        default: EmptyView()
        }
    }
    #else
    var body: some View { EmptyView() }
    #endif
}

#if DAYREC
/// My days from made-up cards, every card on the example day's window (the real list reads the days store, empty in QA).
private struct SampleDaysList: View {
    let empty: Bool
    @Environment(AppModel.self) private var model
    @Environment(\.ski) private var ski
    @State private var windows = MyDaysWindows()

    private let cards = [
        DayCardValues(start: 3, dateText: "Thu \u{00B7} 14.1", hoursText: "09:12 \u{2013} 15:40", descents: 9, dropM: 3650, maxKmh: 68.9, tag: .record),
        DayCardValues(start: 2, dateText: "Wed \u{00B7} 13.1", hoursText: "09:30 \u{2013} 12:05", descents: 4, dropM: 1530, maxKmh: 51.2, tag: .cut),
        DayCardValues(start: 1, dateText: "Tue \u{00B7} 12.1", hoursText: "10:00 \u{2013} 16:10", descents: 8, dropM: 3240, maxKmh: 57.4, tag: .none),
    ]

    var body: some View {
        MyDaysList(windows: windows, trip: empty ? nil : TripCardValues(days: 3, descents: 21, dropM: 8420, km: 46.3), days: empty ? [] : cards,
                   recordsCount: 3, onDay: { _ in }, onSample: {}, onRecords: {}, onRecord: {})
            .background(ski.colors.snow)
            .task {
                guard let m = await PaintedMountain.load(night: ski.colors.dark, terrainURL: model.terrainURL),
                      let se = SampleDay.entry(), let sr = await DayEngine.shared.final(se, dir: SampleDay.folder) else { return }
                let url = se.url, segs = sr.segments
                let day = await Task.detached { WinData.paint(journal: url, segments: segs) }.value
                let w = WinData.make(m, day: day)
                var out = MyDaysWindows(mountain: m, sample: w)
                for c in cards { out.wins[c.start] = w; out.strips[c.start] = MyDaysRules.strip(day.lines.map { MyDaysRules.Line(band: $0.band, t: $0.t) }) }
                windows = out
            }
    }
}
#endif
#endif
