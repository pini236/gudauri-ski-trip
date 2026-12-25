import SwiftUI
import UIKit
import Photos
import GudiDomain

/// The words of the picture and the video (L11): the kind of day, four numbers, "Gudi" and "Gudauri \u{B7} date". No name, no
/// place name, no coordinates; the head is the approved `moment.story.head.*` text. `day`: of a date with several recordings.
enum ShareWords {
    static func make(story: DayRec.Moments, summary: DayRec.DayModel.Summary, day: DateDay? = nil) -> ShareScene.Words {
        let head = MomentText.render(MomentText.head(theme: story.theme, descents: summary.descents, dropM: summary.dropM, distM: summary.distM),
                                     seed: DayRec.seed("story.head", summary.start)).title
        var cal = Calendar(identifier: .gregorian); cal.timeZone = tbilisi
        let d = Date(timeIntervalSince1970: Double(summary.start) / 1000)
        let date = day.map { DateWords.long($0.date) } ?? "\(cal.component(.day, from: d)).\(cal.component(.month, from: d)).\(cal.component(.year, from: d))"
        var nums: [(value: String, label: String)] = [
            (String(summary.descents), S.appDaySumDescentsN(count: summary.descents)),
            (DayRec.LiveNumbers.metres(summary.dropM), S.appRecMDown),
            (String(format: "%.1f", summary.distM / 1000), S.appRunKm),
        ]
        if let k = summary.maxKmh { nums.append((DayRec.LiveNumbers.maxKmh(k), S.appRecKmhMax)) }
        return ShareScene.Words(title: head, numbers: nums, site: "Gudi", place: S.commonSiteName + " \u{B7} " + date)
    }

    /// The stretches that are never drawn: the off-piste part (its moment's time and `t1`).
    static func hidden(_ story: DayRec.Moments) -> [(Int64, Int64)] {
        story.items.filter { $0.key == "offpiste" }.compactMap { m in
            if case .num(let t1)? = m.p["t1"] { return (m.t, Int64(t1)) }
            return nil
        }
    }

    /// The kind of the first card the picture may show, for the measurement (`docs/GROWTH.md`).
    static func topKind(_ story: DayRec.Moments) -> String {
        let k = story.story.compactMap { story.items.indices.contains($0) ? story.items[$0].key : nil }.first { !StoryImageView.kept.contains($0) }
        return MomentText.kind(k ?? "other")
    }
}

/// What leaves the phone goes through the system: Photos add-only, and the share sheet. Built nonisolated, because the
/// system calls them from its own queues (`app/ios/qa/system-boundaries.md`).
enum SharePhotos {
    nonisolated static func saveImage(_ image: UIImage) async -> Bool {
        guard await allowed() else { return false }
        return await withCheckedContinuation { (cont: CheckedContinuation<Bool, Never>) in
            PHPhotoLibrary.shared().performChanges({ _ = PHAssetChangeRequest.creationRequestForAsset(from: image) },
                                                   completionHandler: { ok, _ in cont.resume(returning: ok) })
        }
    }
    nonisolated static func saveVideo(_ url: URL) async -> Bool {
        guard await allowed() else { return false }
        return await withCheckedContinuation { (cont: CheckedContinuation<Bool, Never>) in
            PHPhotoLibrary.shared().performChanges({ _ = PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: url) },
                                                   completionHandler: { ok, _ in cont.resume(returning: ok) })
        }
    }
    /// Add-only: the app can put a picture in, never read the library.
    nonisolated private static func allowed() async -> Bool {
        let s = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        if s == .authorized || s == .limited { return true }
        if s != .notDetermined { return false }
        let n = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        return n == .authorized || n == .limited
    }
    /// The completion of the system's share sheet, which it calls from its own queue.
    nonisolated static func handler(_ done: @escaping @Sendable (Bool) -> Void) -> UIActivityViewController.CompletionWithItemsHandler {
        { _, completed, _, _ in done(completed) }
    }
}

struct ShareActivity: UIViewControllerRepresentable {
    let items: [Any]
    let done: @Sendable (Bool) -> Void
    func makeUIViewController(context: Context) -> UIActivityViewController {
        let v = UIActivityViewController(activityItems: items, applicationActivities: nil)
        v.completionWithItemsHandler = SharePhotos.handler(done)
        return v
    }
    func updateUIViewController(_ c: UIActivityViewController, context: Context) {}
}

