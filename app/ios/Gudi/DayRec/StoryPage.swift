import SwiftUI
import GudiData
import GudiDomain

#if DAYREC
/// What a window onto the mountain needs, packed so the cards and the player share it (Android `MomentWindowPaint`).
struct MomentWindowPaint: @unchecked Sendable {
    var paint: DayPaint.Day
    var mountain: PaintedMountain?
    /// The day's lines projected onto the picture once (picture points), parallel to `paint.lines`.
    var projected: [[Float]]
    var night: Bool

    init(paint: DayPaint.Day, mountain: PaintedMountain?, night: Bool) {
        self.paint = paint; self.mountain = mountain; self.night = night
        projected = mountain.map { m in paint.lines.map { OnMountain.project(m.view, elev: m.elev, xy: $0.xy, up: 2) } } ?? []
    }
    var ramp: [UInt32] { night ? DayPaint.night : DayPaint.day }
}

/// The pin over a moment's place: the steepest pitch's degrees or the fastest's speed (`StoryRules.pin`).
func storyPin(_ m: DayRec.Moment) -> String? {
    func num(_ k: String) -> Int? { if case .num(let v)? = m.p[k] { return Int(v.rounded()) }; return nil }
    return StoryRules.pin(key: m.key, deg: num("deg"), kmh: num("kmh"))
}

