import SwiftUI
import GudiDomain

#if DEBUG
/// The I8 QA screens (DEBUG only, reached from `QARoutes`): `dayrec:<state>` with the states of `qa/shots/dayrec.txt`. Each draws
/// a screen from made-up values over a plain backdrop (the mountain is the shell's stage). Empty outside the dayrec build.
struct DayRecQAScreen: View {
    let arg: String
    @Environment(\.ski) private var ski

    private let nums = LiveDayNumbers(descents: 5, dropM: 2140, distM: 11_800, topKmh: 67.7)
    private let none = LiveDayNumbers(descents: 0, dropM: 0, distM: 0, topKmh: nil)

    var body: some View {
        let c = ski.colors
        ZStack(alignment: .bottom) {
            LinearGradient(colors: [c.snow, c.paper, c.snow], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            VStack { top; Spacer() }.padding(.top, 8)
            content.padding(.bottom, 12)
        }
        .foregroundStyle(c.ink)
    }

    @ViewBuilder private var top: some View {
        switch arg {
        case "myday-empty", "myday", "noride", "noride-old", "records", "records-empty", "gaprow", "dock", "dock-rec", "dock-wait": EmptyView()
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
        case "descent": DescentQuiet(speed: "67", runName: "Tatra 2", onFinish: {})
        case "rundone": RunDoneCard(runName: "Tatra 2", kmh: 68, minutes: 3, km: 1.9, avgKmh: 41, dropM: 410, why: .lift("Tatra 2"), onAgain: {}, onFilm: {}, onShare: {})
        case "rundone-gap": RunDoneCard(runName: "", kmh: 0, minutes: 6, km: 0, avgKmh: 0, dropM: 410, why: .lift("Tatra 2"), gapMinutes: 6, onAgain: {}, onFilm: {}, onShare: {})
        case "gaprow": GapRowsQA()
        case "dock": RecordDockButton(elapsed: nil, action: {})
        case "dock-wait": RecordDockButton(elapsed: "", action: {})
        case "dock-rec": RecordDockButton(elapsed: "1:24:07", action: {})
        case "noride": NoDescentEnd(elapsed: "0:42", endClock: "10:42", located: true, inResort: false, onBack: {}, onSample: {}).background(c.snow)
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
}

/// Board DD63 from made-up values: a descent in a hole between two rides, and a run that lost four minutes of its way.
private struct GapRowsQA: View {
    @Environment(\.ski) private var ski
    private func descent(_ min: Int64, gap: Bool, hole: Int) -> DayRec.DayModel.Descent {
        let s = DayRec.DayModel.build(GapQA.analysis(minutes: min, hole: gap, joined: hole), zone: tbilisi).chapters.flatMap(\.items)
        for case .descent(let d) in s { return d }
        fatalError("no descent")
    }
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                LiftRowView(name: "Goodaura", minutes: 6, riseM: 543, queueMin: 0, at: "10:20")
                GapDescentRowView(d: descent(6, gap: true, hole: 0), at: "10:28")
                LiftRowView(name: "Goodaura", minutes: 6, riseM: 544, queueMin: 0, at: "11:31")
                DescentRowView(d: descent(9, gap: false, hole: 4), stops: 0, top: false, at: "11:39", gapAt: nil, strip: [0, 1, 2, 3, 3, 2, 1, 0], topBin: -1,
                               ramp: ski.colors.dark ? DayPaint.night : DayPaint.day, name: { $0 }, signColor: { _ in ski.colors.run("blue") }, topRun: "", onOpen: {})
            }
            .padding(.horizontal, 16).padding(.top, 24)
        }
        .background(ski.colors.snow)
    }
}

/// Made-up results with a descent in a hole (mock, no recording behind them).
enum GapQA {
    static let t0: Int64 = 1_799_740_800_000

    /// One descent of `minutes`: all of it in a hole, or a recorded one of which `joined` minutes at its end were in a hole.
    static func analysis(minutes: Int64, hole: Bool, joined: Int = 0) -> DayRec.Analysis {
        let t1 = t0 + minutes * 60_000
        let s: String
        if hole {
            s = #"{"type":"descent","t0":\#(t0),"t1":\#(t1),"gap":true,"legs":[],"distM":0,"dropM":410,"movingS":0,"stops":[],"offpiste":[]}"#
        } else {
            s = #"{"type":"descent","t0":\#(t0),"t1":\#(t1),"legs":[{"t0":\#(t0),"t1":\#(t1),"kind":"run","runs":["Goodaura 1"],"distM":2400}],"distM":2400,"dropM":540,"movingS":280,"maxKmh":52,"stops":[],"offpiste":[],"gapParts":[{"t0":\#(t1 - Int64(joined) * 60_000),"t1":\#(t1),"dropM":200}]}"#
        }
        let j = #"{"analysis":1,"v":1,"mode":"day","points":60,"start":\#(t0 - 1_200_000),"end":\#(t1 + 1_200_000),"gaps":[],"falls":[],"segments":[\#(s)],"stats":{"descents":1,"lifts":0,"skiDistM":0,"dropM":410,"skiS":0,"liftS":0,"liftRiseM":0}}"#
        return try! JSONDecoder().decode(DayRec.Analysis.self, from: Data(j.utf8))
    }

    /// Board DD64: a day whose only descent was in a hole.
    static func holeDay() -> RidgeData {
        let r = analysis(minutes: 6, hole: true)
        let up = (0..<40).map { DayPaint.Pt(t: t0 - 1_200_000 + Int64($0) * 30_000, x: 1000, y: 1000 + Float($0), kmh: 0) }
        let down = (0..<40).map { DayPaint.Pt(t: t0 + 360_000 + Int64($0) * 30_000, x: 1600, y: 1000 + Float($0), kmh: 0) }
        let paint = DayPaint.build(up + down, r.segments.map { DayPaint.Seg(type: $0.type, t0: $0.t0, t1: $0.t1) })
        return RidgeData(paint: paint, elev: paint.track.t.map { $0 <= t0 ? 2700 : 2290 }, day: DayRec.DayModel.build(r, zone: tbilisi), segs: r.segments)
    }
}
#endif
