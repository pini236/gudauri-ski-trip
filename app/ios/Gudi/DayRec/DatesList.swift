import SwiftUI
import GudiDomain

/// My days by date (part A1, boards DD2, DD4, DD6): a card per date with the sums of its recordings, the lines of all of them in
/// one window, and the trip card over the dates. The rules are `DaysByDate` (shared with Android); this file draws them. On by
/// `DaysByDate.enabled`; the screenshots read made-up recordings with `bydate=...`.
extension DaysByDate {
    static var on: Bool {
        #if DEBUG
        return enabled || UserDefaults.standard.string(forKey: "qa.bydate") != nil
        #else
        return enabled
        #endif
    }

    /// The recordings' folder; the screenshots' own made-up one when they ask for the list by date.
    @MainActor static func source() async -> URL {
        #if DEBUG
        if let set = UserDefaults.standard.string(forKey: "qa.bydate") { return await DatesQA.folder(set) }
        #endif
        return DayRecorder.folder
    }

    /// The menu tile's line: the trip's days and kilometres by the one count, nil when there is none (or with the list by date off).
    @MainActor static func menuLine(_ model: AppModel) async -> String? {
        guard on else { return nil }
        let dir = await source(), now = running(model)
        let c = await Task.detached { count(dir, running: now) }.value
        return c.days > 0 ? S.appMenuDaysN(count: c.days, km: DayRec.LiveNumbers.km(c.distM)) : nil
    }

    /// The recording being made now: it belongs to today and is not read as finished.
    @MainActor static func running(_ model: AppModel) -> Int64? {
        #if DEBUG
        if let s = DatesQA.running { return s }
        #endif
        return model.dayRecorder?.recording == true ? DayStore.latest()?.start : nil
    }
}

/// What the list by date shows: the cards, the newest first, the trip over them, and what is behind "Other recordings".
struct DatesShown {
    var cards: [DaysByDate.DateCard] = []
    var trip = DaysByDate.Trip()
    var others: [DaysByDate.Other] = []
    /// How many of the five records that the list counts there are, only from Gudauri (`Records.byDate`).
    var records = 0
    /// Each recording as drawn, by its start.
    var paint: [Int64: DayPaint.Day] = [:]

    /// Every recording read once: its result (worked out if it is missing, as before), its numbers and its lines.
    /// `drawing`: also the lines and the record, for the cards.
    static func load(_ dir: URL, running: Int64?, drawing: Bool = true) async -> DatesShown {
        var recs: [DaysByDate.Rec] = [], saved: [Records.SavedDay] = [], out = DatesShown()
        for e in (try? DayStore(dir: dir))?.days() ?? [] {
            let now = e.start == running
            let r = now ? nil : await DayEngine.shared.final(e, dir: dir)
            let (rec, paint) = await Task.detached { () -> (DaysByDate.Rec, DayPaint.Day?) in
                let day = (try? Data(contentsOf: e.url)).flatMap(DayJournal.read)
                let p = !drawing ? nil : r.flatMap { r in day.map { WinData.paint($0, segments: r.segments) } }
                return (DaysByDate.rec(e, day, r, running: now), p.map { DayPaint.Day(lines: $0.lines, lifts: []) })
            }.value
            recs.append(rec)
            out.paint[e.start] = paint
            if drawing, let r { saved.append(RecordsData.saved(e, r, dir: dir)) }
        }
        // the recording that holds the top speed, by the rule of the records page
        let rows = drawing ? Records.byDate(best: MomentsStore.history(dir)?.best ?? [:], recs: recs, days: saved) : []
        let top = rows.first { $0.what == "max_kmh" }?.day?.id
        out.records = rows.filter { $0.value != nil && $0.what != "steep_deg" }.count
        for i in recs.indices where recs[i].id == top { recs[i].record = true }
        out.cards = DaysByDate.dates(recs.filter { !DaysByDate.hidden($0) })
        out.others = DaysByDate.others(recs)
        out.trip = DaysByDate.trip(recs)
        return out
    }

    func lines(_ c: DaysByDate.DateCard) -> [DayPaint.Line] { c.recs.flatMap { paint[$0.start]?.lines ?? [] } }
}

