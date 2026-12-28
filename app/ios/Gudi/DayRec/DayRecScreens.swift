import SwiftUI
import GudiData
import GudiDomain

/// The ski day's screens (round 29, decision 76): recording
/// ("Record"), the end of the day with its timeline, and my days. Android's dayrec/ui. Nothing here sends a reading.
@ViewBuilder func dayRecScreen(_ r: Route) -> some View {
    switch r {
    case .record: RecordScreen()
    case .days: MyDaysScreen()
    case .others: OtherRecordingsScreen()
    // I3 session 6: a day opens on the ridge page (I8c), its share on the story flow (I9), the records on their page; the old
    // `DayScreen` stays in the file for the replay's sake
    // by date, a recording that is not a ski day has its own end in place of the ridge page (`OtherRecordings.swift`)
    case .day(let start): if DaysByDate.on { DayOrOther(start: start) { DayRidgeRoute(start: start, sample: false) } } else { DayRidgeRoute(start: start, sample: false) }
    case .daySample: DayRidgeRoute(start: 0, sample: true)
    case .story(let start): StoryRoute(start: start, sample: false)
    case .storySample: StoryRoute(start: 0, sample: true)
    case .records: RecordsRoute()
    case .replay(let start): ReplayScreen(start: start)
    case .replaySample: ReplayScreen(start: 0, sample: true)
    case .storyDate(let date): StoryRoute(start: 0, sample: false, date: date)
    case .replayDate(let date): ReplayScreen(start: 0, date: date)
    default: EmptyView()
    }
}

/// The shell's entry routes of the finished day parts (they need the model for the way back).
private struct DayRidgeRoute: View {
    let start: Int64, sample: Bool
    @Environment(AppModel.self) private var model
    var body: some View {
        // by date (step B): the day of the recording's date; one recording is the same page
        if DaysByDate.on, !sample {
            DayOfDate(start: start, onShare: { model.go(.story($0)) }, onShareDate: { model.go(.storyDate($0)) },
                      onFilm: { model.go(.replay($0)) }, onFilmDate: { model.go(.replayDate($0)) }, onBack: { model.back() })
        } else {
            DayRidgeLoader(start: start, sample: sample, onShare: { model.go(sample ? .storySample : .story(start)) },
                           onFilm: { model.go(sample ? .replaySample : .replay(start)) }, onBack: { model.back() })
        }
    }
}
private struct StoryRoute: View {
    let start: Int64, sample: Bool
    var date: String?
    @Environment(AppModel.self) private var model
    var body: some View {
        StoryFlow(start: start, date: date, sample: sample, onSeeMountain: { model.go(date.map { Route.replayDate($0) } ?? (sample ? .replaySample : .replay(start))) }, onBack: { model.back() })
    }
}
private struct RecordsRoute: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        RecordsLoader(onOpenDay: { if let s = Int64($0) { model.go(.day(s)) } }, onRecord: { model.go(.record) }, onBack: { model.back() })
    }
}