/// A window onto the day's light at the moment's place: about `pts` points of the painted picture across. Nothing without a
/// time. `from` and `glide` (0 to 1, already eased) move the camera from the last moment's place to this one's.
struct MomentWindowView: View {
    let item: DayRec.Moment
    let w: MomentWindowPaint
    var pts: CGFloat = 46
    var radius: CGFloat = 14
    var from: DayRec.Moment?
    var glide: CGFloat = 1
    var pin: String?
    @Environment(\.ski) private var ski

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            ZStack(alignment: .topLeading) {
                Canvas { ctx, sz in draw(ctx, sz) }
                if let p = here(size) { pinView(p, size) }
            }
            .frame(width: size.width, height: size.height)
        }
        .background(w.night ? Color(rgb: 0x0E1A2C) : Color(rgb: 0xE9EEF4))
        .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }

    private func place(_ m: DayRec.Moment?) -> (x: Float, y: Float)? { m.flatMap { $0.t > 0 ? w.paint.track.at($0.t) : nil } }

    /// The picture point of a place, or nil when the picture does not reach it or there is no picture.
    private func onPicture(_ p: (x: Float, y: Float)?) -> (x: Float, y: Float)? {
        guard let p, let m = w.mountain else { return nil }
        let q = OnMountain.project(m.view, elev: m.elev, xy: [p.x, p.y], up: 2)
        return q[0].isNaN ? nil : (q[0], q[1])
    }

    private struct Cam { var k: CGFloat, ox: CGFloat, oy: CGFloat, cx: Float, cy: Float }

    private func cam(_ size: CGSize) -> Cam? {
        guard let at = onPicture(place(item)) else { return nil }
        let k = min(size.width, size.height) / pts
        var cx = at.x, cy = at.y
        if let f = onPicture(place(from)) { cx = StoryRules.lerp(f.x, at.x, Float(glide)); cy = StoryRules.lerp(f.y, at.y, Float(glide)) }
        return Cam(k: k, ox: size.width / 2 - CGFloat(cx) * k, oy: size.height / 2 - CGFloat(cy) * k, cx: cx, cy: cy)
    }

    /// The moment's place in window points.
    private func here(_ size: CGSize) -> CGPoint? {
        if let c = cam(size), let at = onPicture(place(item)) { return CGPoint(x: c.ox + CGFloat(at.x) * c.k, y: c.oy + CGFloat(at.y) * c.k) }
        guard let at = place(item) else { return nil }
        let (cx, cy) = flatCentre(at)
        let k = min(size.width, size.height) / 2 / 320
        return CGPoint(x: size.width / 2 + CGFloat(at.x - cx) * k, y: size.height / 2 - CGFloat(at.y - cy) * k)
    }

    private func flatCentre(_ at: (x: Float, y: Float)) -> (Float, Float) {
        guard let f = place(from) else { return at }
        return (StoryRules.lerp(f.x, at.x, Float(glide)), StoryRules.lerp(f.y, at.y, Float(glide)))
    }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize) {
        let caseC = Color(rgb: w.night ? DayPaint.caseNight : DayPaint.caseDay)
        guard place(item) != nil else { return }
        if let m = w.mountain, let c = cam(size) {
            ctx.draw(Image(decorative: m.image, scale: 1), in: CGRect(x: c.ox, y: c.oy, width: CGFloat(m.vw) * c.k, height: CGFloat(m.vh) * c.k))
            for pass in 0..<2 {
                for (li, l) in w.paint.lines.enumerated() where li < w.projected.count && l.band.count >= 2 {
                    let q = w.projected[li]
                    for i in 0..<(l.band.count - 1) {
                        if q[i * 2].isNaN || q[i * 2 + 2].isNaN { continue }
                        let a = CGPoint(x: c.ox + CGFloat(q[i * 2]) * c.k, y: c.oy + CGFloat(q[i * 2 + 1]) * c.k)
                        let b = CGPoint(x: c.ox + CGFloat(q[i * 2 + 2]) * c.k, y: c.oy + CGFloat(q[i * 2 + 3]) * c.k)
                        if abs(a.x - size.width / 2) > size.width || abs(a.y - size.height / 2) > size.height { continue }
                        var p = Path(); p.move(to: a); p.addLine(to: b)
                        if pass == 0 { ctx.stroke(p, with: .color(caseC), style: StrokeStyle(lineWidth: 4.4, lineCap: .round)) }
                        else { ctx.stroke(p, with: .color(Color(rgb: w.ramp[min(max(l.band[i], 0), 4)])), style: StrokeStyle(lineWidth: 2.6, lineCap: .round)) }
                    }
                }
            }
            if let h = here(size) { dot(ctx, h, Color(rgb: 0xE0246E)) }
            return
        }
        // from above: the day's lines around the place, when the picture is missing
        guard let at = place(item) else { return }
        let (cx, cy) = flatCentre(at)
        let half: Float = 320, k = CGFloat(min(size.width, size.height) / 2) / CGFloat(half)
        func pt(_ x: Float, _ y: Float) -> CGPoint { CGPoint(x: size.width / 2 + CGFloat(x - cx) * k, y: size.height / 2 - CGFloat(y - cy) * k) }
        for pass in 0..<2 {
            for l in w.paint.lines where l.band.count >= 2 {
                for i in 0..<(l.band.count - 1) {
                    let ax = l.xy[i * 2], ay = l.xy[i * 2 + 1]
                    if abs(ax - cx) > half * 1.5 || abs(ay - cy) > half * 1.5 { continue }
                    var p = Path(); p.move(to: pt(ax, ay)); p.addLine(to: pt(l.xy[i * 2 + 2], l.xy[i * 2 + 3]))
                    if pass == 0 { ctx.stroke(p, with: .color(caseC), style: StrokeStyle(lineWidth: 4.4, lineCap: .round)) }
                    else { ctx.stroke(p, with: .color(Color(rgb: w.ramp[min(max(l.band[i], 0), 4)])), style: StrokeStyle(lineWidth: 2.6, lineCap: .round)) }
                }
            }
        }
        if let h = here(size) { dot(ctx, h, Color(rgb: 0x2F6FE4)) }
    }

    private func dot(_ ctx: GraphicsContext, _ at: CGPoint, _ c: Color) {
        ctx.fill(Path(ellipseIn: CGRect(x: at.x - 5, y: at.y - 5, width: 10, height: 10)), with: .color(.white))
        ctx.stroke(Path(ellipseIn: CGRect(x: at.x - 5, y: at.y - 5, width: 10, height: 10)), with: .color(c), lineWidth: 2)
    }

    /// The label over a moment's place: a dark rounded pill with the number, its tail on the place ("28°").
    @ViewBuilder private func pinView(_ at: CGPoint, _ size: CGSize) -> some View {
        if let pin {
            GudiText(pin, 13, 700).foregroundStyle(.white).padding(.horizontal, 9).padding(.vertical, 4)
                .background(Color(rgb: 0x0E2233), in: Capsule())
                .position(x: min(max(at.x, 24), max(size.width - 24, 24)), y: max(at.y - 28, 14))
        }
    }
}