/// The live list by date, inside the screen's frame.
struct DatesView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.ski) private var ski
    @State private var shown = DatesShown()
    @State private var windows = MyDaysWindows()
    @State private var records = 0
    @State private var version = 0

    var body: some View {
        MyDaysList(windows: windows, trip: nil, days: [], recordsCount: records, onDay: { _ in }, onSample: { model.go(.daySample) },
                   onRecords: { model.go(.records) }, onRecord: { model.go(.record) }, dates: shown, onDate: open, onOthers: { model.go(.others) },
                   recording: { DaysByDate.recording(model) }, onDeleteAll: { Task { await deleteAll() } })
            .task(id: version) { await load() }
    }

    /// Everything went: the empty list at once, and what is read again (the one reading that is going on stops).
    private func deleteAll() async {
        guard DayStore.deleteEverything(await DaysByDate.source(), model: model) else { return }
        shown = DatesShown(); records = 0
        version += 1
    }

    private func open(_ c: DaysByDate.DateCard) {
        // the one being recorded opens where it is recorded, not as a finished day
        DaysByDate.open(c) { r in model.go(r.state == .running ? .record : .day(r.start)) }
    }

    private func load() async {
        let dir = await DaysByDate.source()
        // one picture for every card, read beside the recordings; without it the cards keep a plain tint
        let night = ski.colors.dark, terrain = model.terrainURL
        async let picture = PaintedMountain.load(night: night, terrainURL: terrain)
        let s = await DatesShown.load(dir, running: DaysByDate.running(model))
        guard !Task.isCancelled else { return }
        records = s.records
        shown = s
        let m = await picture
        var w = MyDaysWindows(mountain: m)
        for c in s.cards {
            let all = s.lines(c), key = c.recs[0].start
            if let m {
                w.wins[key] = await Task.detached {
                    var win = WinData.make(m, day: DayPaint.Day(lines: all, lifts: []))
                    win.lines = DaysByDate.thin(win.lines)
                    return win
                }.value
            }
            w.strips[key] = MyDaysRules.strip(all.map { MyDaysRules.Line(band: $0.band, t: $0.t) })
        }
        w.sample = await MyDaysScreen.sampleWindow(m)
        if !Task.isCancelled { windows = w }
    }
}

/// A date's card: the whole card opens the date.
struct DateCardView: View {
    let d: DaysByDate.DateCard
    let windows: MyDaysWindows
    let action: () -> Void
    @Environment(\.ski) private var ski
    @Environment(\.dynamicTypeSize) private var dts

    var body: some View {
        let c = ski.colors
        Button(action: action) {
            let win = MountainWindow(mountain: windows.mountain, win: windows.wins[d.recs[0].start], night: c.dark, line: 2.6)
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

    private var info: some View {
        let c = ski.colors
        return VStack(alignment: .leading, spacing: 5) {
            // the tags at the end of the date's line, or under it when they do not fit: nothing is cut
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 8) { title; Spacer(minLength: 0); tags }
                VStack(alignment: .leading, spacing: 3) { title; HStack(alignment: .firstTextBaseline, spacing: 8) { tags } }
                VStack(alignment: .leading, spacing: 3) { title; tags }
            }
            GudiText(DatesText.hours(d), 12.5).foregroundStyle(c.muted).fixedSize(horizontal: false, vertical: true)
            switch d.show {
            case .numbers:
                // descents with no signal have no speed: no "0 km/h"
                let cells: [(String, String)] = [(String(d.descents), DatesText.word(S.appMdRuns(count: d.descents), d.descents)), (DayRec.LiveNumbers.metres(d.dropM), S.appRecMDown)]
                    + (d.maxKmh.map { [(DayRec.LiveNumbers.maxKmh($0), S.appRecKmhMax)] } ?? [])
                // large text: the speed under the other two; before that too, where a word would be broken
                StatColumns(words: cells.map { StatColumns.widest($0.1, 11, dts) }, columns: dts >= .xxxLarge ? [2, 1] : [3, 2, 1], line: 5) {
                    ForEach(cells.indices, id: \.self) { mini(cells[$0].0, cells[$0].1) }
                }
                if let st = windows.strips[d.recs[0].start], !st.isEmpty { SpeedStrip(bands: st, night: c.dark).frame(height: 6) }
            case .none: GudiText(S.appDayEmpty, 13).foregroundStyle(c.muted).fixedSize(horizontal: false, vertical: true)
            case .hours: EmptyView()
            }
        }
    }

    private var title: some View {
        GudiText(DatesText.day(d.date, Strings.shared.lang), 16, 700).foregroundStyle(ski.colors.ink)
    }

    @ViewBuilder private var tags: some View {
        if d.record { GudiText(S.appMdRtSpeed, 11.5, 700).foregroundStyle(ski.colors.accent) }
        if let at = d.cutAt { GudiText(S.appMdCut(time: DaysByDate.hm(at, d.cutTz)), 11.5, 700).foregroundStyle(ski.colors.red) }
    }