/// Loads the network once and works days out in the background; a day's result is kept next to its journal.
actor DayEngine {
    static let shared = DayEngine()
    private var analyzer: DayRec.Analyzer?

    /// The analyser, built once from the packaged data (the moments read its network and thresholds too).
    /// Not `analyzer()`: that name is the stored property's.
    func ready() -> DayRec.Analyzer? {
        if let analyzer { return analyzer }
        func data(_ n: String) -> Data? { Bundle.main.url(forResource: n, withExtension: "json", subdirectory: "Data").flatMap { try? Data(contentsOf: $0) } }
        guard let p = data("dayrec-params"), let rl = data("runs-and-lifts"), let t = data("terrain"),
              let params = try? DayRec.Params(p), let terrain = try? Terrain.parse(t),
              let net = try? DayRec.Net(runsAndLifts: rl, terrain: terrain, params: params) else { return nil }
        analyzer = DayRec.Analyzer(net: net, params: params)
        return analyzer
    }

    /// The truth of a day: the saved result if it is of this algorithm, else worked out from the journal (and saved).
    func final(_ e: DayStore.Entry, dir: URL) -> DayRec.Analysis? {
        guard let a = ready() else { return nil }
        let file = dir.appendingPathComponent("\(e.start).json")
        let open = (try? Data(contentsOf: e.url)).flatMap(DayJournal.read)
        if let d = try? Data(contentsOf: file), let r = try? JSONDecoder().decode(DayRec.Analysis.self, from: d),
           r.analysis == a.params.analysis, r.points == open?.points.count { return r }
        guard let day = open else { return nil }
        if tail?.url == e.url { tail = nil; kept = nil } // the recording is over: nothing of its live view is needed
        let r = a.final(day, holes: true)
        if let d = try? JSONEncoder().encode(r) { try? d.write(to: file, options: .atomic) }
        return r
    }

    /// Leaves nothing of a recording that was deleted.
    func forget(_ start: Int64, dir: URL) {
        if !FileManager.default.fileExists(atPath: dir.appendingPathComponent("\(start).jsonl").path) { RecordingDelete.delete(start, dir: dir) }
    }

    /// The day so far, for the recording's own screens: without the descents that only a hole shows, and never saved, so what they draw
    /// does not depend on the rule of the saved result. The last answer is kept while no reading was added.
    func sofar(_ e: DayStore.Entry) -> DayRec.Analysis? {
        guard let a = ready(), let day = journal(e) else { return nil }
        if let k = kept, k.start == e.start, k.points == day.points.count, k.events == day.events.count { return k.result }
        let r = a.final(day)
        kept = (e.start, day.points.count, day.events.count, r)
        return r
    }
    private var kept: (start: Int64, points: Int, events: Int, result: DayRec.Analysis)?

    /// The journal being written, read so far: only what was added since the last time is decoded.
    func journal(_ e: DayStore.Entry) -> DayJournal.Day? {
        if tail?.url != e.url { tail = (e.url, DayJournal.Tail()) }
        return tail!.reader.read(e.url)
    }
    private var tail: (url: URL, reader: DayJournal.Tail)?

    /// The live view of readings kept in memory (the recorder's last 20 minutes).
    func live(points: [DayJournal.Point], header: DayJournal.Header) -> DayRec.Live? {
        guard let a = ready(), !points.isEmpty else { return nil }
        return a.live(DayJournal.Day(header: header, points: points, events: [], cut: false))
    }

    /// The day's four numbers so far, worked out from the whole open journal (the live sheets, I3 session 6); nothing is saved. The same
    /// analysis as `sofar`, so one pass serves both.
    func totals(_ e: DayStore.Entry) -> LiveDayNumbers? {
        guard let st = sofar(e)?.stats else { return nil }
        return LiveDayNumbers(descents: st.descents, dropM: st.dropM, distM: st.skiDistM, topKmh: st.maxKmh)
    }

    /// What the phone is doing now, from the last 20 minutes of the open journal.
    func live(_ e: DayStore.Entry) -> DayRec.Live? {
        guard let a = ready(), var day = journal(e), let last = day.points.last?.t else { return nil }
        day.points = day.points.filter { $0.t > last - 1_200_000 }
        return a.live(day)
    }
}

/// The resort's clock (UTC+4), the one the whole ski day counts in.
let tbilisi = TimeZone(identifier: "Asia/Tbilisi") ?? .gmt

func clock(_ ms: Int64) -> String {
    var c = Calendar(identifier: .gregorian); c.timeZone = tbilisi
    let d = Date(timeIntervalSince1970: Double(ms) / 1000)
    return String(format: "%02d:%02d", c.component(.hour, from: d), c.component(.minute, from: d))
}

private func dayName(_ ms: Int64) -> String {
    let f = DateFormatter(); f.timeZone = tbilisi; f.dateStyle = .medium; f.timeStyle = .none
    f.locale = Locale(identifier: Strings.shared.lang.rawValue)
    return f.string(from: Date(timeIntervalSince1970: Double(ms) / 1000))
}

// MARK: recording