/// Round 4, board L11: what leaves the phone, and only when chosen. Two tiles (the picture, the one-minute video), the card
/// as it will leave, "share" through the system's sheet and "save" to Photos. The pressed button shows the progress inside
/// itself, then a green check or a failed outline with "again"; the other button stays enabled and queues. No dialog.
struct ShareSheet: View {
    let story: DayRec.Moments
    let summary: DayRec.DayModel.Summary
    let paint: DayPaint.Day
    let night: Bool
    let mountain: PaintedMountain?
    /// By date: the day of several recordings. Its film (`dayFilm`) is its own; nil: one recording.
    var day: DateDay?
    var dayFilm: DateMedia.Film?
    var sample = false
    var startVideo = false
    var onSeeMountain: (() -> Void)?
    var onBack: () -> Void

    @Environment(\.ski) private var ski
    @Environment(\.layoutDirection) private var dir
    @State private var video = false
    @State private var pic: UIImage?
    @State private var videoScene: ShareScene?
    @State private var started = false
    @State private var film: StoryRules.Film = .playing
    @State private var posMs: Int64 = 0
    @State private var making: Float?
    @State private var made: URL?
    @State private var pressed: String?
    @State private var queued: String?
    @State private var saved = false
    @State private var failKind: String?
    @State private var sharing: [Any]?
    @State private var shareDone: (@Sendable (Bool) -> Void)?
    @State private var waiters: [(URL?) -> Void] = []
    private let durMs = Int64(ShareVideo.seconds * 1000)
    private let accent = Color(rgb: 0x7C4FE0)

