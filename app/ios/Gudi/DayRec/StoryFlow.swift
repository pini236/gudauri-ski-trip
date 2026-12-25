import SwiftUI
import GudiData
import GudiDomain

/// The story of one day, whole: loads the day, its story, the painted mountain and the day's lines, then shows the story page
/// (with its player) and, over it, the share sheet. This is the one entry view the shell wires (`StoryFlow(start:sample:onBack:)`);
/// nothing of the day leaves the phone except what the skier shares from the sheet. With `date`: the one story of a date with several
/// recordings (boards DD55, DD56), told from their saved moments; nothing is counted or written for it.
struct StoryFlow: View {
    let start: Int64
    /// "2027-01-11"; nil: the one recording that began at `start`.
    var date: String?
    /// The screenshots' own folder; nil: the days'.
    var folder: URL?
    var sample = false
    /// The QA routes open the player or the share sheet at once.
    var playFrom: Int?
    var shareAtOnce: Bool? = nil
    var onSeeMountain: (() -> Void)?
    var onBack: () -> Void

    @Environment(AppModel.self) private var model
    @Environment(\.ski) private var ski
    @Environment(\.dynamicTypeSize) private var dts
    @State private var story: DayRec.Moments?
    @State private var summary: DayRec.DayModel.Summary?
    @State private var day: DateDay?
    @State private var dayFilm: DateMedia.Film?
    @State private var paint = DayPaint.Day(lines: [], lifts: [])
    @State private var mountain: PaintedMountain?
    @State private var loaded = false
    @State private var failed = false
    @State private var sharing: Bool?
    @State private var preview: UIImage?

    private func runTitle(_ key: String) -> String {
        "\u{2068}" + (model.runs?.pistes.first { $0.key == key }.map(runName(_:)) ?? key) + "\u{2069}"
    }

    var body: some View {
        let c = ski.colors
        ZStack {
            c.snow.ignoresSafeArea()
            if let story, let summary, loaded {
                StoryPage(story: story, summary: summary, window: MomentWindowPaint(paint: paint, mountain: mountain, night: c.dark), day: day, sample: sample,
                          preview: preview, name: runTitle, onShare: { v in sharing = v }, onBack: onBack, playFrom: playFrom)
                    .fullScreenCover(isPresented: Binding(get: { sharing != nil }, set: { if !$0 { sharing = nil } })) {
                        ShareSheet(story: story, summary: summary, paint: paint, night: c.dark, mountain: mountain, day: day, dayFilm: dayFilm, sample: sample,
                                   startVideo: sharing ?? false, onSeeMountain: onSeeMountain, onBack: { sharing = nil })
                            // a cover is its own presentation: pass the size on (S2, the AX2 share sheet kept the normal size)
                            .dynamicTypeSize(dts)
                    }
            } else if failed {
                VStack { GudiText(S.appDayEmpty, 16).foregroundStyle(c.ink); Button(S.appGBack, action: onBack).padding() }
            } else {
                ProgressView(S.appDayLoading)
            }
        }
        .task { await load() }
        .onAppear { if let s = shareAtOnce { sharing = s } }
    }

    private func load() async {
        if let date { await load(date); return }
        let dir = sample ? SampleDay.folder : DayRecorder.folder
        let entry = sample ? SampleDay.entry() : (try? DayStore(dir: dir))?.days().first { $0.start == start }
        guard let entry, let r = await DayEngine.shared.final(entry, dir: dir) else { failed = true; return }
        let day = DayRec.DayModel.build(r, zone: tbilisi)
        guard let st = await DayEngine.shared.story(entry, dir: dir, sample: sample, trip: model.trip,
                                                    recording: model.dayRecorder?.recording == true) else { failed = true; return }
        let url = entry.url, segs = r.segments, night = ski.colors.dark, terrain = model.terrainURL
        let day2 = await Task.detached { WinData.paint(journal: url, segments: segs) }.value
        let m = await PaintedMountain.load(night: night, terrainURL: terrain)
        await show(st, day.summary, day2, m)
    }

    /// Read again and not handed over: a recording can have been deleted, or a new one begun, since the day was opened.
    private func load(_ date: String) async {
        let dir: URL
        if let folder { dir = folder } else { dir = await DaysByDate.source() }
        guard let d = await DayOfDateState.read(date, dir: dir, model: model), let told = await DayEngine.shared.media(d, dir: dir),
              told.ready, let st = told.story?.shown else { failed = true; return }
        day = d; dayFilm = told.film
        await show(st, d.summary, d.paint, await PaintedMountain.load(night: ski.colors.dark, terrainURL: model.terrainURL))
    }

    private func show(_ st: DayRec.Moments, _ sm: DayRec.DayModel.Summary, _ day2: DayPaint.Day, _ m: PaintedMountain?) async {
        let night = ski.colors.dark
        story = st; summary = sm; paint = day2; mountain = m; loaded = true
        // the page's own preview of the picture, drawn once
        let words = ShareWords.make(story: st, summary: sm, day: day), hide = ShareWords.hidden(st)
        let pin = sm.maxAt.flatMap { day2.track.at($0) }
        let rtl = ski.type.lang.rtl
        preview = await Task.detached {
            ShareScene(paint: day2, hide: hide, night: night, words: words, rtl: rtl, w: 1080, h: 1350, pin: pin, mountain: m).still()
        }.value
    }
}