private struct RecordScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.ski) private var ski
    @State private var oneDescent = false
    @State private var live: DayRec.Live?
    @State private var sofar: DayRec.Analysis?
    @State private var ticks = 0
    @State private var start = RecordStart()
    @Environment(\.colorScheme) private var scheme
    @Environment(\.layoutDirection) private var layoutDir
    @Environment(\.dynamicTypeSize) private var dts

    var body: some View {
        let c = ski.colors
        Screen(title: S.appRecSign) {
            if let rec = model.dayRecorder {
                ScrollView {
                    VStack(spacing: 18) {
                        content(rec)
                    }
                    .padding(16).frame(maxWidth: 520)
                }
                .sheet(isPresented: Binding(get: { start.card != nil }, set: { if !$0 { start.close() } })) {
                    if let card = start.card ?? start.shown {
                        RecordCardSheet(card: card, single: start.single,
                                        onAnswer: { accept, one in start.answer(accept: accept, oneDescent: one, rec) }, onClose: { start.close() })
                            .gudiColors(night: scheme == .dark)
                            .environment(\.layoutDirection, layoutDir).environment(\.dynamicTypeSize, dts)
                            .presentationDragIndicator(.hidden)
                    }
                }
            }
        }
        .foregroundStyle(c.ink)
        .task(id: model.dayRecorder?.recording) {
            // the live view every few seconds, the day so far every two minutes (Android's DayRec.live and sofar)
            while !Task.isCancelled, let rec = model.dayRecorder, rec.recording {
                if let e = DayStore.latest() {
                    live = await DayEngine.shared.live(e)
                    if ticks % 24 == 0 { sofar = await DayEngine.shared.sofar(e) }
                    // one descent (section י 1a): it stops by itself the moment the analyser says the descent is over
                    if rec.runMode == "run", live?.autostop != nil { rec.stop(reason: "auto") }
                }
                ticks += 1
                try? await Task.sleep(for: .seconds(5))
            }
        }
    }

    @ViewBuilder private func content(_ rec: DayRecorder) -> some View {
        let c = ski.colors
        if let m = rec.idleWarnMin {
            Text(S.appDayrecIdle(min: String(m))).font(ski.type.text(13)).foregroundStyle(c.muted)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        switch rec.state {
        case .recording(let since, _):
            // the counter ticks every second from the tap, not only when something else redraws the screen
            TimelineView(.periodic(from: .now, by: 1)) { ctx in
                Text(S.appRecNow(time: DayRec.LiveNumbers.elapsed(ms: Int64(max(0, ctx.date.timeIntervalSince(since)) * 1000))))
                    .font(ski.type.text(14)).foregroundStyle(c.muted).monospacedDigit()
            }
            Text(DayRec.LiveNumbers.speedText(rec.liveSpeed)).font(ski.type.display(120)).monospacedDigit()
            Text(S.appRecUnit).font(ski.type.text(14)).foregroundStyle(c.muted)
            Text(whatNow()).font(ski.type.text(16, .bold)).multilineTextAlignment(.center)
            if weak(rec) { Text(S.appRecWeakTitle).font(ski.type.text(14)).foregroundStyle(c.red) }
            HStack(spacing: 10) {
                Num(value: DayRec.LiveNumbers.maxKmh(live?.maxKmh ?? sofar?.stats?.maxKmh), label: S.appRecMax)
                Num(value: String(sofar?.stats?.descents ?? 0), label: S.appRecRuns)
                Num(value: DayRec.LiveNumbers.km(sofar?.stats?.skiDistM), label: S.appRecDist)
                Num(value: DayRec.LiveNumbers.metres(sofar?.stats?.dropM), label: S.appRecDrop)
            }
            Text(S.appRecPermPocket).font(ski.type.text(13)).foregroundStyle(c.muted)
            Button { rec.stop(); if let e = DayStore.latest() { model.go(.day(e.start)) } } label: {
                // an explicit label colour: the screen's ink would make it the same as the tint (an empty bar)
                Text(S.appRecStop).font(ski.type.display(26)).foregroundStyle(c.snow).frame(maxWidth: .infinity, minHeight: 56)
            }
            .buttonStyle(.borderedProminent).tint(c.ink)
        case .denied:
            Text(S.appRecErrPerm).font(ski.type.text(16))
            Button(S.appRecSettings) { if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) } }
        case .approximate:
            Text(S.appRecErrPrecise).font(ski.type.text(16))
            Button(S.appRecSettings) { if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) } }
        case .interrupted:
            Text(S.appRecCutTitle).font(ski.type.display(32))
            Text(S.appRecCutText).font(ski.type.text(16))
            Button { start.resume(rec) } label: {
                Text(S.appRecCutGo).font(ski.type.text(17, .bold)).foregroundStyle(c.snow).frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(.borderedProminent).tint(c.ink)
            Button(S.appRecCutClose) { rec.dismissInterrupted() }
        case .idle, .asking, .full:
            Text(S.appRecSignSub).font(ski.type.text(14)).foregroundStyle(c.muted)
            Picker("", selection: $oneDescent) {
                Text(S.appRecAll).tag(false)
                Text(S.appRecOne).tag(true)
            }
            .pickerStyle(.segmented)
            Button { start.begin(rec, oneDescent: oneDescent) } label: {
                Text(S.appRecSign).font(ski.type.display(30)).frame(maxWidth: .infinity, minHeight: 64)
            }
            .buttonStyle(.borderedProminent).tint(c.red)
            Button(S.appDaysTitle) { model.go(.days) }.font(ski.type.text(16, .bold))
        }
    }

    private func whatNow() -> String {
        guard let ch = live?.events.last else { return "" }
        switch ch.act {
        case "lift": return S.appRecOnLift(lift: ch.lift ?? "")
        case "ski":
            if let runs = ch.runs, !runs.isEmpty { return S.appRecOnRun(run: runs.joined(separator: " · ")) + " (\(S.appRecProbably))" }
            return ch.runs == nil ? S.appRecOff : S.appRecProbably
        case "walk": return S.appRecWalking
        case "stand": return S.appRecStanding
        default: return ""
        }
    }

    private func weak(_ rec: DayRecorder) -> Bool {
        guard case .recording(let since, _) = rec.state else { return false }
        return DayRec.LiveNumbers.weakGps(now: DayRecorder.ms(Date()), lastFix: rec.last?.t ?? 0, startedAt: DayRecorder.ms(since))
    }
}

