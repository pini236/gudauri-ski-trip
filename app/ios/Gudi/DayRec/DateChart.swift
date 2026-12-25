import SwiftUI
import GudiDomain

/// The ridge of a date (DD57) and its scrolled strip: recorded time only, a seam of a fixed width, without its length, where nothing was recorded, one
/// top speed. Each recording's ground and lines are drawn on their own, so nothing joins two of them. The chart of one
/// recording is `RidgeChart`.
private struct DateDraw {
    let d: DateDay, axis: DayScreen.Axis, lo: Float, hi: Float, top: CGFloat, bottom: CGFloat
    /// Where the ground and the seams end, when it is under the lowest point.
    let floor: CGFloat

    init(_ d: DateDay, w: CGFloat, seam: Double, top: CGFloat, bottom: CGFloat, floor: CGFloat? = nil) {
        self.d = d; self.top = top; self.bottom = bottom; self.floor = floor ?? bottom
        axis = DayScreen.Axis(d.pieces, w: Double(w), seam: seam)
        lo = d.read.compactMap { $0.elev.min() }.min() ?? 0; hi = d.read.compactMap { $0.elev.max() }.max() ?? 1
    }

    func px(_ t: Int64) -> CGFloat { CGFloat(axis.x(t)) }
    func py(_ e: Float) -> CGFloat { bottom - CGFloat((e - lo) / max(hi - lo, 1)) * (bottom - top) }

    /// The ground of each recording, then its lines: a stretch out of descents is one path (its dots never start again at a point), a
    /// descent is its whole path for the edge under it, then its colours by band. Edges are all under, so none covers a colour.
    /// `until`: the lines go only up to this moment (the film's); the ground is always whole.
    func tracks(_ ctx: GraphicsContext, ground: Color, until: Int64 = .max, up: (Path) -> Void, edge: ((Path) -> Void)? = nil, down: (Path, Int) -> Void) {
        var edges: [Path] = [], colours: [(Path, Int)] = []
        for p in d.read {
            let tr = p.paint.track
            guard tr.t.count >= 2, p.elev.count == tr.t.count else { continue }
            let q = tr.t.indices.map { CGPoint(x: px(tr.t[$0]), y: py(p.elev[$0])) }
            var area = Path(); area.move(to: CGPoint(x: q[0].x, y: floor))
            for a in q { area.addLine(to: a) }
            area.addLine(to: CGPoint(x: q[q.count - 1].x, y: floor)); area.closeSubpath()
            ctx.fill(area, with: .color(ground))
            func path(_ a: Int, _ b: Int) -> Path { var s = Path(); s.move(to: q[a]); for k in (a + 1)...b { s.addLine(to: q[k]) }; return s }
            let last = min(tr.t.firstIndex { $0 > until } ?? q.count - 1, q.count - 1)
            /// The end of the lines from `i` that are alike.
            func end(_ i: Int, _ alike: (Int) -> Bool) -> Int { var j = i + 1; while j < last, alike(j) { j += 1 }; return j }
            var i = 0
            while i < last {
                let j = end(i) { tr.down[$0] == tr.down[i] }
                if tr.down[i] {
                    edges.append(path(i, j))
                    var k = i
                    while k < j { let m = min(end(k) { tr.band[$0] == tr.band[k] }, j); colours.append((path(k, m), tr.band[k])); k = m }
                } else { up(path(i, j)) }
                i = j
            }
        }
        if let edge { edges.forEach(edge) }
        for (s, band) in colours { down(s, band) }
    }

    func seams(_ ctx: GraphicsContext, from top: CGFloat, _ c: Color) {
        for p in d.pieces where p.seam {
            for x in [px(p.from) + 1, px(p.to) - 1] {
                var s = Path(); s.move(to: CGPoint(x: x, y: top)); s.addLine(to: CGPoint(x: x, y: floor))
                ctx.stroke(s, with: .color(c), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
            }
        }
    }
}

struct DateChart: View {
    let d: DateDay
    let ramp: [UInt32]
    @Environment(\.ski) private var ski

