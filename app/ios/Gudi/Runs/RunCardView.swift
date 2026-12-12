import SwiftUI
import GudiData
import GudiDomain

/// The floating run card (design/handoff/2026-11-27-redesign-run-card): the head with sharing, the profile, the three numbers,
/// the ride button and, low, the foot row (videos and a chevron); full, the videos list. Android's `LiveRunFull.kt`.
/// Gestures: ONE axis per gesture (`CardNav.axis`), decided once: a sideways swipe moves the card with its neighbours and
/// settles the next or previous run (towards the start side: the next, so it mirrors with the layout direction); a vertical
/// pull opens or lowers the card. A sideways swipe never moves the card vertically, and the other way round.
/// Entry view for the shell owner: `RunCardView` (named in the I4 report). The stage only raises the card; the moment is I2a-2's.
struct RunCardView: View {
    let data: RunsData
    let key: String
    let order: [String]
    let videos: [Video]
    @Binding var full: Bool
    var topTemp: Int? = nil
    /// The forecast and the time, for "conditions on the run" in the open card (I5's `WeatherNow`); nil shows the block with no data.
    var weather: WeatherNow? = nil
    var onPick: (String) -> Void = { _ in }
    var onClose: () -> Void = {}
    var onRide: (() -> Void)? = nil
    /// The film's line (`RunsData.filmLine`); nil reads it from `data` when the card shows a run. With none, there is no ride button
    /// (unless the shell still passes `onRide`, then the button calls it as before).
    var film: FilmLine? = nil
    /// The stage's calls for the flight (the camera is the stage owner's): the strip started on this line, the dot moved to `d`
    /// metres along it (from a clock step or a scrub), the strip ended (`true` when the dot reached the bottom).
    var onRideStart: (FilmLine) -> Void = { _ in }
    var onRideMove: (Float) -> Void = { _ in }
    var onRideEnd: (Bool) -> Void = { _ in }
    /// The shell's film (I3f): a finger on the mountain scrubs the dot (`scrub`) or stops the clock (`stops` counts up).
    var remote: ShellFilm? = nil
    /// QA only: opens riding, standing at this fraction of the line (the shell's film shots), so the strip is what the shot shows.
    var qaRideAt: Float? = nil

    @Environment(\.gudi) private var g
    @Environment(\.layoutDirection) private var dir
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var dragX: CGFloat = 0
    @State private var dragY: CGFloat = 0
    @State private var axis = CardNav.Axis.none
    @State private var width: CGFloat = 1
    @State private var ownFilm: FilmLine?
    @State private var riding = false
    @State private var playing = false
    @State private var rideD: Float = 0
    @State private var band = 0
    @State private var lastTick = Date.distantPast
    @State private var rideStart: Date?
    @State private var scrubbed = false
    private var activeFilm: FilmLine? { film ?? ownFilm }

    private let gap: CGFloat = 8
    private let limit: CGFloat = 60
    private let slop: Double = 8

    private var next: String? { CardNav.neighbour(order, key: key, step: 1) }
    private var prev: String? { CardNav.neighbour(order, key: key, step: -1) }
    /// The next run's card sits at the end side (left in Hebrew, right in English), the way the dots run; the previous one at the start side.
    /// Moving the stack toward the start side (finger toward `-nextSign`) brings the next card in.
    private var nextSign: CGFloat { dir == .rightToLeft ? -1 : 1 }
    private var runVideos: [Video] { Video.of(videos, key: key) }
    /// The temperature at the run's top: given by the shell, or read from the forecast at the run's top height.
    private var topNow: Int? {
        if let topTemp { return topTemp }
        guard let w = weather, let f = w.usable, let top = data.facts(key)?.top else { return nil }
        return f.at(alt: Double(top), at: w.local)?.temp
    }