/// A descent in the day's timeline (round 29): the speed on its own colour, the runs and the time, and a tap opens the
/// card with the four numbers. Android's `DescentCard`.
private struct DescentCard: View {
    let d: DayRec.DayModel.Descent
    let at: String
    let name: (String) -> String
    let color: (String) -> Color?
    @Environment(\.ski) private var ski
    @State private var open = false

    /// The analysis speaks in keys of runs; the skier reads their names (PARITY 17).
    private var shown: [String] {
        var out: [String] = []
        for leg in d.runs {
            var names: [String] = []
            for key in keys(leg) { names.append(name(key)) }
            out.append(shortRuns(names))
        }
        return out
    }

    /// The keys of one leg ("Tatra 1 · Tatra 2" is a shared one).
    private func keys(_ leg: String) -> [String] {
        leg.components(separatedBy: " · ")
    }

    /// The colour of the descent: its first run's.
    private var tint: Color {
        guard let leg = d.runs.first, let key = keys(leg).first, let c = color(key) else { return ski.colors.muted }
        return c
    }

    var body: some View {
        let c = ski.colors
        let fast: Bool = (d.maxKmh ?? 0) >= 25
        let speed: String = DayRec.LiveNumbers.maxKmh(d.maxKmh)
        let names: [String] = shown
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                Text(speed + " " + S.appRecUnit)
                    .font(ski.type.text(15, .bold)).foregroundStyle(fast ? Color.white : Color(rgb: 0x13233A))
                    .padding(.horizontal, 8).padding(.vertical, 6)
                    .background(Color(rgb: DayRec.SpeedScale.rgb(d.maxKmh)))
                VStack(alignment: .leading, spacing: 2) {
                    if names.isEmpty {
                        Text(S.appDayOff).font(ski.type.text(17, .bold))
                    } else {
                        ForEach(Array(names.enumerated()), id: \.offset) { _, n in Text(n).font(ski.type.display(22)) }
                        if d.offRuns { Text(S.appDayOff).font(ski.type.text(12)).foregroundStyle(c.muted) }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(at).font(ski.type.text(12)).foregroundStyle(c.muted)
            }
            .frame(minHeight: 64)
            .padding(.horizontal, 12).padding(.vertical, 8)
            if open {
                // the four numbers of the descent, and when the top speed was (a number is a fact, not a goal)
                numbers
                .padding(.horizontal, 12).padding(.bottom, 4)
                if let m = d.maxAt {
                    Text(S.appDayTopAt(time: clock(m))).font(ski.type.text(12)).foregroundStyle(c.muted)
                        .padding(.horizontal, 12).padding(.bottom, 10)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tint.opacity(0.10))
        .contentShape(Rectangle())
        .onTapGesture { open.toggle() }
        .accessibilityAddTraits(.isButton)
    }

    /// The four numbers of the descent.
    private var numbers: some View {
        let avg: String = DayRec.LiveNumbers.maxKmh(d.avgKmh)
        let minutes: String = String(Int((d.movingS / 60).rounded()))
        let km: String = String(format: "%.1f", d.distM / 1000)
        let drop: String = String(Int(d.dropM.rounded()))
        return HStack(spacing: 8) {
            Num(value: avg, label: S.appDayAvg, size: 28)
            Num(value: minutes, label: S.appDayTime, size: 28)
            Num(value: km, label: S.appRecDist, size: 28)
            Num(value: drop, label: S.appRecDrop, size: 28)
        }
    }
}

/// "Tatra 1 · Tatra 2" as the map says it: "Tatra 1 · 2" (Android's `shortRuns`).
func shortRuns(_ names: [String]) -> String {
    let all = names.joined(separator: " · ")
    guard names.count > 1, let first = names.first, let cut = first.lastIndex(of: " ") else { return all }
    let stem = String(first[first.startIndex..<cut])
    guard !stem.isEmpty, names.dropFirst().allSatisfy({ $0.hasPrefix(stem + " ") }) else { return all }
    return ([first] + names.dropFirst().map { String($0.dropFirst(stem.count + 1)) }).joined(separator: " · ")
}

private struct Num: View {
    let value: String, label: String
    var size: CGFloat = 34
    @Environment(\.ski) private var ski
    var body: some View {
        VStack(spacing: 2) {
            GudiNumber(value, size, weight: 400).foregroundStyle(ski.colors.ink)
            GudiText(label, 11).foregroundStyle(ski.colors.muted).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(ski.colors.paper)
        .overlay(Rectangle().stroke(ski.colors.ink.opacity(0.15)))
    }
}

extension DayStore {
    /// The newest day's entry on the phone, whatever its state.
    @MainActor static func latest() -> Entry? { (try? DayStore(dir: DayRecorder.folder))?.days().last }
}

// MARK: my days

struct DaysScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.ski) private var ski
    @State private var days: [DayStore.Entry] = []
    @State private var stats: [Int64: DayRec.Stats] = [:]
    /// The personal records, as the moments title them (the history's numbers only, never a place).
    @State private var records: [DayRecord] = []
    /// The day (or 0: everything) waiting for its second tap.
    @State private var sure: Int64?

    var body: some View {
        let c = ski.colors
        Screen(title: S.appDaysTitle) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if days.isEmpty { Text(S.appDaysEmpty).font(ski.type.text(16)).foregroundStyle(c.muted) }
                    if !records.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(S.appDayRecords).font(ski.type.display(26))
                            ForEach(records) { r in
                                HStack {
                                    Text(r.title).font(ski.type.text(16)).frame(maxWidth: .infinity, alignment: .leading)
                                    Text(r.value).font(ski.type.text(16, .bold))
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14).background(c.paper)
                        .overlay(Rectangle().strokeBorder(c.rule, lineWidth: 1))
                    }
                    ForEach(days.reversed(), id: \.start) { e in
                        HStack {
                            Button { model.go(.day(e.start)) } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(dayName(e.start)).font(ski.type.text(17, .bold))
                                    Text(stats[e.start].map { S.appDaysItem(n: String($0.descents), max: DayRec.LiveNumbers.maxKmh($0.maxKmh)) } ?? "…")
                                        .font(ski.type.text(14)).foregroundStyle(c.muted)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            Button(sure == e.start ? S.appDaysDeleteSure : S.appDaysDelete) {
                                if sure == e.start { DayStore.deleteDay(e); sure = nil; load() } else { sure = e.start }
                            }
                            .font(ski.type.text(14, .bold)).foregroundStyle(c.red)
                        }
                        .padding(14).background(c.paper)
                    }
                    // the example day (round 29): always there, after the real days, and never counted
                    Button { model.go(.daySample) } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(S.appDaySample).font(ski.type.text(17, .bold)).foregroundStyle(c.glacier)
                            Text(S.appDaySampleNote).font(ski.type.text(14)).foregroundStyle(c.muted)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(14).background(c.paper)
                    if !days.isEmpty {
                        Button(sure == 0 ? S.appDaysDeleteAllSure : S.appDaysDeleteAll) {
                            if sure == 0 { DayStore.deleteAll(); MomentsStore.clear(DayRecorder.folder); sure = nil; load() } else { sure = 0 }
                        }
                        .font(ski.type.text(14, .bold)).foregroundStyle(c.red).padding(.top, 8)
                    }
                }
                .padding(16).frame(maxWidth: 520).foregroundStyle(c.ink)
            }
        }
        .onAppear(perform: load)
    }

    private func load() {
        days = (try? DayStore(dir: DayRecorder.folder))?.days() ?? []
        records = DaysScreen.records(MomentsStore.history(DayRecorder.folder))
        Task {
            for e in days {
                if let r = await DayEngine.shared.final(e, dir: DayRecorder.folder), let s = r.stats { stats[e.start] = s }
            }
        }
    }
}