    private func mini(_ v: String, _ l: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            GudiNumber(v, 20).foregroundStyle(ski.colors.ink)
            GudiText(l, 11).foregroundStyle(ski.colors.muted).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Numbers with a label under each, in equal columns: the first of `columns` in which no label's word is broken, the last if none.
/// A short last row shares the whole width.
struct StatColumns: Layout {
    /// The widest word of each label, as drawn (`widest`).
    let words: [CGFloat]
    let columns: [Int]
    let line: CGFloat
    static let gap: CGFloat = 8

    static func widest(_ label: String, _ size: CGFloat, _ dts: DynamicTypeSize) -> CGFloat {
        let px = GudiFace.scaled(size, dts)
        return label.split(separator: " ").map { word in
            FontScript.runs(String(word)).reduce(CGFloat(0)) { $0 + ($1.text as NSString).size(withAttributes: [.font: GudiFace.uiFont($1.script, size: px, weight: 400)]).width }
        }.max().map { $0.rounded(.up) } ?? 0
    }

    static func rows(_ words: [CGFloat], _ columns: [Int], _ width: CGFloat) -> [Range<Int>] {
        func split(_ n: Int) -> [Range<Int>] { stride(from: 0, to: words.count, by: n).map { $0..<min($0 + n, words.count) } }
        let fits = columns.first { n in split(n).allSatisfy { r in r.allSatisfy { words[$0] <= cell(r.count, width) } } }
        return split(max(fits ?? columns.last ?? 1, 1))
    }

    static func cell(_ n: Int, _ width: CGFloat) -> CGFloat { max(0, (width - gap * CGFloat(n - 1)) / CGFloat(n)) }

    /// The trip card's four numbers go in two rows: from text scale 1.3, and before it where a word would be broken in a quarter of
    /// the card on the narrowest iPhone (375 less the margins 32 and the padding 28).
    static func tripInTwoRows(_ labels: [String], _ dts: DynamicTypeSize) -> Bool {
        dts >= .xxxLarge || labels.contains { widest($0, 12, dts) > cell(4, 315) }
    }

    private func height(_ r: Range<Int>, _ width: CGFloat, _ subviews: Subviews) -> CGFloat {
        r.map { subviews[$0].sizeThatFits(ProposedViewSize(width: Self.cell(r.count, width), height: nil)).height }.max() ?? 0
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let w = proposal.width ?? 300, rows = Self.rows(words, columns, w)
        return CGSize(width: w, height: rows.reduce(0) { $0 + height($1, w, subviews) } + line * CGFloat(max(rows.count - 1, 0)))
    }

    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = b.minY
        for r in Self.rows(words, columns, b.width) {
            let w = Self.cell(r.count, b.width)
            for i in r {
                subviews[i].place(at: CGPoint(x: b.minX + CGFloat(i - r.lowerBound) * (w + Self.gap), y: y), anchor: .topLeading, proposal: ProposedViewSize(width: w, height: nil))
            }
            y += height(r, b.width, subviews) + line
        }
    }
}

/// The words of a date's card.
enum DatesText {
    private static func format(_ iso: String, _ pattern: String, _ lang: Lang) -> String {
        let p = iso.split(separator: "-").compactMap { Int($0) }
        guard p.count == 3, let d = Day(p[0], p[1], p[2]) else { return iso }
        let f = DateFormatter()
        f.calendar = Day.calendar
        f.timeZone = Day.calendar.timeZone
        f.locale = lang.locale
        f.dateFormat = pattern
        return f.string(from: d.date)
    }

    /// "Thu · 14.1", from the date itself: the phone's time zone never moves it.
    static func day(_ iso: String, _ lang: Lang) -> String { format(iso, "EEE \u{00B7} d.M", lang) }

    /// "09:12–15:40 · 3 recordings"; the end's date when it is another one. The hours read left to right in every language.
    static func hours(_ d: DaysByDate.DateCard) -> String {
        let s = span(d.from, d.to, d.toDate)
        return d.recs.count > 1 ? s + " \u{00B7} " + S.appMdRecs(count: d.recs.count) : s
    }

    static func span(_ from: String, _ to: String?, _ toDate: String?) -> String {
        let s = "\u{2066}" + from + (to.map { "\u{2013}" + $0 } ?? "") + "\u{2069}"
        return toDate.map { s + " (\u{2066}" + format($0, "d.M", Strings.shared.lang) + "\u{2069})" } ?? s
    }

    /// "Tue · 12.1 · 08:41–08:53": a recording opened later says its date, not "Today" (DD22).
    static func when(_ o: DaysByDate.Other) -> String { day(o.date, Strings.shared.lang) + " \u{00B7} " + span(o.from, o.to, o.toDate) }

    /// The word of a plural under its own number: "9 runs" is "runs"; a form that has no digits stays whole.
    static func word(_ plural: String, _ n: Int) -> String {
        plural.replacingOccurrences(of: String(n), with: "").trimmingCharacters(in: .whitespaces)
    }
}