/// The story of the day (board L10, DS1 to DS5): the head for the kind of day over its numbers, "watch the story", a tappable
/// card per story item (a window onto the day where the moment has a place), "more from today" rows, and the picture's own
/// section at the end. No fall and no off-piste. The words are the approved `moment.*` ones; this view adds none.
struct StoryPage: View {
    let story: DayRec.Moments
    let summary: DayRec.DayModel.Summary
    let window: MomentWindowPaint
    var sample = false
    var preview: UIImage?
    var name: (String) -> String = { $0 }
    var onShare: (_ video: Bool) -> Void = { _ in }
    var onBack: () -> Void = {}
    var playFrom: Int?

    @Environment(\.ski) private var ski
    @Environment(\.layoutDirection) private var dir
    @State private var playStart: Int?
    @State private var playSingle: Int?

    private struct Words { var title: String?; var lines: [String] }
    private var texts: [Int: Words] {
        var out: [Int: Words] = [:]
        for (i, m) in story.items.enumerated() {
            guard let plan = MomentText.plan(m, zone: tbilisi, name: name) else { continue }
            let w = MomentText.render(plan, seed: m.seed)
            if w.title != nil || !w.lines.isEmpty { out[i] = Words(title: w.title, lines: w.lines) }
        }
        return out
    }
    private var split: (cards: [Int], more: [Int]) {
        let t = texts
        return StoryRules.fill(keys: story.items.map(\.key), story: story.story) { t[$0] != nil }
    }
    private var accent: Color { Color(rgb: 0x7C4FE0) }

