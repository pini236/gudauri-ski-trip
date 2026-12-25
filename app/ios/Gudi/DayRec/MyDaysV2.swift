import SwiftUI
import GudiDomain

/// My days v2 (I8, my-days handoff): the trip card with four numbers, the records row, one card per day (date, hours, three
/// numbers, tags), the example day at the end (dimmed, never counted) and the empty state. Pure views: `MyDaysScreen` feeds
/// them from the days store, the QA routes feed them made-up values. Days stored without a real descent are not listed
/// (`DayListRules`, G0.3). With `DaysByDate` on, the same frame shows a card per date (`DatesList.swift`). The painted-mountain window of each card needs the stage's drawing: not here yet (listed for the manager).
struct DayCardValues: Identifiable, Equatable {
    var id: Int64 { start }
    var start: Int64
    var dateText: String
    var hoursText: String
    var descents: Int
    var dropM: Double
    var maxKmh: Double?
    var tag: MyDaysRules.Tag
}

struct TripCardValues: Equatable {
    var days: Int, descents: Int, dropM: Double, km: Double
}

/// The painted-mountain windows of the list: one picture for all the cards (never two decoded together), a window per day,
/// the speed strip per day, and the example day's window. Loaded in the background; without it the cards show a plain tint.
struct MyDaysWindows: @unchecked Sendable {
    var mountain: PaintedMountain?
    var wins: [Int64: WinData] = [:]
    var strips: [Int64: [Int]] = [:]
    var sample: WinData?
}

