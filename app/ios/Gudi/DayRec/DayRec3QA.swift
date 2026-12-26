import SwiftUI
import GudiDomain

#if DEBUG
/// The I8c QA screens (DEBUG only, reached from `QARoutes`): `dayrec3:<state>` with the states of `qa/shots/dayrec3.txt`.
/// The ridge opens the example day through the real loader. Empty outside the dayrec build.
struct DayRec3QAScreen: View {
    let arg: String
    var body: some View {
        switch arg {
        case "ridge": DayRidgeLoader(start: 0, sample: true, onFilm: {}, onBack: {})
        case "ridge-strip": DayRidgeLoader(start: 0, sample: true, qaScrollTo: 50, onFilm: {}, onBack: {})
        case "ridge-hole": DayRidgePage(data: GapQA.holeDay(), sample: false, onBack: {})
        case "ridge-somehole": SomeHoleQA()
        case "mydays": SampleDaysList(empty: false)
        case "mydays-empty": SampleDaysList(empty: true)
        case "warn": StopWarningOverBreak(notMovedMin: 55, leftMin: 5, onKeep: {}).background(QABack())
        case "warn-last": StopWarningOverBreak(notMovedMin: 59, leftMin: 1, onKeep: {}).background(QABack())
        case "records": SampleRecords(empty: false)
        case "records-empty": SampleRecords(empty: true)
        default: EmptyView()
        }
    }
}

/// An opaque page behind a sheet-like QA screen (the shell's mountain would show through).
private struct QABack: View {
    @Environment(\.ski) private var ski
    var body: some View { ski.colors.snow.ignoresSafeArea() }
}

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

/// The records page from made-up rows, every tile on the example day's window (the real page reads the days store).
private struct SampleRecords: View {
    let empty: Bool
    @Environment(AppModel.self) private var model
    @Environment(\.ski) private var ski
    @State private var data = RecordsData()

    var body: some View {
        RecordsPage(data: empty ? RecordsData(rows: Records.order.map { Records.Row(what: $0) }) : data, onOpenDay: { _ in }, onRecord: {}, onBack: {})
            .task {
                guard !empty, let m = await PaintedMountain.load(night: ski.colors.dark, terrainURL: model.terrainURL),
                      let se = SampleDay.entry(), let sr = await DayEngine.shared.final(se, dir: SampleDay.folder) else { return }
                let url = se.url, segs = sr.segments
                let day = await Task.detached { WinData.paint(journal: url, segments: segs) }.value
                let win = WinData.make(m, day: day, pin: day.lines.first.map { (x: $0.xy[0], y: $0.xy[1]) })
                let d = Records.SavedDay(id: "1", start: 1_799_730_000_000)
                let rows = [
                    Records.Row(what: "max_kmh", value: 68.9, day: d, runs: ["Tatra 2"], fresh: true), Records.Row(what: "longest_m", value: 2840, day: d, runs: ["Tatra 2", "Sadzele 1"]),
                    Records.Row(what: "drop_m", value: 3650, day: d), Records.Row(what: "descents", value: 9, day: d), Records.Row(what: "steep_deg", value: 31, day: d, runs: ["Kudebi 1"]),
                ]
                var tiles: [String: RecordTileData] = [:]
                for w in ["max_kmh", "longest_m", "drop_m", "descents", "steep_deg"] { tiles[w] = RecordTileData(win: win) }
                tiles["descents"]?.bars = [0.6, 0.8, 1, 0.5, 0.7, 0.9, 0.4, 0.75, 0.55]
                tiles["drop_m"]?.profile = (0..<40).map { 2200 + Float(sin(Double($0) / 4) * 300) + Float($0) * 5 }
                data = RecordsData(rows: rows, tiles: tiles, mountain: m)
            }
    }
}
#endif