    var body: some View {
        let c = ski.colors
        let t = texts, sp = split
        let head = MomentText.render(MomentText.head(theme: story.theme, descents: summary.descents, dropM: summary.dropM, distM: summary.distM),
                                     seed: DayRec.seed("story.head", summary.start))
        ZStack(alignment: .top) {
            c.snow.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 9) {
                    VStack(alignment: .leading, spacing: 2) {
                        if let h = head.title { GudiText(h, 27, 700).foregroundStyle(c.ink) }
                        ForEach(Array(head.lines.enumerated()), id: \.offset) { _, l in GudiText(l, 14).foregroundStyle(c.muted) }
                    }.padding(.horizontal, 4)
                    if !sp.cards.isEmpty {
                        Button { Fx.shared.tick(0.4); playSingle = nil; playStart = 0 } label: {
                            GudiText(S.appDsWatch, 16, 700).foregroundStyle(.white)
                                .frame(maxWidth: .infinity, minHeight: 52).background(accent, in: Capsule())
                        }.buttonStyle(.plain)
                    }
                    ForEach(Array(sp.cards.enumerated()), id: \.offset) { n, ix in card(n, ix, t[ix], solo: StoryRules.solo(cards: sp.cards.count)) }
                    if !sp.more.isEmpty {
                        GudiText(S.appDsMore, 15, 700).foregroundStyle(c.ink).padding(.horizontal, 4).padding(.top, 10)
                        ForEach(sp.more, id: \.self) { ix in moreRow(ix, t[ix]) }
                    }
                    pictureSection
                }
                .padding(.horizontal, 14).padding(.top, 72).padding(.bottom, 28).frame(maxWidth: 520)
            }
            topPill
        }
        .overlay {
            if let s = playStart {
                StoryPlayer(deck: playSingle.map { [$0] } ?? sp.cards, start: s, story: story, texts: t.mapValues { ($0.title, $0.lines) }, window: window,
                            preview: preview, onShare: { v in playStart = nil; onShare(v) }, onClose: { playStart = nil })
                    .transition(.opacity)
            }
        }
        .onAppear { if let p = playFrom { playStart = p } }
        .onAppear {
            guard !sample else { return }
            let n = min(3, sp.cards.filter { story.items[$0].key != "tomorrow" && story.items[$0].key != "trip" }.count)
            Telemetry.shared.event("story_view", ["moments": n, "surface": "end_of_day"])
        }
    }

    private var topPill: some View {
        let c = ski.colors
        return HStack(spacing: 0) {
            Button(action: onBack) {
                Image(systemName: "chevron.backward").font(.system(size: 17, weight: .semibold)).foregroundStyle(c.ink).frame(width: 48, height: 48)
            }.accessibilityLabel(S.appGBack)
            GudiText(S.appDayStoryTitle + " \u{B7} " + dateText, 15, 700).foregroundStyle(c.ink).lineLimit(2)
            Spacer(minLength: 8)
            if sample {
                GudiText(S.appDaySample, 12).foregroundStyle(c.ink).padding(.horizontal, 8).padding(.vertical, 2)
                    .background(Color(rgb: 0xA98BEE, opacity: 0.2), in: RoundedRectangle(cornerRadius: 10)).padding(.trailing, 14)
            }
        }
        .frame(minHeight: 48).background(c.paper.opacity(0.96), in: Capsule()).overlay(Capsule().stroke(c.rule, lineWidth: 1))
        .padding(8)
    }

    private var dateText: String {
        var cal = Calendar(identifier: .gregorian); cal.timeZone = tbilisi
        let d = Date(timeIntervalSince1970: Double(summary.start) / 1000)
        return "\(cal.component(.day, from: d)).\(cal.component(.month, from: d)).\(cal.component(.year, from: d))"
    }

    @ViewBuilder private func card(_ n: Int, _ ix: Int, _ w: Words?, solo: Bool) -> some View {
        let c = ski.colors
        let item = story.items[ix]
        let soft = item.key == "tomorrow"
        Button { Fx.shared.tick(0.3); playSingle = nil; playStart = n } label: {
            if solo {
                VStack(alignment: .leading, spacing: 10) {
                    MomentWindowView(item: item, w: window, pts: 70, radius: 18, pin: storyPin(item)).frame(height: 210)
                    VStack(alignment: .leading, spacing: 4) {
                        if let t = w?.title { GudiText(t, 20, 700).foregroundStyle(soft ? c.muted : c.ink) }
                        ForEach(Array((w?.lines ?? []).enumerated()), id: \.offset) { _, l in GudiText(l, 14.5).foregroundStyle(c.muted) }
                    }.padding(.horizontal, 8).padding(.bottom, 8)
                }
                .padding(8).frame(maxWidth: .infinity, alignment: .leading)
                .background(c.paper.opacity(0.96), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(c.rule, lineWidth: 1))
            } else {
                HStack(spacing: 12) {
                    MomentWindowView(item: item, w: window, pts: 46, radius: 14).frame(width: 76, height: 76)
                    VStack(alignment: .leading, spacing: 4) {
                        if let t = w?.title { GudiText(t, 16.5, 700).foregroundStyle(soft ? c.muted : c.ink) }
                        ForEach(Array((w?.lines ?? []).enumerated()), id: \.offset) { _, l in GudiText(l, 13.5).foregroundStyle(c.muted) }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.forward").foregroundStyle(c.muted)
                }
                .padding(.horizontal, 14).padding(.vertical, 12)
                .background(c.paper.opacity(0.96), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(c.rule, lineWidth: 1))
            }
        }.buttonStyle(.plain)
    }

    private func moreRow(_ ix: Int, _ w: Words?) -> some View {
        let c = ski.colors
        return Button { Fx.shared.tick(0.3); playSingle = ix; playStart = 0 } label: {
            HStack(spacing: 12) {
                MomentWindowView(item: story.items[ix], w: window, pts: 46, radius: 12).frame(width: 40, height: 40)
                VStack(alignment: .leading, spacing: 2) {
                    if let t = w?.title { GudiText(t, 15, 700).foregroundStyle(c.ink) }
                    ForEach(Array((w?.lines ?? []).enumerated()), id: \.offset) { _, l in GudiText(l, 13).foregroundStyle(c.muted) }
                }.frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.forward").foregroundStyle(c.muted)
            }.padding(.horizontal, 4).padding(.vertical, 6).frame(minHeight: 44)
        }.buttonStyle(.plain)
    }

    /// The end of the page: the picture 150 by 188, "share" and "save" beside it.
    private var pictureSection: some View {
        let c = ski.colors
        return VStack(alignment: .leading, spacing: 10) {
            GudiText(S.appDsPicture, 15, 700).foregroundStyle(c.ink).padding(.horizontal, 4)
            HStack(spacing: 12) {
                StoryPicturePreview(image: preview).frame(width: 150, height: 188)
                VStack(spacing: 8) {
                    ForEach([(S.appDayShare, true), (S.appShareSave, false)], id: \.0) { label, primary in
                        Button { Fx.shared.tick(0.4); onShare(false) } label: {
                            GudiText(label, 16, 700).foregroundStyle(primary ? Color.white : c.ink)
                                .frame(maxWidth: .infinity, minHeight: 56)
                                .background(primary ? accent : .clear, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(primary ? .clear : c.rule, lineWidth: 1.5))
                        }.buttonStyle(.plain)
                    }
                }
            }
        }.padding(.top, 14)
    }
}