    var body: some View {
        let c = ski.colors
        ZStack {
            Color(rgb: 0x0B1220).ignoresSafeArea()
            VStack(spacing: 0) {
                topPill
                GeometryReader { geo in
                    let link: CGFloat = video && onSeeMountain != nil ? 58 : 0
                    let sz = StoryRules.cardSize(maxW: Float(geo.size.width - 72), maxH: Float(geo.size.height - link - 30), video: video)
                    VStack(spacing: 0) {
                        card.frame(width: CGFloat(sz.w), height: CGFloat(sz.h))
                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .shadow(color: .black.opacity(0.4), radius: 18)
                        if video, let see = onSeeMountain {
                            Button { Fx.shared.tick(0.3); see() } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "mountain.2.fill").foregroundStyle(accent)
                                    GudiText(S.appDsSeeMtn, 15, 700).foregroundStyle(.white)
                                }.frame(minHeight: 44).padding(.horizontal, 12)
                            }.buttonStyle(.plain).padding(.top, 12)
                        }
                    }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).padding(.top, 16)
                }
                panel(c)
            }
        }
        .sheet(isPresented: Binding(get: { sharing != nil }, set: { if !$0 { sharing = nil } })) {
            ShareActivity(items: sharing ?? [], done: { ok in Task { @MainActor in shareDone?(ok); shareDone = nil } })
                .presentationDetents([.medium, .large]).ignoresSafeArea()
        }
        .task {
            video = startVideo
            let words = ShareWords.make(story: story, summary: summary, day: day)
            let hide = ShareWords.hidden(story)
            let pin = summary.maxAt.flatMap { paint.track.at($0) }
            let scene = ShareScene(paint: paint, hide: hide, night: night, words: words, rtl: ski.type.lang.rtl, w: 1080, h: 1350, pin: pin, mountain: mountain)
            pic = scene.still()
            if video { buildScene() }
        }
        .task(id: "\(started)-\(film)") { await tickFilm() }
        .environment(\.layoutDirection, dir)
    }

    private var topPill: some View {
        HStack(spacing: 0) {
            Button { Fx.shared.tick(0.2); onBack() } label: {
                Image(systemName: "chevron.backward").font(.system(size: 17, weight: .semibold)).foregroundStyle(Color(rgb: 0x0E2233)).frame(width: 48, height: 48)
            }.accessibilityLabel(S.appGBack)
            GudiText(S.appMeetShareTitle, 14, 500).foregroundStyle(Color(rgb: 0x0E2233)).lineLimit(2)
            Spacer(minLength: 8)
            if sample {
                GudiText(S.appDaySample, 12).foregroundStyle(Color(rgb: 0x0E2233)).padding(.horizontal, 8).padding(.vertical, 2)
                    .background(Color(rgb: 0xA98BEE, opacity: 0.2), in: RoundedRectangle(cornerRadius: 10)).padding(.trailing, 14)
            }
        }
        .frame(minHeight: 48).background(Color.white, in: Capsule()).padding(8)
    }

    // MARK: the card

    @ViewBuilder private var card: some View {
        if video {
            ZStack {
                Color(rgb: 0x0B1220)
                if let s = videoScene { ShareSceneView(scene: s, now: film0(s)) }
                else if let pic { Image(uiImage: pic).resizable().scaledToFill() }
                if started, videoScene != nil { controls }
                else if !started { playSign }
            }
            .contentShape(Rectangle())
            .onTapGesture { if !started { startFilm() } else { toggleFilm() } }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel(S.appShareVideo)
        } else if let pic {
            Image(uiImage: pic).resizable().scaledToFit().accessibilityHidden(true)
        } else { Color(rgb: 0x1B3050) }
    }

    /// The day's time at the card's clock; before the tap the settled frame (the whole day drawn).
    private func film0(_ s: ShareScene) -> Int64 {
        guard started else { return .max }
        return clock.at(Float(posMs), of: Float(durMs))
    }

    /// The film of what is shared.
    private var clock: any DayClock {
        if let dayFilm { return dayFilm }
        return DayPaint.film(paint, maxAt: summary.maxAt)
    }

    private var playSign: some View {
        Circle().fill(Color(rgb: 0x080E1C, opacity: 0.6)).frame(width: 64, height: 64)
            .overlay(Image(systemName: "play.fill").foregroundStyle(.white))
    }

    private var controls: some View {
        let glass = Color(rgb: 0x080E1C, opacity: 0.6)
        return ZStack {
            VStack {
                HStack {
                    if film != .ended {
                        Button { Fx.shared.tick(0.2); toggleFilm() } label: {
                            Image(systemName: film == .playing ? "pause.fill" : "play.fill").foregroundStyle(.white).frame(width: 44, height: 44).background(glass, in: Circle())
                        }.accessibilityLabel(film == .playing ? S.appDsPause : S.appDsPlay)
                    }
                    Spacer()
                    // "0:25 / 1:00", always left to right
                    Text("\u{2066}" + StoryRules.clockPair(posMs: posMs, totalMs: durMs) + "\u{2069}").font(ski.type.text(12, .medium)).monospacedDigit().foregroundStyle(.white)
                        .padding(.horizontal, 10).padding(.vertical, 6).background(glass, in: Capsule())
                }.padding(10)
                Spacer()
                // the progress line along the bottom edge, filling in the reading direction
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Rectangle().fill(.white.opacity(0.28))
                        Rectangle().fill(.white).frame(width: g.size.width * CGFloat(StoryRules.videoFrac(posMs: posMs, totalMs: durMs)))
                    }
                }.frame(height: 4)
            }
            if film == .ended {
                Button { Fx.shared.tick(0.3); toggleFilm() } label: {
                    Image(systemName: "arrow.counterclockwise").font(.system(size: 28)).foregroundStyle(.white).frame(width: 72, height: 72).background(glass, in: Circle())
                }.accessibilityLabel(S.appDsAgain)
            }
        }
    }

    // MARK: the film

    private func buildScene() {
        let words = ShareWords.make(story: story, summary: summary, day: day), hide = ShareWords.hidden(story)
        let rtl = ski.type.lang.rtl, night = night, paint = paint, mountain = mountain
        Task.detached(priority: .userInitiated) {
            let s = ShareScene(paint: paint, hide: hide, night: night, words: words, rtl: rtl, w: CGFloat(ShareVideo.W), h: CGFloat(ShareVideo.H), mountain: mountain)
            await MainActor.run { videoScene = s }
        }
    }

    private func startFilm() {
        guard !started else { return }
        started = true; film = .playing; posMs = 0
        if videoScene == nil { buildScene() }
        withVideo { _ in }
    }

    private func toggleFilm() {
        guard videoScene != nil else { return }
        if film == .ended { posMs = 0 }
        film = StoryRules.toggle(film)
    }

    private func tickFilm() async {
        guard started, film == .playing, videoScene != nil else { return }
        var last = Date()
        while !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(33))
            let now = Date()
            posMs = min(posMs + Int64(now.timeIntervalSince(last) * 1000), durMs); last = now
            if posMs >= durMs { film = .ended; return }
        }
    }

    /// The video, made once off the main thread, then kept for share and save; a second asker waits for the same encode.
    private func withVideo(_ then: @escaping (URL?) -> Void) {
        if let m = made, FileManager.default.fileExists(atPath: m.path) { then(m); return }
        waiters.append(then)
        if making != nil { return }
        making = 0
        let words = ShareWords.make(story: story, summary: summary, day: day), hide = ShareWords.hidden(story)
        let rtl = ski.type.lang.rtl, night = night, paint = paint, mountain = mountain, film = clock
        Task {
            let scene = ShareScene(paint: paint, hide: hide, night: night, words: words, rtl: rtl, w: CGFloat(ShareVideo.W), h: CGFloat(ShareVideo.H), mountain: mountain)
            let out = ShareVideo.file
            let ok = await ShareVideo.make(out: out, scene: scene, film: film) { p in Task { @MainActor in making = p } }
            making = nil
            let ws = waiters; waiters = []
            if ok { made = out }
            ws.forEach { $0(ok ? out : nil) }
        }
    }

    // MARK: the buttons

    private func panel(_ c: SkiColors) -> some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                ForEach([(false, S.appSharePhoto), (true, S.appShareVideo)], id: \.0) { on, label in
                    let sel = video == on
                    Button {
                        Fx.shared.tick(0.2)
                        video = on
                        if !on { started = false; videoScene = nil; posMs = 0 } else { buildScene() }
                    } label: {
                        GudiText(label, 15, 700).foregroundStyle(sel ? accent : c.ink).multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .background(sel ? accent.opacity(0.1) : .clear, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(sel ? accent : c.rule, lineWidth: 1.5))
                    }.buttonStyle(.plain)
                }
            }
            HStack(spacing: 8) { ForEach(["share", "save"], id: \.self) { button($0, c) } }
        }
        .padding(.horizontal, 18).padding(.vertical, 16)
        .background(c.paper.opacity(0.97), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .padding(10)
    }

    private func button(_ kind: String, _ c: SkiColors) -> some View {
        let st = StoryRules.button(kind: kind, pressed: pressed, saved: saved, failKind: failKind)
        let primary = kind == "share"
        let good = Color(rgb: 0x198549), warn = Color(rgb: 0xB8741A)
        let edge: Color = switch st {
        case .saved: good
        case .failed: warn
        default: queued == kind ? accent : (primary ? .clear : c.rule)
        }
        let label: String = switch st {
        case .busy: (kind == "share" ? S.appDsPreparing : S.appDsSaving) + (video ? " \u{B7} \(Int(StoryRules.fill(video: true, progress: making) * 100))%" : "")
        case .saved: "\u{2713} " + S.appDsSaved
        case .failed: "\u{21BB} " + (kind == "share" ? S.appDsShareFail : S.appDsSaveFail)
        case .idle: kind == "share" ? S.appDayShare : S.appShareSave
        }
        let fg: Color = st == .saved ? good : st == .failed ? warn : (primary && st == .idle ? .white : c.ink)
        return Button {
            Fx.shared.tick(primary ? 0.4 : 0.3)
            if st == .saved { if let u = URL(string: "photos-redirect://") { UIApplication.shared.open(u) } } else { press(kind) }
        } label: {
            GudiText(label, 15, 700).foregroundStyle(fg).multilineTextAlignment(.center).padding(.horizontal, 8).padding(.vertical, 8)
                .frame(maxWidth: .infinity, minHeight: 56)
                // the progress fill is a background of the label, so it can never size the button (I-21)
                .background(alignment: .leading) {
                    if st == .busy {
                        GeometryReader { g in
                            Rectangle().fill(primary ? accent.opacity(0.55) : accent.opacity(0.16))
                                .frame(width: g.size.width * CGFloat(StoryRules.fill(video: video, progress: making)))
                        }
                    }
                }
            .background(primary && st == .idle ? accent : .clear)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(edge, lineWidth: 1.5))
        }.buttonStyle(.plain)
    }

    private func finish(_ kind: String, ok: Bool) {
        pressed = nil
        if !ok { failKind = kind }
        else if kind == "save" {
            saved = true; Fx.shared.success()
            Task { try? await Task.sleep(for: .seconds(4)); saved = false }
        }
        if let q = queued { queued = nil; press(q) }
    }

    private func measure(_ method: String) {
        guard !sample else { return }
        Telemetry.shared.event("story_share", ["method": method, "top": ShareWords.topKind(story)])
    }

    private func press(_ kind: String) {
        switch StoryRules.press(kind: kind, pressed: pressed, queued: queued) {
        case .ignore: return
        case .queue: queued = kind; return
        case .run: break
        }
        failKind = nil; pressed = kind
        if !video {
            guard let img = pic else { pressed = nil; queued = nil; return }
            if kind == "share" {
                shareDone = { ok in finish(kind, ok: true); if ok { measure("native") } }
                sharing = [img, S.commonSiteName]
            } else {
                Task { let ok = await SharePhotos.saveImage(img); if ok { measure("save") }; finish(kind, ok: ok) }
            }
        } else {
            withVideo { url in
                guard let url else { finish(kind, ok: false); return }
                if kind == "share" {
                    shareDone = { ok in finish(kind, ok: true); if ok { measure("video") } }
                    sharing = [url]
                } else {
                    Task { let ok = await SharePhotos.saveVideo(url); if ok { measure("save") }; finish(kind, ok: ok) }
                }
            }
        }
    }
}