    var body: some View {
        let c = ski.colors, n = d.numbers, top = n?.maxId.flatMap { d.part($0) }
        let bubble: String? = n?.maxAt.map { S.appRidgeBubble(time: DaysByDate.hm($0, top?.rec.tz), kmh: DayRec.LiveNumbers.maxKmh(n?.maxKmh)) }
        Canvas { ctx, size in draw(ctx, size, c, top, bubble) }
            .frame(maxWidth: .infinity).frame(height: 176)
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityElement(children: .ignore).accessibilityLabel(bubble ?? S.appRecRidgeA11y)
    }

    private func label(_ s: String, _ c: Color, bold: Bool = false) -> Text { Text(s).font(ski.type.text(11, bold ? .bold : .regular)).foregroundColor(c) }

    private func draw(_ ctx: GraphicsContext, _ size: CGSize, _ c: SkiColors, _ topPart: DateDay.Part?, _ bubble: String?) {
        let bottom = size.height - 18, night = c.dark, big = CGSize(width: 400, height: 40)
        let g = DateDraw(d, w: size.width, seam: DayScreen.seamChart, top: 34, bottom: bottom)

        // the top speed's bubble has its place first; a rest's length that would touch it or another is left out (the timeline says them all)
        var pin: CGPoint?, box = CGRect.null
        let said = bubble.map { ctx.resolve(label($0, .white, bold: true)) }
        if let said, let at = d.numbers?.maxAt, let p = topPart, !p.elev.isEmpty {
            let k = min(p.paint.track.t.firstIndex { $0 >= at } ?? p.elev.count - 1, p.elev.count - 1)
            let q = CGPoint(x: g.px(at), y: g.py(p.elev[k])), m = said.measure(in: big), w = m.width + 16, h = m.height + 6
            pin = q
            box = CGRect(x: min(max(q.x - w / 2, 0), max(size.width - w, 0)), y: max(q.y - 10 - h, 0), width: w, height: h)
        }
        var taken = [box]
        func words(_ t: GraphicsContext.ResolvedText, centre x: CGFloat, y: CGFloat) {
            let m = t.measure(in: big), r = CGRect(x: min(max(x - m.width / 2, 0), max(size.width - m.width, 0)), y: y, width: m.width, height: m.height)
            if taken.contains(where: { $0.intersects(r.insetBy(dx: -2, dy: -2)) }) { return }
            taken.append(r); ctx.draw(t, at: r.origin, anchor: .topLeading)
        }

        for h in TL.gridLines(lo: g.lo, hi: g.hi) {
            var p = Path(); p.move(to: CGPoint(x: 0, y: g.py(Float(h)))); p.addLine(to: CGPoint(x: size.width, y: g.py(Float(h))))
            ctx.stroke(p, with: .color(c.rule), lineWidth: 1)
        }
        for b in d.read.flatMap(\.breaks) {
            let x0 = g.px(b.t0), x1 = max(g.px(b.t0 + Int64(b.minutes) * 60_000), x0 + 2)
            ctx.fill(Path(CGRect(x: x0, y: 0, width: x1 - x0, height: bottom)), with: .color(Color(rgb: 0xF2C13D).opacity(0.18)))
            let icon = CGRect(x: min(max((x0 + x1) / 2 - 7, 0), size.width - 14), y: 2, width: 14, height: 14)
            if !box.intersects(icon) { ctx.draw(ctx.resolve(Image(systemName: "chair.lounge")), in: icon) }
            words(ctx.resolve(label(S.appRecMinutes(min: String(b.minutes)), c.muted)), centre: (x0 + x1) / 2, y: 18)
        }
        let caseC = night ? Color(rgb: DayPaint.caseNight) : .white, liftC = Color(rgb: night ? DayPaint.liftNight : DayPaint.liftDay).opacity(0.75)
        g.tracks(ctx, ground: Color(rgb: ramp[0]).opacity(0.30),
                 up: { ctx.stroke($0, with: .color(liftC), style: StrokeStyle(lineWidth: 1.2, dash: [1.5, 3.5])) },
                 edge: { ctx.stroke($0, with: .color(caseC), style: StrokeStyle(lineWidth: 4.6, lineCap: .round, lineJoin: .round)) },
                 down: { p, band in
                     ctx.stroke(p, with: .color(Color(rgb: ramp[min(max(band, 0), ramp.count - 1)])), style: StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round))
                 })
        g.seams(ctx, from: 26, c.muted)
        // the grid's labels on a little page-coloured plate, over the data
        for h in TL.gridLines(lo: g.lo, hi: g.hi) {
            let y = g.py(Float(h)), t = ctx.resolve(label(String(h), c.muted)), m = t.measure(in: big)
            ctx.fill(Path(CGRect(x: 0, y: y - m.height - 1, width: m.width + 6, height: m.height)), with: .color(c.snow.opacity(0.85)))
            ctx.draw(t, at: CGPoint(x: 3, y: y - m.height - 1), anchor: .topLeading)
        }
        // the hours, only where it was recorded, by the first recording's clock, and none over another
        let tz = d.recs.first?.tz.flatMap { TimeZone(identifier: $0) } ?? tbilisi, hour: Int64 = 3_600_000
        var free: CGFloat = 0
        for p in d.pieces where !p.seam {
            let off = Int64(tz.secondsFromGMT(for: Date(timeIntervalSince1970: Double(p.from) / 1000))) * 1000
            var h = ((p.from + off) / hour + 1) * hour - off
            while h < p.to {
                let x = g.px(h), t = ctx.resolve(label(DaysByDate.hm(h, tz.identifier), c.muted)), m = t.measure(in: big)
                var s = Path(); s.move(to: CGPoint(x: x, y: bottom)); s.addLine(to: CGPoint(x: x, y: bottom + 3))
                ctx.stroke(s, with: .color(c.rule), lineWidth: 1)
                let left = min(max(x - m.width / 2, 0), size.width - m.width)
                if left >= free { ctx.draw(t, at: CGPoint(x: left, y: bottom + 4), anchor: .topLeading); free = left + m.width + 6 }
                h += hour
            }
        }
        if let pin, let said {
            let dark = Color(rgb: 0x0E2233)
            var stem = Path(); stem.move(to: pin); stem.addLine(to: CGPoint(x: pin.x, y: box.maxY))
            ctx.stroke(stem, with: .color(dark), lineWidth: 1.2)
            ctx.fill(Path(roundedRect: box, cornerRadius: box.height / 2), with: .color(dark))
            ctx.draw(said, at: CGPoint(x: box.minX + 8, y: box.minY + 3), anchor: .topLeading)
            let dot = Path(ellipseIn: CGRect(x: pin.x - 3.5, y: pin.y - 3.5, width: 7, height: 7))
            ctx.fill(dot, with: .color(.white)); ctx.stroke(dot, with: .color(Color(rgb: ramp[ramp.count - 1])), lineWidth: 1.6)
        }
    }
}