/// The share picture's small preview: a quiet box while it is being drawn.
struct StoryPicturePreview: View {
    let image: UIImage?
    @Environment(\.ski) private var ski
    var body: some View {
        ZStack {
            ski.colors.rule
            if let image { Image(uiImage: image).resizable().scaledToFill() }
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(ski.colors.rule, lineWidth: 1))
        .accessibilityHidden(true)
    }
}

/// The player (DS2, DS3): segments at the top (one per moment, then the finale) that start at the reading start, six seconds
/// a moment, a tap on the inline-end half goes back and on the rest forward, a press holds. The finale is the picture's own
/// page. The camera glides between moments (300 ms; none with reduce motion).
struct StoryPlayer: View {
    let deck: [Int]
    let start: Int
    let story: DayRec.Moments
    let texts: [Int: (String?, [String])]
    let window: MomentWindowPaint
    var preview: UIImage?
    var onShare: (_ video: Bool) -> Void
    var onClose: () -> Void

    @Environment(\.ski) private var ski
    @Environment(\.layoutDirection) private var dir
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var cur = 0
    @State private var frac: Float = 0
    @State private var held = false
    @State private var glide: Float = 1
    @State private var fromIx: Int?
    @State private var started = false
    @State private var downAt: CGPoint?

    private var count: Int { deck.count + 1 }
    private var rtl: Bool { dir == .rightToLeft }

    var body: some View {
        let c = ski.colors
        GeometryReader { geo in
            ZStack(alignment: .top) {
                c.snow.ignoresSafeArea()
                if cur < deck.count { moment(deck[cur]) } else { finale }
                segments
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { v in if downAt == nil { downAt = v.startLocation }; held = true }
                .onEnded { v in
                    held = false
                    let moved = hypot(v.location.x - v.startLocation.x, v.location.y - v.startLocation.y)
                    guard moved < 12 else { return }
                    // the finale's buttons take their own taps; a tap there is not a page turn when it lands on them
                    if cur >= deck.count && v.startLocation.y > geo.size.height * 0.28 { return }
                    if StoryRules.tapBack(x: Float(v.startLocation.x), width: Float(geo.size.width), rtl: rtl) { go(StoryRules.prev(cur)) }
                    else if let n = StoryRules.next(cur, count: count) { go(n) } else { onClose() }
                })
        }
        .onAppear { if !started { started = true; cur = min(max(start, 0), count - 1) } }
        .task(id: "\(cur)-\(held)") { await run() }
        .accessibilityAction(.escape) { onClose() }
    }