/// One personal record on the "My days" card.
struct DayRecord: Identifiable {
    let id: String, title: String, value: String
}

extension DaysScreen {
    /// The personal records the history holds, in the order of the moments, each in the unit its line says.
    static func records(_ history: DayRec.History?) -> [DayRecord] {
        guard let best = history?.best else { return [] }
        var out: [DayRecord] = []
        for what in ["max_kmh", "longest_m", "drop_m", "descents", "ski_dist_m"] {
            guard let v = best[what],
                  let title = MomentText.render(MomentText.Part(key: "moment.record.\(what).title"), seed: 0) else { continue }
            let value: String
            switch what {
            case "max_kmh": value = "\(Int(v.rounded())) \(S.appRecUnit)"
            case "longest_m", "ski_dist_m": value = S.commonUnitKm(n: MomentText.dec(v / 1000))
            case "drop_m": value = S.commonUnitM(n: String(Int(v.rounded())))
            default: value = String(Int(v.rounded()))
            }
            out.append(DayRecord(id: what, title: title, value: value))
        }
        return out
    }
}

extension DayStore {
    /// The user's delete of one recording (the day of a date, "Other recordings"): its own files and its server row
    /// (`RecordingDelete`), and the last shared video, whichever recording it was of. No other recording is touched.
    @MainActor static func deleteDay(_ e: Entry) {
        let dir = e.url.deletingLastPathComponent(), start = e.start
        RecordingDelete.delete(start, dir: dir)
        try? FileManager.default.removeItem(at: ShareVideo.file)
        // a result that was being worked out while it was deleted is written after it: the same delete again, behind it
        Task { await DayEngine.shared.forget(start, dir: dir) }
        DayUploadCenter.shared.kick()
    }
    @MainActor static func deleteAll() {
        guard let store = try? DayStore(dir: DayRecorder.folder) else { return }
        DayUploadStore(dir: DayRecorder.folder).deletingAll(store.days().map(\.start),
                                                            hasSession: GroupService.shared.serverClient?.userId() != nil)
        store.deleteAll()
        DayUploadCenter.shared.kick()
    }
}