    var body: some View {
        Group {
            if riding, let f = activeFilm {
                RunRideStrip(title: data.byKey[key]?.title ?? key, ref: data.piste(key)?.refs.first, color: data.byKey[key]?.color ?? "blue",
                             line: f, d: rideD, onScrub: scrub, onStop: { endRide(completed: false) })
                    .padding(.bottom, 28)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else {
                cardStack
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.3), value: riding)
        .task(id: key) {
            ownFilm = film == nil ? data.filmLine(key) : nil; if riding { endRide(completed: false) }
            if let q = qaRideAt, let f = activeFilm { startRide(); rideD = f.length * q; onRideMove(rideD) }
        }
        .task(id: riding) { await autoPlay() }
        .task(id: playing) { await clock() }
        .onChange(of: remote?.scrub) { _, v in if riding, let v { scrub(v) } }
        .onChange(of: remote?.stops) { _, _ in if riding { playing = false } }
    }

    // MARK: the flight strip

    private func startRide() {
        guard let f = activeFilm else { onRide?(); return }
        Fx.shared.tick(0.3)
        rideD = 0; band = 0; scrubbed = false; rideStart = nil
        riding = true
        onRideStart(f)
    }

    /// Opens standing and starts by itself after 600 ms, not with reduced motion and not with a screen reader.
    private func autoPlay() async {
        guard riding, qaRideAt == nil else { return }
        if reduceMotion || UIAccessibility.isVoiceOverRunning { return }
        try? await Task.sleep(for: .milliseconds(FilmClock.startDelayMs))
        if riding && !Task.isCancelled { play() }
    }

    private func play() {
        guard let f = activeFilm else { return }
        if FilmClock.atEnd(d: rideD, length: f.length) { rideD = 0; band = 0 }
        if rideStart == nil { rideStart = Date(); Telemetry.shared.event("run_fly_start", ["run": key]) }
        playing = true
    }

    /// 10 m a second times the speed; the bottom stops it, and the card comes back a moment later.
    private func clock() async {
        guard playing, let f = activeFilm else { return }
        var last = Date()
        while playing && !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(16))
            let now = Date()
            let r = FilmClock.advance(d: rideD, length: f.length, speed: FilmClock.speed, dt: Float(now.timeIntervalSince(last)))
            last = now
            move(to: r.d)
            if r.ended {
                playing = false
                try? await Task.sleep(for: .milliseconds(FilmClock.closeDelayMs))
                if riding && !Task.isCancelled { endRide(completed: true) }
                return
            }
        }
    }

    /// The dot goes to `to` metres; a tick for each 100 m of height lost, a firmer one on a steep stretch.
    private func move(to: Float) {
        guard let f = activeFilm else { return }
        rideD = min(max(to, 0), f.length)
        let since = Int64(Date().timeIntervalSince(lastTick) * 1000)
        let t = FilmRules.tick(line: f, d: rideD, lastBand: band, sinceMs: since, speed: FilmClock.speed)
        band = t.band
        if t.tick { lastTick = Date(); if FilmRules.strong(line: f, d: rideD) { Fx.shared.click(0.6) } else { Fx.shared.tick(0.4) } }
        onRideMove(rideD)
    }

    private func scrub(_ to: Float) {
        playing = false
        if !scrubbed { scrubbed = true; Telemetry.shared.event("run_profile_scrub", ["run": key]) }
        move(to: to)
    }

    private func endRide(completed: Bool) {
        guard riding else { return }
        playing = false; riding = false
        if let s = rideStart {
            Telemetry.shared.event("run_fly_end", ["run": key, "completed": completed, "seconds": Int(Date().timeIntervalSince(s).rounded())])
            rideStart = nil
        }
        onRideEnd(completed)
    }

    private var cardStack: some View {
        let shape = RoundedRectangle(cornerRadius: 28, style: .continuous)
        return VStack(spacing: 0) {
            ZStack {
                if next != nil { neighbour(shape).offset(x: nextSign * (width + gap)) }
                if prev != nil { neighbour(shape).offset(x: -nextSign * (width + gap)) }
                card(shape)
                    .background(GeometryReader { p in Color.clear.onAppear { width = p.size.width }.onChange(of: p.size.width) { _, w in width = w } })
            }
            .offset(x: dragX, y: dragY)
            .padding(.horizontal, 18)
            .simultaneousGesture(pull)
            .onChange(of: key) { _, _ in dragX = 0 }
            dots
        }
        .accessibilityElement(children: .contain)
        .accessibilityAction(named: next.map { S.runNavNextAria(run: data.byKey[$0]?.title ?? $0) } ?? "") { if let n = next { onPick(n) } }
        .accessibilityAction(named: prev.map { S.runNavPrevAria(run: data.byKey[$0]?.title ?? $0) } ?? "") { if let p = prev { onPick(p) } }
    }

    private func neighbour(_ shape: RoundedRectangle) -> some View {
        shape.fill(g.paper).overlay(shape.stroke(g.line, lineWidth: 1)).opacity(0.72).frame(height: 120).allowsHitTesting(false)
    }

    // MARK: gesture

    private var pull: some Gesture {
        DragGesture(minimumDistance: 4)
            .onChanged { v in
                if axis == .none { axis = CardNav.axis(dx: v.translation.width, dy: v.translation.height, slop: slop) }
                switch axis {
                case .horizontal:
                    // the card follows along x only; y stays where it was
                    var nv = v.translation.width - (v.translation.width > 0 ? slop : -slop)
                    if nv * nextSign < 0 && next == nil { nv = 0 }
                    if nv * nextSign > 0 && prev == nil { nv = 0 }
                    dragX = nv
                case .vertical:
                    // up has no room to go when full: it gives a little and stops
                    let y = v.translation.height
                    dragY = y >= 0 ? y : (full ? max(y / 6, -16) : max(y / 3, -48))
                case .none: break
                }
            }
            .onEnded { v in
                defer { axis = .none }
                switch axis {
                case .horizontal:
                    let nv = dragX
                    if nv * nextSign < -limit, let n = next { settle(to: n, sign: -nextSign) }
                    else if nv * nextSign > limit, let p = prev { settle(to: p, sign: nextSign) }
                    else { withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { dragX = 0 } }
                case .vertical:
                    let y = v.translation.height, vel = v.predictedEndTranslation.height - y
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { dragY = 0 }
                    if y > 60 || vel > 300 { if full { full = false } else { onClose() } }
                    else if y < -40 || vel < -300 { if !full { full = true } }
                case .none:
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { dragX = 0; dragY = 0 }
                }
            }
    }

    private func settle(to run: String, sign: CGFloat) {
        Fx.shared.tick(0.3)
        withAnimation(.easeOut(duration: reduceMotion ? 0.01 : 0.3)) { dragX = sign * (width + gap) }
        Task {
            try? await Task.sleep(for: .milliseconds(300))
            onPick(run)
            try? await Task.sleep(for: .milliseconds(100))
            dragX = 0
        }
    }

    private var dots: some View {
        let at = order.firstIndex(of: key) ?? -1
        return HStack(spacing: 6) {
            if at >= 0 {
                ForEach(Array(CardNav.window(count: order.count, at: at)), id: \.self) { i in
                    Capsule().fill(i == at ? g.ink : g.ink.opacity(0.32)).frame(width: i == at ? 18 : 6, height: 6)
                }
            }
        }
        .frame(height: 6).padding(.top, 14).padding(.bottom, 18)
        .accessibilityHidden(true)
    }

    // MARK: the card

    private func card(_ shape: RoundedRectangle) -> some View {
        let piste = data.piste(key)
        let r = data.byKey[key]
        let facts = data.facts(key)
        return ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 12) {
                if let piste, let r { head(piste, r) }
                if let facts, facts.points.count > 1 { RunProfileView(facts: facts) }
                if let r { numbers(r) }
                if activeFilm != nil || onRide != nil { rideButton(startRide) }
                if !full {
                    if RunCardRules.footRow(videos: runVideos.count, hasForecast: topNow != nil) { footRow }
                } else {
                    if let facts { conditions(facts) }
                    videosList(r?.title ?? "")
                }
            }
            .padding(.init(top: 8, leading: 16, bottom: 14, trailing: 16))
        }
        .scrollDisabled(!full)
        // open: 112 from the top (+44 from the bottom, +38 for the dots), grown in 300 ms; low: the card's own height
        .frame(maxHeight: full ? CGFloat(RunCardRules.openMaxHeight(screen: Double(UIScreen.main.bounds.height))) : nil)
        .fixedSize(horizontal: false, vertical: !full)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.3), value: full)
        .background(shape.fill(g.paper))
        .overlay(shape.stroke(g.line, lineWidth: 1))
        .clipShape(shape)
        .shadow(color: .black.opacity(0.16), radius: 8, y: 2)
    }

    private func head(_ p: Piste, _ r: ShelfRun) -> some View {
        let from = p.fromLifts.first, to = p.toLifts.first
        return HStack(alignment: .center, spacing: 12) {
            // a run with no number: a small square of its colour, not an empty plate
            if let ref = p.refs.first, !ref.isEmpty {
                GudiText(ref, 17, 700).foregroundStyle(.white).lineLimit(1).padding(.horizontal, 7).frame(minWidth: 40, minHeight: 30)
                    .background(RoundedRectangle(cornerRadius: 7).fill(runPlate(r.color)))
            } else {
                RoundedRectangle(cornerRadius: 3).fill(runPlate(r.color)).frame(width: 14, height: 14)
            }
            VStack(alignment: .leading, spacing: 3) {
                GudiText(r.title, 23, 700).foregroundStyle(g.ink).lineLimit(1).environment(\.layoutDirection, .leftToRight)
                HStack(spacing: 6) {
                    Circle().fill(runPlate(r.color)).frame(width: 9, height: 9)
                    GudiText(RunWords.colour(r.color) + " · " + RunWords.cardLevel(r.color), 12.5, 700).foregroundStyle(g.ink).lineLimit(1)
                }
                .padding(.horizontal, 9).frame(height: 22).background(Capsule().fill(g.line))
                if let from, let to {
                    GudiText("\(from) \u{2193} \(to)", 13, 400).foregroundStyle(g.ink2).lineLimit(1).environment(\.layoutDirection, .leftToRight)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            ShareLink(item: runLink(key), subject: Text(S.runShareTitle(run: r.title)), message: Text(S.runShareTitle(run: r.title))) {
                Image(systemName: "square.and.arrow.up").font(.system(size: 18)).foregroundStyle(g.ink)
                    .frame(width: 44, height: 44).overlay(Circle().stroke(g.line, lineWidth: 1))
            }
            .accessibilityLabel(S.runShareButton)
        }
    }

    private func numbers(_ r: ShelfRun) -> some View {
        let km = String(format: "%.1f", Double(r.len) / 1000)
        let items: [(String, String)] = [
            (km, S.appShelfKmCap + " " + S.commonLengthLabel),
            (String(r.drop), S.appShelfDropCap),
            ("\(r.steep)°", S.runStatSteepLabel)]
        return HStack(alignment: .top, spacing: 16) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, it in
                VStack(alignment: .leading, spacing: 0) {
                    GudiNumber(it.0, 26, weight: 300).foregroundStyle(g.ink)
                    GudiText(it.1, 12, 400).foregroundStyle(g.ink2).lineLimit(2).fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Spacer(minLength: 0)
        }
    }

    private func rideButton(_ go: @escaping () -> Void) -> some View {
        Button { Fx.shared.tick(0.3); go() } label: {
            HStack(spacing: 8) {
                Image(systemName: "play.fill").font(.system(size: 13, weight: .bold))
                GudiText(S.appRunRide, 16, 700)
            }
            .foregroundStyle(g.onAcc).frame(maxWidth: .infinity).frame(height: 50)
            .background(Capsule().fill(g.acc))
        }
        .buttonStyle(.plain)
    }

    /// The foot row of the low card: up to three video frames overlapping, the count, the temperature now, and a chevron.
    private var footRow: some View {
        let n = runVideos.count
        let frames = RunCardRules.frames(videos: n)
        return Button { Fx.shared.tick(0.3); withAnimation(.easeOut(duration: 0.25)) { full = true } } label: {
            HStack(spacing: 10) {
                if frames > 0 {
                    ZStack(alignment: .leading) {
                        ForEach(0..<frames, id: \.self) { i in
                            VideoThumb(video: runVideos[i]).frame(width: 52, height: 34)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(g.paper, lineWidth: 1.5))
                                .offset(x: CGFloat(i) * 30)
                        }
                    }
                    .frame(width: CGFloat(52 + (frames - 1) * 30), height: 34, alignment: .leading)
                }
                VStack(alignment: .leading, spacing: 0) {
                    if n > 0 { GudiText(S.appRunVidsN(count: n), 14, 700).foregroundStyle(g.ink) }
                    if let t = topNow { GudiText(deg(t) + " · " + S.appRunCondNow, 12.5, 400).foregroundStyle(g.ink2) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.up").font(.system(size: 13, weight: .bold)).foregroundStyle(g.ink)
                    .frame(width: 32, height: 32).background(Circle().fill(g.paper))
            }
            .padding(.horizontal, 10).padding(.vertical, 8).frame(minHeight: 48)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(g.line))
        }
        .buttonStyle(.plain)
    }

    @Environment(\.openURL) private var openURL
    @State private var showAll = false
    @State private var condNote = false

    /// "Conditions on the run" (RK2): the forecast at the run's top and bottom, two cards side by side; a dash where the answer has none.
    private func conditions(_ facts: RunFacts) -> some View {
        let w = weather
        let f = w?.usable
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                GudiText(S.runCondTitle, 16, 700).foregroundStyle(g.ink)
                Button { condNote.toggle() } label: {
                    ZStack {
                        Circle().stroke(g.ink2, lineWidth: 1.5).frame(width: 20, height: 20)
                        GudiText("i", 12, 700).foregroundStyle(g.ink2)
                    }
                    .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(S.runCondTitle)
            }
            if condNote, let f, let w { GudiText(S.runCondNote(ago: ago(f.updated, w.now)), 12.5, 400).foregroundStyle(g.ink2) }
            HStack(alignment: .top, spacing: 8) {
                ForEach([(S.runCondTop, facts.top), (S.runCondBottom, facts.bot)], id: \.0) { title, alt in
                    let v = f?.at(alt: Double(alt), at: w?.local ?? "")
                    let card = RunCardRules.conditionLines(temp: v?.temp, wind: v?.wind)
                    VStack(alignment: .leading, spacing: 0) {
                        GudiNumber(deg(card.temp), 23, weight: 300).foregroundStyle(card.temp == nil ? g.ink2 : g.ink)
                        GudiText(title, 13, 700).foregroundStyle(g.ink).fixedSize(horizontal: false, vertical: true)
                        GudiText(card.wind.map { S.appRunCondWind(wind: Fmt.n($0)) } ?? S.weatherNone, 12.5, 400).foregroundStyle(g.ink2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(g.line, lineWidth: 1))
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    private func videosList(_ title: String) -> some View {
        let vids = runVideos
        return VStack(alignment: .leading, spacing: 8) {
            GudiText(S.appRunVidsFrom, 16, 700).foregroundStyle(g.ink)
            if vids.isEmpty {
                GudiText(S.runVideosEmpty, 13.5, 400).foregroundStyle(g.ink2)
                Button {
                    var c = URLComponents(string: "https://www.youtube.com/results")!
                    c.queryItems = [URLQueryItem(name: "search_query", value: "Gudauri \(title) ski")]
                    if let u = c.url { openURL(u) }
                } label: {
                    GudiText(S.runVideosSearchYoutube(resort: "Gudauri", name: title), 13.5, 400).foregroundStyle(g.acc).frame(minHeight: 44, alignment: .leading)
                }
            }
            ForEach(Array((showAll ? vids : Array(vids.prefix(3))).enumerated()), id: \.element.id) { i, v in
                if i > 0 { Rectangle().fill(g.line).frame(height: 1) }
                Button { Fx.shared.tick(0.25); if let u = URL(string: v.url) { openURL(u) } } label: { videoRow(v) }.buttonStyle(.plain)
            }
            if !showAll && vids.count > 3 {
                Button { showAll = true } label: {
                    GudiText(S.appRunVideosAll(count: vids.count), 14, 500).foregroundStyle(g.acc).frame(minHeight: 44, alignment: .leading)
                }
            }
        }
    }

    /// One video: the picture 96 by 54 with its length, the title in up to two lines, the channel.
    private func videoRow(_ v: Video) -> some View {
        HStack(spacing: 10) {
            ZStack(alignment: .bottomTrailing) {
                VideoThumb(video: v).frame(width: 96, height: 54).clipShape(RoundedRectangle(cornerRadius: 10))
                if !v.length.isEmpty {
                    GudiText(v.length, 10.5, 700).foregroundStyle(.white).padding(.horizontal, 4)
                        .background(RoundedRectangle(cornerRadius: 4).fill(Color.black.opacity(0.55))).padding(4)
                }
            }
            VStack(alignment: .leading, spacing: 0) {
                GudiText(v.title, 13.5, 500).foregroundStyle(g.ink).lineLimit(2)
                GudiText(v.channel, 12, 400).foregroundStyle(g.ink2).lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(minHeight: 64)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

extension RunWords {
    /// The card's level word: beginner, easy, intermediate, hard (the run card names green as beginner).
    static func cardLevel(_ c: String) -> String {
        switch c { case "green": return S.mapDifficultyBeginner; case "blue": return S.mapDifficultyEasy; case "red": return S.mapDifficultyIntermediate; default: return S.mapDifficultyHard }
    }
}

/// A video's frame: the YouTube picture when there is one, a dark gradient with a play mark under it.
struct VideoThumb: View {
    let video: Video
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.17, green: 0.2, blue: 0.25), Color(red: 0.33, green: 0.38, blue: 0.44)], startPoint: .topLeading, endPoint: .bottomTrailing)
            if let id = video.youtubeId, let u = URL(string: "https://i.ytimg.com/vi/\(id)/mqdefault.jpg") {
                AsyncImage(url: u) { img in img.resizable().scaledToFill() } placeholder: { EmptyView() }
            } else {
                Image(systemName: "play.fill").foregroundStyle(.white)
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }
}

/// The run's profile: its height along its length, the top at the start side (mirrors with the language), the line coloured
/// per stretch by the slope thresholds, a tick every 500 m, the heights at both ends and a pin with the degrees over the
/// steepest point. One item for the screen reader.
struct RunProfileView: View {
    let facts: RunFacts
    @Environment(\.gudi) private var g
    @Environment(\.layoutDirection) private var dir

    private static let slope: [Color] = SlopeColors.hex.map { h in
        let v = UInt32(h.dropFirst(), radix: 16) ?? 0
        return Color(red: Double((v >> 16) & 255) / 255, green: Double((v >> 8) & 255) / 255, blue: Double(v & 255) / 255)
    }

    var body: some View {
        let pts = facts.points
        let segs = RunCardRules.segments(pts)
        let pin = RunCardRules.steepestAt(pts)
        let ticks = RunCardRules.ticks(length: facts.length)
        let deg = pin >= 0 ? RunFacts.deg(tan(pts[pin].a * .pi / 180)) : 0
        let rtl = dir == .rightToLeft
        VStack(spacing: 0) {
            Canvas { ctx, size in
                guard pts.count >= 2 else { return }
                let hi = pts.map(\.h).max() ?? 0, lo = pts.map(\.h).min() ?? 0
                let span = max(hi - lo, 1), padT: CGFloat = 30, padB: CGFloat = 12
                let len = max(facts.length, 1)
                func x(_ d: Double) -> CGFloat { let f = d / len; return size.width * CGFloat(rtl ? 1 - f : f) }
                func y(_ h: Double) -> CGFloat { padT + (size.height - padT - padB) * CGFloat(1 - (h - lo) / span) }
                let base = size.height - padB
                for s in segs {
                    var a = Path(); a.move(to: CGPoint(x: x(pts[s.from].d), y: base))
                    for i in s.from...s.to { a.addLine(to: CGPoint(x: x(pts[i].d), y: y(pts[i].h))) }
                    a.addLine(to: CGPoint(x: x(pts[s.to].d), y: base)); a.closeSubpath()
                    ctx.fill(a, with: .color(Self.slope[s.cls].opacity(s.cls == 3 ? 0.30 : 0.20)))
                }
                var line = Path()
                for (i, p) in pts.enumerated() { let pt = CGPoint(x: x(p.d), y: y(p.h)); if i == 0 { line.move(to: pt) } else { line.addLine(to: pt) } }
                ctx.stroke(line, with: .color(g.paper), style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round))
                for s in segs {
                    var sp = Path()
                    for i in s.from...s.to { let pt = CGPoint(x: x(pts[i].d), y: y(pts[i].h)); if i == s.from { sp.move(to: pt) } else { sp.addLine(to: pt) } }
                    ctx.stroke(sp, with: .color(Self.slope[s.cls]), style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                }
                var b = Path(); b.move(to: CGPoint(x: 0, y: base)); b.addLine(to: CGPoint(x: size.width, y: base))
                ctx.stroke(b, with: .color(g.line), lineWidth: 1)
                for t in ticks {
                    var tk = Path(); tk.move(to: CGPoint(x: x(t), y: base)); tk.addLine(to: CGPoint(x: x(t), y: base + 5))
                    ctx.stroke(tk, with: .color(g.ink2.opacity(0.6)), lineWidth: 1)
                }
                if pin >= 0 {
                    let px = x(pts[pin].d), py = y(pts[pin].h)
                    let label = ctx.resolve(Text("\(deg)°").font(.system(size: 12, weight: .bold)).foregroundColor(g.onInk))
                    let ts = label.measure(in: CGSize(width: 200, height: 40))
                    let w = ts.width + 14, h: CGFloat = 22
                    let left = min(max(px - w / 2, 0), size.width - w), top = max(py - h - 8, 0)
                    ctx.fill(Path(roundedRect: CGRect(x: left, y: top, width: w, height: h), cornerRadius: 11), with: .color(g.ink))
                    ctx.draw(label, at: CGPoint(x: left + w / 2, y: top + h / 2), anchor: .center)
                }
            }
            .frame(height: 104)
            HStack {
                GudiText("\(facts.top)", 11.5, 700).foregroundStyle(g.ink2)
                Spacer()
                GudiText("\(facts.bot)", 11.5, 700).foregroundStyle(g.ink2)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(S.appRunProfileA11y(top: String(facts.top), bottom: String(facts.bot), deg: String(deg)))
    }
}