    private func go(_ n: Int) {
        let prev = cur
        frac = 0
        if prev != n, prev < deck.count, n < deck.count, !reduceMotion { fromIx = deck[prev]; glide = 0; withAnimation(.timingCurve(0.2, 0, 0, 1, duration: Double(StoryRules.glideMs) / 1000)) { glide = 1 } }
        else { fromIx = nil; glide = 1 }
        cur = n
    }

    /// Fills the segment while the player is not held; moves on at the end of the moment (never past the finale).
    private func run() async {
        guard !held, cur < count - 1 else { return }
        var last = Date()
        while !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(33))
            if Task.isCancelled { return }
            let now = Date()
            frac += Float(now.timeIntervalSince(last) * 1000) / Float(StoryRules.momentMs); last = now
            if frac >= 1 { await MainActor.run { if let n = StoryRules.next(cur, count: count) { go(n) } }; return }
        }
    }

    @ViewBuilder private func moment(_ ix: Int) -> some View {
        let c = ski.colors
        let item = story.items[ix]
        let t = texts[ix] ?? (nil, [])
        VStack(spacing: 14) {
            MomentWindowView(item: item, w: window, pts: 110, radius: 24, from: fromIx.map { story.items[$0] }, glide: CGFloat(glide), pin: storyPin(item))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            VStack(alignment: .leading, spacing: 6) {
                if let title = t.0 { GudiText(title, 22, 700).foregroundStyle(c.ink) }
                ForEach(Array(t.1.enumerated()), id: \.offset) { _, l in GudiText(l, 15).foregroundStyle(c.muted) }
            }
            .padding(18).frame(maxWidth: .infinity, alignment: .leading)
            .background(c.paper.opacity(0.96), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(c.rule, lineWidth: 1))
        }
        .padding(.top, 76).padding(.horizontal, 16).padding(.bottom, 24)
        .accessibilityElement(children: .combine)
    }

    private var finale: some View {
        let c = ski.colors
        return VStack(spacing: 12) {
            Spacer()
            GudiText(S.appDsPicture, 24, 700).foregroundStyle(c.ink).multilineTextAlignment(.center)
            StoryPicturePreview(image: preview).frame(width: 150, height: 188)
            HStack(spacing: 8) {
                ForEach([(S.appDayShare, true), (S.appShareSave, false)], id: \.0) { label, primary in
                    Button { Fx.shared.tick(0.4); onShare(false) } label: {
                        GudiText(label, 16, 700).foregroundStyle(primary ? Color.white : c.ink)
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .background(primary ? Color(rgb: 0x7C4FE0) : .clear, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(primary ? .clear : c.rule, lineWidth: 1.5))
                    }.buttonStyle(.plain)
                }
            }
            Button { onShare(true) } label: { GudiText(S.appShareVideo, 15, 700).foregroundStyle(Color(rgb: 0x7C4FE0)).frame(minHeight: 44).padding(.horizontal, 12) }
                .buttonStyle(.plain)
            Spacer()
        }.padding(.horizontal, 16).padding(.top, 64)
    }

    /// The segments follow the layout direction: the first starts at the reading start (the right in Hebrew).
    private var segments: some View {
        let c = ski.colors
        return VStack(spacing: 6) {
            HStack(spacing: 4) {
                ForEach(0..<count, id: \.self) { s in
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Capsule().fill(c.rule)
                            Capsule().fill(c.ink).frame(width: g.size.width * CGFloat(StoryRules.segmentFill(seg: s, cur: cur, frac: frac)))
                        }
                    }.frame(height: 4)
                }
            }
            HStack {
                GudiText(S.appDsIOfN(i: String(cur + 1), n: String(count)), 13).foregroundStyle(c.muted)
                Spacer()
                Button(action: onClose) { Image(systemName: "xmark").font(.system(size: 17, weight: .semibold)).foregroundStyle(c.ink).frame(width: 44, height: 44) }
                    .accessibilityLabel(S.appGBack)
            }
        }.padding(.horizontal, 12).padding(.top, 8)
    }
}
#endif