// MARK: the end of the day

private struct DayScreen: View {
    let start: Int64
    /// The example day (round 29): it lives in the caches, not in the days' folder, and is never counted.
    var sample = false
    @Environment(AppModel.self) private var model
    @Environment(\.ski) private var ski
    @State private var day: DayRec.DayModel.Day?
    @State private var story: DayRec.Moments?
    @State private var track: DayTrack?
    @State private var failed = false
    @State private var mapSource: (journal: URL, segments: [DayRec.Segment])?

    /// The name to show for a run key, as the map shows it (PARITY 17).
    private func runTitle(_ key: String) -> String {
        model.runs?.pistes.first { $0.key == key }.map(runName(_:)) ?? key
    }

    /// The colour of a run by its key, for the descent's card.
    private func runColor(_ key: String) -> Color? {
        model.runs?.pistes.first { $0.key == key }.map { ski.colors.run($0.color) }
    }

    var body: some View {
        let c = ski.colors
        Screen(title: S.appDayTitle) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if sample {
                        GudiText(S.appDaySampleNote, 14, 700).foregroundStyle(c.glacier)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12).background(c.paper)
                    }
                    if let day {
                        let s = day.summary
                        if let m = mapSource { DayMapCard(journal: m.journal, segments: m.segments) }
                        if let story { StoryCard(story: story, summary: s, sample: sample, track: track, name: runTitle) }
                        HStack(spacing: 10) {
                            Num(value: String(s.descents), label: S.appDaySumDescents)
                            Num(value: DayRec.LiveNumbers.metres(s.dropM), label: S.appDaySumDrop)
                            Num(value: DayRec.LiveNumbers.maxKmh(s.maxKmh), label: S.appDaySumMax)
                        }
                        if let at = s.maxAt { GudiText(S.appDayTopAt(time: clock(at)), 14).foregroundStyle(c.muted) }
                        if day.chapters.isEmpty { Text(S.appDayEmpty).font(ski.type.text(16)) }
                        ForEach(Array(day.chapters.enumerated()), id: \.offset) { _, ch in
                            GudiText(ch.afternoon ? S.appDayAfternoon : S.appDayMorning, 28, 700).padding(.top, 8)
                            ForEach(Array(ch.items.enumerated()), id: \.offset) { _, it in row(it) }
                        }
                        if Map3DView.available {
                            Button { model.go(sample ? .replaySample : .replay(start)) } label: {
                                GudiText(S.appDayReplay, 16, 700).foregroundStyle(c.ink)
                                    .frame(maxWidth: .infinity, minHeight: 48)
                                    .overlay(Rectangle().stroke(c.ink, lineWidth: 1.5))
                            }
                            .buttonStyle(.plain)
                        }
                        GudiText(S.appDayNote, 12).foregroundStyle(c.muted).padding(.top, 8)
                    } else if failed {
                        Text(S.appDayEmpty).font(ski.type.text(16))
                    } else {
                        ProgressView(S.appDayLoading)
                    }
                }
                .padding(16).frame(maxWidth: 520).foregroundStyle(c.ink)
            }
        }
        .task {
            let dir = sample ? SampleDay.folder : DayRecorder.folder
            let entry = sample ? SampleDay.entry() : (try? DayStore(dir: dir))?.days().first { $0.start == start }
            guard let entry, let r = await DayEngine.shared.final(entry, dir: dir) else { failed = true; return }
            day = DayRec.DayModel.build(r, zone: tbilisi)
            mapSource = (entry.url, r.segments)
            story = await DayEngine.shared.story(entry, dir: dir, sample: sample, trip: model.trip,
                                                 recording: model.dayRecorder?.recording == true)
            let url = entry.url
            track = await Task.detached { DayTrack.read(url) }.value
        }
    }

    @ViewBuilder private func row(_ it: DayRec.DayModel.Item) -> some View {
        let c = ski.colors
        switch it {
        case .descent(let d):
            DescentCard(d: d, at: clock(d.t0), name: runTitle, color: runColor)
        case .queue(_, let m, _): Text(S.appDayQueue(min: String(m))).font(ski.type.text(13)).foregroundStyle(c.muted)
        case .rest(_, let m, let long): Text(long ? S.appDayLunch(min: String(m)) : S.appDayRest(min: String(m))).font(ski.type.text(13)).foregroundStyle(c.muted)
        case .walk(_, let dist): Text(S.appDayWalk(m: DayRec.LiveNumbers.metres(dist))).font(ski.type.text(13)).foregroundStyle(c.muted)
        }
    }
}