struct MyDaysList: View {
    var windows = MyDaysWindows()
    let trip: TripCardValues?
    let days: [DayCardValues]
    let recordsCount: Int
    let onDay: (Int64) -> Void
    let onSample: () -> Void
    let onRecords: () -> Void
    let onRecord: () -> Void
    /// The list by date (`DaysByDate`), in place of `trip` and `days`; nil: a card per recording, as before.
    var dates: DatesShown?
    var onDate: (DaysByDate.DateCard) -> Void = { _ in }
    var onOthers: () -> Void = {}
    /// The list by date only: whether a day is being recorded, and the user's two taps on "Delete everything".
    var recording: () -> Bool = { false }
    var onDeleteAll: (() -> Void)?
    @Environment(\.ski) private var ski
    @Environment(\.dynamicTypeSize) private var dts
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        // only the list by date scrolls to its end; a card per recording keeps its plain scroll view (R32: its trip card's
        // numbers came out at half size after the reader and the id went around it)
        if dates == nil { ScrollView { rows(nil) } } else { ScrollViewReader { byDate($0) } }
    }

    private func byDate(_ scroll: ScrollViewProxy) -> some View {
        ScrollView { rows(scroll).id("list") }
        #if DEBUG
        // the screenshots' own (`scroll=end`): the end of the list, once its cards and then their strips are there
        .onChange(of: [dates?.cards.count ?? 0, windows.strips.count]) { if UserDefaults.standard.string(forKey: "qa.scroll") == "end" { toEnd(scroll) } }
        #endif
    }

    private func rows(_ scroll: ScrollViewProxy?) -> some View {
        let c = ski.colors
        return VStack(alignment: .leading, spacing: 12) {
            if dates?.cards.isEmpty ?? days.isEmpty { emptyState } else {
                if let t = dates?.trip, t.days > 0 {
                    TripCard(t: TripCardValues(days: t.days, descents: t.descents, dropM: t.dropM, km: t.distM / 1000), bars: MyDaysRules.bars(t.bars), byDate: true)
                }
                if let trip { TripCard(t: trip, bars: MyDaysRules.bars(days.reversed().map(\.dropM))) }
                if recordsCount > 0 {
                    Button(action: onRecords) {
                        HStack {
                            GudiText(S.appDayRecords, 16, 700).foregroundStyle(c.ink)
                            Spacer(minLength: 8)
                            Image(systemName: "chevron.forward").foregroundStyle(c.muted)
                        }
                        .padding(14).frame(minHeight: 52).background(c.paper.opacity(0.8), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
                if let dates { ForEach(dates.cards) { d in DateCardView(d: d, windows: windows) { onDate(d) } } }
                ForEach(days) { d in DayCard(d: d, windows: windows) { onDay(d.start) } }
            }
            // one entry for everything that is not a ski day (DD2, DD16); none when there is nothing in it
            if let n = dates?.others.count, n > 0 { OthersEntry(count: n, action: onOthers) }
            sample
            if let scroll, let onDeleteAll, let n = dates?.cards.count, MyDaysRules.deletesAll(cards: n, recording: recording()) {
                DeleteAllLine(recording: recording, onArmed: { toEnd(scroll) }, onDelete: onDeleteAll)
            }
        }
        .padding(16).frame(maxWidth: 520)
    }

    /// The end of the list, after what has just grown is laid out.
    private func toEnd(_ scroll: ScrollViewProxy) {
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(50))
            withAnimation(still ? nil : .easeOut(duration: 0.25)) { scroll.scrollTo("list", anchor: .bottom) }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Button(action: onSample) {
                MountainWindow(mountain: windows.mountain, win: windows.sample, night: ski.colors.dark, line: 3.6)
                    .frame(maxWidth: .infinity).frame(height: 300)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(alignment: .topLeading) {
                        GudiText(S.appDaySample, 12, 700).foregroundStyle(.white).padding(.horizontal, 10).padding(.vertical, 4)
                            .background(Color(rgb: 0x080E1C).opacity(0.62), in: RoundedRectangle(cornerRadius: 12, style: .continuous)).padding(12)
                    }
            }
            .buttonStyle(.plain).accessibilityLabel(S.appEmptySampleA11y)
            GudiText(S.appMdEmpty, 20, 700).foregroundStyle(ski.colors.ink).multilineTextAlignment(.center)
            Button(action: onRecord) {
                GudiText(S.appMdRecord, 16, 700).foregroundStyle(ski.colors.snow)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(ski.colors.ink, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 24).frame(maxWidth: .infinity)
    }

    /// The example day: last, dimmed, and says it is not counted.
    private var sample: some View {
        Button(action: onSample) {
            HStack(spacing: 12) {
                MountainWindow(mountain: windows.mountain, win: windows.sample, night: ski.colors.dark, line: 2.4)
                    .frame(width: 72, height: 72).clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        GudiText(S.appEmptySampleTitle, 16, 700).foregroundStyle(ski.colors.ink)
                        Spacer(minLength: 8)
                        GudiText(S.appDaySample, 12, 700).foregroundStyle(ski.colors.accent)
                    }
                    GudiText(S.appMdSampleNote, 13).foregroundStyle(ski.colors.muted)
                }
            }
            .padding(10).frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .background(ski.colors.paper.opacity(0.5), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .opacity(0.8)
        }
        .buttonStyle(.plain).accessibilityLabel(S.appEmptySampleA11y)
    }
}

private struct TripCard: View {
    let t: TripCardValues
    /// One column per day, oldest first; the newest bold (MY1).
    var bars: [Float] = []
    /// The words of the list by date (DD2): "days" and Android's word for descents, and two rows from text scale 1.3, or where a word would be broken.
    var byDate = false
    @Environment(\.ski) private var ski
    @Environment(\.dynamicTypeSize) private var dts
    var body: some View {
        let c = ski.colors
        let cells: [(String, String)] = [
            (String(t.days), byDate ? DatesText.word(S.appMdDays(count: t.days), t.days) : S.appDaysTitle),
            (String(t.descents), byDate ? DatesText.word(S.appMdRuns(count: t.descents), t.descents) : S.appRecRuns),
            (DayRec.LiveNumbers.metres(t.dropM), S.appRecMDown), (String(format: "%.1f", t.km), S.appRecKmSki),
        ]
        VStack(alignment: .leading, spacing: 10) {
            GudiText(S.appDaysTripTitle, 18, 700).foregroundStyle(c.ink).accessibilityAddTraits(.isHeader)
            if dts.isAccessibilitySize || (byDate && StatColumns.tripInTwoRows(cells.map(\.1), dts)) {
                VStack(spacing: 10) {
                    HStack(alignment: .top) { cell(cells[0]); cell(cells[1]) }
                    HStack(alignment: .top) { cell(cells[2]); cell(cells[3]) }
                }
            } else {
                HStack(alignment: .top, spacing: 8) { ForEach(0..<4, id: \.self) { cell(cells[$0]) } }
            }
            if !bars.isEmpty {
                HStack(alignment: .bottom, spacing: 4) {
                    ForEach(0..<bars.count, id: \.self) { i in
                        UnevenRoundedRectangle(topLeadingRadius: 4, topTrailingRadius: 4)
                            .fill(i == bars.count - 1 ? c.accent : c.accent.opacity(0.38))
                            .frame(maxWidth: .infinity).frame(height: 56 * CGFloat(bars[i]))
                    }
                }
                .frame(height: 56, alignment: .bottom).environment(\.layoutDirection, .leftToRight).accessibilityHidden(true)
            }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
        .background(c.paper.opacity(0.85), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func cell(_ x: (String, String)) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            GudiNumber(x.0, 28).foregroundStyle(ski.colors.ink)
            GudiText(x.1, 12).foregroundStyle(ski.colors.muted).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

private struct DayCard: View {
    let d: DayCardValues
    let windows: MyDaysWindows
    let action: () -> Void
    @Environment(\.ski) private var ski
    @Environment(\.dynamicTypeSize) private var dts
    var body: some View {
        let c = ski.colors
        Button(action: action) {
            let win = MountainWindow(mountain: windows.mountain, win: windows.wins[d.start], night: c.dark, line: 2.6)
            let info = VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline) {
                    GudiText(d.dateText, 16, 700).foregroundStyle(c.ink)
                    Spacer(minLength: 8)
                    switch d.tag {
                    case .record: GudiText(S.appMdRtSpeed, 11.5, 700).foregroundStyle(c.accent)
                    case .cut: GudiText(S.appDaysCut, 11.5, 700).foregroundStyle(c.red)
                    case .none: EmptyView()
                    }
                }
                GudiText(d.hoursText, 12.5).foregroundStyle(c.muted).environment(\.layoutDirection, .leftToRight)
                HStack(alignment: .top, spacing: 8) {
                    mini(String(d.descents), S.appRecRuns)
                    mini(DayRec.LiveNumbers.metres(d.dropM), S.appRecMDown)
                    mini(DayRec.LiveNumbers.maxKmh(d.maxKmh), S.appRecKmhMax)
                }
                if let st = windows.strips[d.start], !st.isEmpty { SpeedStrip(bands: st, night: c.dark).frame(height: 6) }
            }
            Group {
                if dts.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 10) {
                        win.frame(maxWidth: .infinity).frame(height: 160).clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        info
                    }
                } else {
                    HStack(spacing: 12) {
                        win.frame(width: 104, height: 104).clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        info.frame(maxWidth: .infinity, alignment: .leading)
                        Image(systemName: "chevron.forward").foregroundStyle(c.muted)
                    }
                }
            }
            .padding(10).frame(maxWidth: .infinity, alignment: .leading)
            .background(c.paper.opacity(0.85), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    private func mini(_ v: String, _ l: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            GudiNumber(v, 20).foregroundStyle(ski.colors.ink)
            GudiText(l, 11).foregroundStyle(ski.colors.muted).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// One strip over a day's descents only (no lifts): each cell in the speed light of its band, left to right.
struct SpeedStrip: View {
    let bands: [Int]
    let night: Bool
    var body: some View {
        Canvas { ctx, size in
            let ramp = night ? DayPaint.night : DayPaint.day
            let cells = MyDaysRules.cells(bands, 48)
            guard !cells.isEmpty else { return }
            let w = size.width / CGFloat(cells.count)
            for i in cells.indices {
                ctx.fill(Path(CGRect(x: CGFloat(i) * w, y: 0, width: w + 1, height: size.height)), with: .color(Color(rgb: ramp[min(max(cells[i], 0), ramp.count - 1)])))
            }
        }
        .clipShape(Capsule()).environment(\.layoutDirection, .leftToRight).accessibilityHidden(true)
    }
}

/// "Your records": only against yourself, on the phone, never a table. The headline numbers per record, no place.
struct RecordsSheet: View {
    let rows: [DayRecord]
    @Environment(\.ski) private var ski
    var body: some View {
        let c = ski.colors
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                GudiText(S.appDayRecords, 24, 700).foregroundStyle(c.ink).accessibilityAddTraits(.isHeader)
                if rows.isEmpty {
                    GudiText(S.appRecordsEmptyTitle, 17, 700).foregroundStyle(c.ink)
                    GudiText(S.appRecordsEmptyText, 14).foregroundStyle(c.muted)
                } else {
                    ForEach(rows) { r in
                        HStack(alignment: .firstTextBaseline) {
                            GudiText(r.title, 15).foregroundStyle(c.ink).frame(maxWidth: .infinity, alignment: .leading)
                            GudiNumber(r.value, 18, weight: 700).foregroundStyle(c.ink)
                        }
                        .padding(14).background(c.paper.opacity(0.85), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .accessibilityElement(children: .combine)
                    }
                }
                GudiText(S.appRecordsPrivate, 13).foregroundStyle(c.muted).padding(.top, 6)
                GudiText(S.appRecordsSampleNote, 13).foregroundStyle(c.muted)
            }
            .padding(20).frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(c.snow)
    }
}

/// The live screen: loads the days store, works each day out, lists the ones with a real descent.
struct MyDaysScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.ski) private var ski
    @State private var cards: [DayCardValues] = []
    @State private var trip: TripCardValues?
    @State private var records: [DayRecord] = []
    @State private var showRecords = false
    @State private var windows = MyDaysWindows()

    var body: some View {
        Screen(title: S.appDaysTitle) {
            if DaysByDate.on { DatesView().foregroundStyle(ski.colors.ink) } else {
                MyDaysList(windows: windows, trip: trip, days: cards, recordsCount: records.count,
                           onDay: { model.go(.day($0)) }, onSample: { model.go(.daySample) },
                           onRecords: { model.go(.records) }, onRecord: { model.go(.record) })
                    .foregroundStyle(ski.colors.ink)
            }
        }
        .sheet(isPresented: $showRecords) { RecordsSheet(rows: records).escapeAction { showRecords = false }.environment(\.ski, ski).presentationDetents([.medium, .large]) }
        .onAppear { if !DaysByDate.on { load() } }
    }

    private func load() {
        let entries = (try? DayStore(dir: DayRecorder.folder))?.days() ?? []
        records = DaysScreen.records(MomentsStore.history(DayRecorder.folder))
        Task {
            var out: [DayCardValues] = []
            var sums: [(descents: Int, dropM: Double, skiM: Double)] = []
            var jobs: [(start: Int64, url: URL, segs: [DayRec.Segment])] = []
            for e in entries.reversed() {
                guard let r = await DayEngine.shared.final(e, dir: DayRecorder.folder), let s = DayListRules.row(e.start, r) else { continue }
                out.append(DayCardValues(start: e.start, dateText: Self.date(e.start), hoursText: clock(s.from) + (s.to.map { " \u{2013} " + clock($0) } ?? ""),
                                         descents: s.descents, dropM: s.dropM, maxKmh: s.maxKmh, tag: .none))
                sums.append((s.descents, s.dropM, s.distM))
                jobs.append((e.start, e.url, r.segments))
            }
            cards = out
            let t = MyDaysRules.sum(sums)
            trip = out.isEmpty ? nil : TripCardValues(days: t.days, descents: t.descents, dropM: t.dropM, km: t.km)
            await loadWindows(jobs)
        }
    }

    /// One picture for every card, then a window per day; the example day's window too. A day that cannot be read keeps a plain tint.
    private func loadWindows(_ jobs: [(start: Int64, url: URL, segs: [DayRec.Segment])]) async {
        let night = ski.colors.dark, terrain = model.terrainURL
        let m = await PaintedMountain.load(night: night, terrainURL: terrain)
        var w = MyDaysWindows(mountain: m)
        for j in jobs {
            let url = j.url, segs = j.segs
            let day = await Task.detached { WinData.paint(journal: url, segments: segs) }.value
            if let m { w.wins[j.start] = WinData.make(m, day: day) }
            w.strips[j.start] = MyDaysRules.strip(day.lines.map { MyDaysRules.Line(band: $0.band, t: $0.t) })
        }
        w.sample = await Self.sampleWindow(m)
        windows = w
    }

    static func sampleWindow(_ m: PaintedMountain?) async -> WinData? {
        guard let m, let se = SampleDay.entry(), let sr = await DayEngine.shared.final(se, dir: SampleDay.folder) else { return nil }
        let url = se.url, segs = sr.segments
        return WinData.make(m, day: await Task.detached { WinData.paint(journal: url, segments: segs) }.value)
    }

    private static func date(_ ms: Int64) -> String {
        let f = DateFormatter(); f.timeZone = tbilisi; f.dateStyle = .medium; f.timeStyle = .none
        f.locale = Locale(identifier: Strings.shared.lang.rawValue)
        return f.string(from: Date(timeIntervalSince1970: Double(ms) / 1000))
    }
}