/// The scrolled ridge of the date (DD58), as `RidgeStrip` of one recording.
struct DateStrip: View {
    let d: DateDay
    let ramp: [UInt32]
    let window: (Int64, Int64)?
    let onTap: (Int64) -> Void
    @Environment(\.ski) private var ski

    var body: some View {
        let c = ski.colors
        Canvas { ctx, size in
            let g = DateDraw(d, w: size.width, seam: DayScreen.seamStrip, top: 8, bottom: size.height - 8)
            g.tracks(ctx, ground: Color(rgb: ramp[0]).opacity(0.30),
                     up: { ctx.stroke($0, with: .color(c.muted), lineWidth: 0.8) },
                     down: { p, band in ctx.stroke(p, with: .color(Color(rgb: ramp[min(max(band, 0), ramp.count - 1)])), lineWidth: 1.8) })
            g.seams(ctx, from: 6, c.muted)
            if let (a, b) = window {
                let x0 = min(max(g.px(a), 0), size.width - 2), x1 = min(max(g.px(b), x0 + 2), size.width)
                let r = Path(roundedRect: CGRect(x: x0, y: 2, width: x1 - x0, height: size.height - 4), cornerRadius: 6)
                ctx.fill(r, with: .color(TlTone.acc.opacity(0.14))); ctx.stroke(r, with: .color(TlTone.acc), lineWidth: 2)
            }
        }
        .frame(height: 52).frame(maxWidth: .infinity)
        .background(c.paper.opacity(0.94), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(c.rule, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .environment(\.layoutDirection, .leftToRight)
        .overlay(GeometryReader { geo in
            Color.clear.contentShape(Rectangle()).gesture(SpatialTapGesture().onEnded { v in
                onTap(DayScreen.Axis(d.pieces, w: Double(geo.size.width), seam: DayScreen.seamStrip).time(Double(v.location.x)))
            })
        })
        .accessibilityElement(children: .ignore).accessibilityLabel(S.appDtTitle).accessibilityAddTraits(.isButton)
    }
}

/// The ridge under the film of the date (board DD51), Android's `DateFilmPanel`: the ground of the recorded time, the lines up to the film's
/// moment `now`, the seams, and a line at the moment. A drag moves the film, a tap stops it or lets it run.
struct DateFilmStrip: View {
    let d: DateDay
    let now: Int64
    let onSeek: (Int64) -> Void
    let onTap: () -> Void
    /// VoiceOver's swipe up (1) or down (-1).
    let onStep: (Int) -> Void
    @Environment(\.ski) private var ski

    var body: some View {
        let c = ski.colors, night = c.dark, ramp = night ? DayPaint.night : DayPaint.day
        Canvas { ctx, size in
            let g = DateDraw(d, w: size.width, seam: DayScreen.seamStrip, top: 8, bottom: size.height - 6, floor: size.height)
            let up = Color(rgb: night ? DayPaint.liftNight : DayPaint.liftDay).opacity(0.7)
            g.tracks(ctx, ground: Color(rgb: ramp[0]).opacity(0.35), until: now,
                     up: { ctx.stroke($0, with: .color(up), style: StrokeStyle(lineWidth: 1, dash: [1.5, 3])) },
                     down: { p, band in ctx.stroke(p, with: .color(Color(rgb: ramp[min(max(band, 0), ramp.count - 1)])), lineWidth: 2.2) })
            g.seams(ctx, from: 6, c.ink.opacity(0.6))
            var line = Path(); line.move(to: CGPoint(x: g.px(now), y: 0)); line.addLine(to: CGPoint(x: g.px(now), y: size.height))
            ctx.stroke(line, with: .color(c.ink), lineWidth: 1.6)
        }
        .frame(height: 72).frame(maxWidth: .infinity)
        .background(night ? Color.white.opacity(0.12) : Color(rgb: 0xF6F3FD))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .environment(\.layoutDirection, .leftToRight)
        .overlay(GeometryReader { geo in
            Color.clear.contentShape(Rectangle())
                .onTapGesture(perform: onTap)
                .gesture(DragGesture(minimumDistance: 6).onChanged { v in
                    let w = Double(geo.size.width)
                    onSeek(DayScreen.Axis(d.pieces, w: w, seam: DayScreen.seamStrip).time(min(max(Double(v.location.x), 0), w)))
                })
        }.environment(\.layoutDirection, .leftToRight))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(S.appDayReplay)
        .accessibilityValue(DaysByDate.hm(now, d.zone(now).identifier))
        .accessibilityAdjustableAction { a in
            switch a { case .increment: onStep(1); case .decrement: onStep(-1); @unknown default: break }
        }
    }
}
