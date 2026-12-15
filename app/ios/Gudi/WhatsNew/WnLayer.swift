import SwiftUI
import UIKit
import GudiData
import GudiDomain

/// "New this season" on the mountain (WN, decision 110; design/handoff/2026-12-13-whats-new-2/README.md, "Round 4"): the
/// approximate routes as hollow lines (runs) and hollow cables (lifts), the "new" marks (a star on the line), and the chosen
/// route's tag. The port of Android's `redesign/WnLayer.kt`: one layer over both stages, projected through the stage's own
/// `toScreen` in the same frame as the marks (so lines and marks never read two poses), widths scaled by the stage's
/// `lineScale()`. Every look is a `WnStyle` constant.

/// One approximate route as the layer keeps it: its line in metres of the site's projection.
struct WnLine {
    let route: WhatsNew.Route
    let item: String
    let kobi: Bool
    let m: [(x: Double, y: Double)]
    var isLift: Bool { route.kind == "lift" }
    var carpet: Bool { route.id.contains("carpet") }
    /// round 5 draw-in: a run draws from its start (top), a lift's cable from the bottom station up; true when `m` runs the other way
    var drawReversed = false
}

/// A line a "new" mark sits on: a drawn route's, or the old lift line a tag route rides (the Snow Park T-bar).
struct WnMarkLine {
    let item: String
    let name: String
    let kobi: Bool
    let m: [(x: Double, y: Double)]
    let station: Bool
}

/// The drawable routes and the mark lines, built once per data.
struct WnLines {
    let d: WhatsNew.Data
    let lines: [WnLine]
    let marks: [WnMarkLine]
    /// the old lift line each tag route rides (the Snow Park T-bar), bottom first, by route id
    let tagLines: [String: [(x: Double, y: Double)]]
    /// round 5: the pistes the night and snow stops light, top first (one list per segment), by piste key
    let refLines: [String: [[(x: Double, y: Double)]]]
    /// the night stop's lift (the real New Goodaura chair), its OSM id
    let nightLift: String?
    /// the lit lines of a night item whose `litLines` resolve (architect 15.12.2026), top first, by item id
    let litLines: [String: [[(x: Double, y: Double)]]]

    /// The lines a night or snow stop lights, glows and frames: the night item's lit lines when they resolve, else its refs'
    /// pistes (as before). Never drawn as a line, starred or tapped.
    func stopLines(_ item: WhatsNew.Item) -> [[(x: Double, y: Double)]] {
        if let l = litLines[item.id] { return l }
        return item.refs.flatMap { refLines[$0] ?? [] }
    }
    /// The same, one group per ref (the snow rise is staggered per run); a lit night item is one group.
    func stopGroups(_ item: WhatsNew.Item) -> [[[(x: Double, y: Double)]]] {
        if let l = litLines[item.id] { return [l] }
        return item.refs.map { refLines[$0] ?? [] }
    }

    init(_ d: WhatsNew.Data, runs: RunsData) {
        self.d = d
        // the architect's gate (approx-routes-use.json): an approximate line is drawn, tapped, marked and framed, nothing else
        let t = runs.terrain
        func high(_ a: (x: Double, y: Double), _ b: (x: Double, y: Double)) -> Bool { t.elev(a.x, a.y) > t.elev(b.x, b.y) }
        lines = WhatsNew.allows("draw") ? d.drawableRoutes().map { r in
            var l = WnLine(route: r, item: d.itemForRoute(r.id)?.id ?? r.id, kobi: WnRules.onKobi(d, r.id),
                           m: r.g.map { (Geo.x($0[1]), Geo.y($0[0])) })
            if let a = l.m.first, let b = l.m.last { l.drawReversed = l.isLift ? high(a, b) : high(b, a) }
            return l
        } : []
        var refs: [String: [[(x: Double, y: Double)]]] = [:]
        let refKeys = Set(d.items.filter { $0.kind == .night || $0.kind == .snow }.flatMap(\.refs))
        for p in runs.runs.pistes where refKeys.contains(p.key) {
            refs[p.key] = p.segs.filter { !$0.area && $0.g.count >= 2 }.map { sg in
                var m = sg.g.map { (x: Geo.x($0[1]), y: Geo.y($0[0])) }
                if high(m[m.count - 1], m[0]) { m.reverse() }
                return m
            }
        }
        refLines = refs
        var lit: [String: [[(x: Double, y: Double)]]] = [:]
        if WhatsNew.allowsLit("light") {
            for it in d.items {
                guard let ll = d.litLines(of: it) else { continue }
                lit[it.id] = ll.map { l in
                    var m = l.g.map { (x: Geo.x($0[1]), y: Geo.y($0[0])) }
                    if high(m[m.count - 1], m[0]) { m.reverse() }
                    return m
                }
            }
        }
        litLines = lit
        let nightRef = d.items.first { $0.kind == .night }?.refs.first
        nightLift = nightRef.flatMap { n in runs.runs.lifts.first { $0.name == n } }.map { String($0.id) }
        let order = WnRules.newOrder.compactMap { d.item($0) } + d.items.filter { !WnRules.newOrder.contains($0.id) }
        var tl: [String: [(x: Double, y: Double)]] = [:]
        var marks: [WnMarkLine] = []
        for item in order {
            for rid in item.routes { if let l = lines.first(where: { $0.route.id == rid }) { marks.append(WnMarkLine(item: l.item, name: l.route.name, kobi: l.kobi, m: l.m, station: l.isLift)) } }
        }
        for item in order {
            for t in WnRules.tags(d, item) {
                guard let id = t.onLift, let lift = runs.runs.lifts.first(where: { $0.id == String(id) }), lift.line.count >= 2 else { continue }
                var m = lift.line
                if runs.terrain.elev(m[0].x, m[0].y) > runs.terrain.elev(m[m.count - 1].x, m[m.count - 1].y) { m.reverse() }
                tl[t.id] = m
                marks.append(WnMarkLine(item: item.id, name: t.name, kobi: false, m: m, station: true))
            }
        }
        self.marks = marks
        tagLines = tl
    }

    /// metres of an item's drawn routes (the frame call's points)
    func points(_ itemId: String) -> [CGPoint] {
        guard let item = d.item(itemId) else { return [] }
        return WnRules.drawnRoutes(d, item).flatMap { r in r.g.map { CGPoint(x: Geo.x($0[1]), y: Geo.y($0[0])) } }
    }
}

/// The boxes a "new" mark keeps clear of that other layers place (round 4: the Kobi side pill, the lift name flag, the shelf's run name
/// pill, the meeting pins), in screen points, as Android's `WnBlockers`: each layer writes its box under its own key on every frame it
/// draws and clears it when it goes. Main thread only (SwiftUI body and the layer's frame); never observed, so writing it from a body
/// does not redraw anything.
enum WnBlockers {
    nonisolated(unsafe) private static var boxes: [String: MapLabels.Box] = [:]
    static func set(_ key: String, _ b: MapLabels.Box?) { boxes[key] = b }
    static func clear(prefix: String) { for k in boxes.keys where k.hasPrefix(prefix) { boxes[k] = nil } }
    /// l, t, r, b quads for `WnRules.place`
    static var quads: [Float] {
        boxes.values.flatMap { [Float($0.x), Float($0.y), Float($0.x + $0.w), Float($0.y + $0.h)] }
    }
}

/// 0xAARRGGBB with the alpha byte, times `a`.
func wnColor(_ argb: UInt32, _ a: Double = 1) -> Color {
    Color(rgb: argb & 0xFFFFFF, opacity: Double(argb >> 24) / 255 * a)
}

/// The near view (round 4): picture pinch from `markNearZoom`, the live camera closer than its opening framing.
@MainActor func wnNear(_ stage: MountainStage) -> Bool {
    stage.zoomNow() >= Double(stage is PictureStageModel ? WnStyle.markNearZoom : WnStyle.markNearZoomLive)
}

/// The picture on iOS has no Kobi face: a Kobi route shows on the live model only.
@MainActor private func shows(_ stage: MountainStage, kobi: Bool) -> Bool { !(stage is PictureStageModel) || kobi == stage.onKobiSide() }

/// The approximate line nearest a tap at `p` (screen points) within `WnRules.tapRadius`: its item and distance, from the stage's
/// pose now (the same `toScreen` the layer draws with). Only the lines the stage shows (no Kobi route on the picture); the caller
/// lets it win only by `WnRules.approxWins`, so a real run or station at the same distance keeps the tap.
@MainActor func wnTapHit(_ lines: WnLines, stage: MountainStage, at p: CGPoint) -> (item: String, d: Double)? {
    guard WhatsNew.allows("tap") else { return nil }
    let shown = lines.lines.filter { shows(stage, kobi: $0.kobi) }
    let top = Double(LiftFocus.topInset)
    let scr: [[(Double, Double)?]] = shown.map { l in
        l.m.map { q -> (Double, Double)? in
            guard let s = stage.toScreen(x: q.x, y: q.y, up: 0), s.x.isFinite, s.y.isFinite, Double(s.y) > top else { return nil }
            return (Double(s.x), Double(s.y))
        }
    }
    return WnRules.approxHit(scr, x: Double(p.x), y: Double(p.y)).map { (shown[$0.index].item, $0.d) }
}

// MARK: the layer

struct WnRouteLayer: View {
    let lines: WnLines
    let stage: MountainStage
    /// the item drawn chosen (the open card, the shelf's middle card)
    let selected: String?
    /// the items at full strength while a shelf lens shows (nil: all)
    let lit: Set<String>?
    /// the chosen route's tag shows (shelf or card up)
    let showTag: Bool
    /// the free screen for the marks (round 4: never under the top pill, the dock, a sheet or the shelf): its width and the bottom
    /// limit in points from the top
    let screenW: Double
    let freeBottom: Double
    /// round 5: the tour's clock (nil outside the "new" lens)
    var tour: WnTourState? = nil
    @Environment(\.gudi) private var g

    /// one frame: the projected lines, the marks and the tag, all from the same pose
    private struct Frame {
        var paths: [(WnLine, [[CGPoint]])] = []
        var marks: [(WnRules.Mark, WnMarkLine)] = []
        var tag: (CGPoint, String, String?, UInt32)?
        var snowpark: CGPoint?
        var picture = true
        var scale = 1.0
        var near = false
        /// round 5: the draw-in per item, the night veil and lamps, the snow's rise and glint
        var reveal: [String: WnTourState.Line] = [:]
        var veil = 0.0
        var lamps = 0.0
        var lit: [[CGPoint]] = []
        var snow: [(runs: [CGPoint], rise: Double)] = []
        var glint: Double?
    }

    private static let guardTop = Double(LiftFocus.topInset)

    var body: some View {
        let night = g.t.night
        TimelineView(.animation) { ctx in
            let f = frame(night: night, now: ctx.date)
            ZStack(alignment: .topLeading) {
                // the night stop's veil over the stage, under the WN layer (round 5, WN5)
                if f.veil > 0 { wnColor(0x94060B16, f.veil).ignoresSafeArea() }
                Canvas { ctx, _ in draw(f, into: &ctx, night: night) }
                ForEach(Array(f.marks.enumerated()), id: \.offset) { _, mk in
                    Group {
                        if mk.0.capsule { WnCapsule(night: night, ring: true) } else { WnDisc(night: night) }
                    }
                    .scaleEffect(CGFloat(starScale(f, mk.1.item, mk.0.route)))
                    .position(x: CGFloat(mk.0.x), y: CGFloat(mk.0.y))
                    .accessibilityLabel(S.appWnMark + " · " + mk.1.name)
                }
                if let t = f.tag { WnTag(name: t.1, sub: t.2, plate: t.3).fixedSize().position(tagCentre(t.0, name: t.1, sub: t.2)) }
                if let p = f.snowpark { WnTag(name: S.appWnSnowparkTag, sub: nil, plate: WnStyle.wire(night)).fixedSize().position(tagCentre(p, name: S.appWnSnowparkTag, sub: nil)) }
            }
        }
        // places are screen points from the left: the layout direction (Hebrew) must not mirror them
        .environment(\.layoutDirection, .leftToRight)
        .allowsHitTesting(false)
    }

    // the tag sits 26 to the right of its point, its top 18 above it (Android's `WnTag`)
    private func tagSize(_ name: String, _ sub: String?) -> CGSize {
        let w = max(StageLabelFont.width(name, size: Double(WnStyle.tagName), weight: 700), sub.map { StageLabelFont.width($0, size: Double(WnStyle.tagSub), weight: 400) } ?? 0) + 16
        return CGSize(width: w, height: sub == nil ? 23 : 38)
    }
    private func tagCentre(_ p: CGPoint, name: String, sub: String?) -> CGPoint {
        let s = tagSize(name, sub)
        return CGPoint(x: p.x + 26 + s.width / 2, y: p.y - 18 + s.height / 2)
    }

    /// a mark's scale in the tour: its item's star (the second T-bar star, the Snow Park tag's, lands 0.12 s later)
    private func starScale(_ f: Frame, _ item: String, _ index: Int) -> Double {
        guard let r = f.reveal[item] else { return 1 }
        let first = lines.marks.firstIndex { $0.item == item } ?? index
        let k = index - first
        return r.stars.indices.contains(k) ? r.stars[k] : (r.stars.last ?? 1)
    }

    private func frame(night: Bool, now: Date) -> Frame {
        var f = Frame()
        if let tour {
            for id in Set(lines.lines.map(\.item) + lines.marks.map(\.item)) { if let r = tour.line(id, now) { f.reveal[id] = r } }
            let n = tour.night(now)
            f.veil = n.veil
            f.lamps = n.lamps
            if tour.current == "night" || tour.current == "snow", let item = lines.d.item(tour.current!) {
                var shown: [[CGPoint]] = []
                for (i, group) in lines.stopGroups(item).enumerated() {
                    for seg in group {
                        let pts = seg.compactMap { p -> CGPoint? in stage.toScreen(x: p.x, y: p.y, up: 0).flatMap { $0.x.isFinite && $0.y.isFinite ? $0 : nil } }
                        guard pts.count >= 2 else { continue }
                        if item.kind == .night { shown.append(pts) } else { f.snow.append((pts, tour.snow(i, now))) }
                    }
                }
                f.lit = shown
                if item.kind == .snow { f.glint = tour.glint(item.refs.count, now) }
            }
        }
        f.picture = stage is PictureStageModel
        f.scale = stage.lineScale()
        f.near = wnNear(stage)
        let top = Self.guardTop
        func scr(_ p: (x: Double, y: Double)) -> CGPoint? {
            guard let s = stage.toScreen(x: p.x, y: p.y, up: 0), s.x.isFinite, s.y.isFinite, Double(s.y) > top else { return nil }
            return s
        }
        for l in lines.lines where shows(stage, kobi: l.kobi) {
            var runs: [[CGPoint]] = [], cur: [CGPoint] = []
            for p in l.m { if let s = scr(p) { cur.append(s) } else if !cur.isEmpty { runs.append(cur); cur = [] } }
            if !cur.isEmpty { runs.append(cur) }
            f.paths.append((l, runs))
        }
        // the chosen route's tag, and its box for the selected capsule's slide
        var boxes: [Float] = []
        if showTag, let sel = selected, let first = lines.lines.first(where: { $0.item == sel }), shows(stage, kobi: first.kobi) {
            let xy = first.m.flatMap { [Float($0.x), Float($0.y)] }
            if let mid = WnRules.along(xy, 0.5), let p = scr((Double(mid.0), Double(mid.1))), Double(p.y) > top + 11 {
                let sub = S.appWnApprox
                // the route's name is the data's Latin name (`T-bar (Tatra)`): isolated left to right, so Hebrew does not flip its brackets
                // a lift's tag names its item in the UI language (Android: `item.title(wnLang)`; `מסוע מקורה`, not `Covered carpet`)
                let item = first.isLift ? lines.d.item(first.item) : nil
                let name = item.map { $0.title(Strings.shared.lang.rawValue) } ?? ("\u{2066}" + first.route.name + "\u{2069}")
                f.tag = (p, name, sub, first.isLift ? WnStyle.wire(night) : WnStyle.runColour(first.route.color, night: night))
                let s = tagSize(name, sub)
                let l = Float(p.x) + 26, t = Float(p.y) - 18
                boxes += [l, t, l + Float(s.width), t + Float(s.height)]
            }
            if let item = lines.d.item(sel) {
                for t in WnRules.tags(lines.d, item) {
                    guard let m = lines.tagLines[t.id] else { continue }
                    let xy = m.flatMap { [Float($0.x), Float($0.y)] }
                    if let mid = WnRules.along(xy, 0.5), let p = scr((Double(mid.0), Double(mid.1))) {
                        f.snowpark = p
                        let s = tagSize(S.appWnSnowparkTag, nil)
                        let l = Float(p.x) + 26, tp = Float(p.y) - 18
                        boxes += [l, tp, l + Float(s.width), tp + Float(s.height)]
                    }
                }
            }
        }
        // the marks: candidates at the spec's slides along each mark line; stations of the mark lifts and the tags' boxes block
        guard WhatsNew.allows("mark") else { return f }
        // round 4: the picture's own names (the peaks, the village) and the chosen run's sign, and the other layers' pills and pins
        boxes += WnBlockers.quads
        if let pic = stage as? PictureStageModel {
            let t = pic.texts()
            if t.nameAlpha > 0.05 {
                for n in t.names {
                    let w = max(StageLabelFont.width(n.text, size: 11.5 * t.fit, weight: 700), n.sub.map { StageLabelFont.width($0, size: 10.5 * t.fit, weight: 400) } ?? 0)
                    let h = StageLabelFont.line(11.5 * t.fit) + (n.sub != nil ? StageLabelFont.line(10.5 * t.fit) : 0)
                    boxes += [Float(n.x - w / 2), Float(n.y - h / 2), Float(n.x + w / 2), Float(n.y + h / 2)]
                }
            }
            if let sg = t.sign, t.signAlpha > 0.05 {
                // the sign is 24 high on a 12 stem above its point (StageSignLayer)
                let w = (StageLabelFont.width(sg.text, size: 12, weight: 700) * 1.04).rounded(.up) + 16
                let l = StageSignRules.left(x: sg.x, w: w, width: t.width)
                boxes += [Float(l), Float(sg.y - 36), Float(l + w), Float(sg.y)]
            }
        }
        var cands: [[(Float, Float)?]] = []
        var stations: [Float] = []
        var sel = -1
        for (i, ml) in lines.marks.enumerated() {
            if ml.item == selected && sel < 0 { sel = i }
            guard shows(stage, kobi: ml.kobi) else { cands.append([]); continue }
            if ml.station, let a = ml.m.first, let b = ml.m.last {
                for e in [a, b] { if let s = stage.toScreen(x: e.x, y: e.y, up: 0) { stations += [Float(s.x), Float(s.y)] } }
            }
            let xy = ml.m.flatMap { [Float($0.x), Float($0.y)] }
            // tour parity 2 (MTA final compare: no star on the iPhone's Kobi 3 stop): a short line on the screen had every slide under
            // its own tag; the selected item also tries further along its line, after the usual slides (same mark whenever they fit)
            let slides = ml.item == selected ? WnStyle.markSlides + [0.8, 0.2, 0.85, 0.15, 0.9, 0.1] : WnStyle.markSlides
            cands.append(slides.map { fr -> (Float, Float)? in
                guard let a = WnRules.along(xy, fr), let s = scr((Double(a.0), Double(a.1))),
                      Double(s.x) > 30, Double(s.x) < screenW - 30, Double(s.y) < freeBottom else { return nil }
                return (Float(s.x), Float(s.y))
            })
        }
        // with a card or a shelf card on a new item only that mark shows; elsewhere every mark shows
        let selIdx = selected == nil ? -1 : sel
        if selected != nil && sel < 0 { return f }
        let capHalfW = Float((8 + Double(WnStyle.markStar) + 4 + 8 + StageLabelFont.width(S.appWnMark, size: Double(WnStyle.markCapsuleText), weight: 700)) / 2)
        let placed = WnRules.place(cands, stations: stations, station: WnStyle.markStation, merge: WnStyle.markMerge, selected: selIdx,
                                   boxes: boxes, margin: WnStyle.markMargin, half: WnStyle.markDisc / 2, capHalfW: capHalfW,
                                   capHalfH: WnStyle.markCapsuleH / 2, near: f.near)
        f.marks = placed.map { ($0, lines.marks[$0.route]) }
        return f
    }

    private func draw(_ f: Frame, into ctx: inout GraphicsContext, night: Bool) {
        let k = f.scale
        if !f.snow.isEmpty { drawSnow(&ctx, f, night: night) }
        if !f.lit.isEmpty, f.lamps > 0 { drawLamps(&ctx, f.lit, a: f.lamps, k: k) }
        for (l, runs) in f.paths {
            var path = Path()
            // round 5 draw-in: the path runs in drawing order (a run from the top, a cable from the bottom), trimmed to the stop's progress
            let ordered = l.drawReversed ? runs.reversed().map { Array($0.reversed()) } : runs
            for r in ordered where !r.isEmpty { path.move(to: r[0]); for p in r.dropFirst() { path.addLine(to: p) } }
            let rv = f.reveal[l.item]
            if let rv { if rv.line <= 0.001 { continue }; if rv.line < 0.999 { path = path.trimmedPath(from: 0, to: CGFloat(rv.line)) } }
            let chosen = l.item == selected
            let a = lit == nil || lit!.contains(l.item) || chosen ? 1.0 : Double(WnStyle.quietA)
            if l.isLift { drawCable(&ctx, path, runs, l, f.picture, night, a, k, stations: rv?.stations ?? 1) }
            else { drawRun(&ctx, path, l, f.picture, chosen, night, a, chosen && f.near ? k * Double(WnStyle.runSelNear) : k) }
        }
    }

    /// The night stop (WN5): the newly lit slope's lamp halo, warm core and lamp dots (the approved lit look), fading in.
    private func drawLamps(_ ctx: inout GraphicsContext, _ lines: [[CGPoint]], a: Double, k: Double) {
        // as Android's `drawLamps` (Pini 15.12: the iPhone glow was a thin bright line): a wide soft halo in two strokes (22 % at
        // 1.6 times, 55 % at 14 pt), the warm core, and lamp dots 18 pt apart along the line on the screen
        var path = Path()
        for l in lines { path.move(to: l[0]); for p in l.dropFirst() { path.addLine(to: p) } }
        let halo = 14 * k
        ctx.stroke(path, with: .color(wnColor(0xFFFFC96B, 0.22 * a)), style: StrokeStyle(lineWidth: CGFloat(halo * 1.6), lineCap: .round, lineJoin: .round))
        ctx.stroke(path, with: .color(wnColor(0xFFFFC96B, 0.55 * a)), style: StrokeStyle(lineWidth: CGFloat(halo), lineCap: .round, lineJoin: .round))
        ctx.stroke(path, with: .color(wnColor(0xFFFFD98A, a)), style: StrokeStyle(lineWidth: CGFloat(3.2 * k), lineCap: .round, lineJoin: .round))
        let step = 18.0
        for l in lines where l.count >= 2 {
            var next = step / 2, run = 0.0
            for i in 1..<l.count {
                let a0 = l[i - 1], b = l[i]
                let seg = hypot(Double(b.x - a0.x), Double(b.y - a0.y))
                while seg > 0 && next <= run + seg {
                    let t = (next - run) / seg
                    let p = CGPoint(x: Double(a0.x) + Double(b.x - a0.x) * t, y: Double(a0.y) + Double(b.y - a0.y) * t)
                    ctx.fill(Path(ellipseIn: CGRect(x: p.x - 2.2, y: p.y - 2.2, width: 4.4, height: 4.4)), with: .color(wnColor(0xFFFFF4D6, a)))
                    next += step
                }
                run += seg
            }
        }
    }

    /// The snow stop (WN6, C-6): an ice band rises from each run's bottom to its top, then a soft white glint runs down it.
    private func drawSnow(_ ctx: inout GraphicsContext, _ f: Frame, night: Bool) {
        var band = ctx
        band.addFilter(.blur(radius: 2.5))
        let ice = wnColor(night ? 0xFF9FD8FF : 0xFFD8F1FF)
        for s in f.snow where s.rise > 0.001 {
            var p = Path(); p.move(to: s.runs[0]); for q in s.runs.dropFirst() { p.addLine(to: q) }
            band.stroke(p.trimmedPath(from: CGFloat(1 - s.rise), to: 1), with: .color(ice), style: StrokeStyle(lineWidth: 15, lineCap: .round, lineJoin: .round))
        }
        guard let gl = f.glint else { return }
        var shine = ctx
        shine.addFilter(.blur(radius: 1.6))
        for s in f.snow {
            var p = Path(); p.move(to: s.runs[0]); for q in s.runs.dropFirst() { p.addLine(to: q) }
            for off in [0.0, 0.5] {
                let c = (gl + off).truncatingRemainder(dividingBy: 1)
                shine.stroke(p.trimmedPath(from: CGFloat(max(c - 0.06, 0)), to: CGFloat(c)), with: .color(.white.opacity(0.9)), style: StrokeStyle(lineWidth: 9, lineCap: .round))
            }
        }
    }

    /// a run: the same path three times, casing, the difficulty colour, a thin core in the casing colour (round 4)
    private func drawRun(_ ctx: inout GraphicsContext, _ path: Path, _ l: WnLine, _ picture: Bool, _ chosen: Bool, _ night: Bool, _ a: Double, _ k: Double) {
        let cw = chosen ? WnStyle.runSelCasing : picture ? WnStyle.runPicCasing : WnStyle.runLiveCasing
        let kw = chosen ? WnStyle.runSelColour : picture ? WnStyle.runPicColour : WnStyle.runLiveColour
        let core = chosen ? WnStyle.runSelCore : picture ? WnStyle.runPicCore : WnStyle.runLiveCore
        func st(_ w: Float) -> StrokeStyle { StrokeStyle(lineWidth: CGFloat(Double(w) * k), lineCap: .round, lineJoin: .round) }
        ctx.stroke(path, with: .color(wnColor(WnStyle.casing(night), Double(WnStyle.casingA(picture: picture, night: night)) * a)), style: st(cw))
        ctx.stroke(path, with: .color(wnColor(WnStyle.runColour(l.route.color, night: night), a)), style: st(kw))
        ctx.stroke(path, with: .color(wnColor(WnStyle.casing(night), a)), style: st(core))
    }

    /// a lift: the hollow cable (wire, core), tower ticks on the picture (none on the carpet), the two stations
    private func drawCable(_ ctx: inout GraphicsContext, _ path: Path, _ runs: [[CGPoint]], _ l: WnLine, _ picture: Bool, _ night: Bool, _ a0: Double, _ k: Double, stations: Double = 1) {
        let a = a0 * (picture ? 1 : Double(WnStyle.liftLiveA))
        let wire = wnColor(WnStyle.wire(night), a), core = wnColor(WnStyle.core(night), a)
        func st(_ w: Float) -> StrokeStyle { StrokeStyle(lineWidth: CGFloat(Double(w) * k), lineCap: .round, lineJoin: .round) }
        ctx.stroke(path, with: .color(wire), style: st(picture ? WnStyle.liftPicWire : WnStyle.liftLiveWire))
        ctx.stroke(path, with: .color(core), style: st(picture ? WnStyle.liftPicCore : WnStyle.liftLiveCore))
        // both ends must be on the screen (a cable cut by the top edge has no stations to draw); in the tour they fade in after the cable
        guard stations > 0.001, runs.count == 1, let r = runs.first, r.count == l.m.count, let p0 = r.first, let p1 = r.last else { return }
        if picture && !l.carpet {
            let h = CGFloat(WnStyle.tickH), b = CGFloat(WnStyle.tickBar) / 2
            var tick = Path()
            var fr = WnStyle.tickEvery
            while fr < 1 - 1e-3 {
                let tx = p0.x + (p1.x - p0.x) * CGFloat(fr), ty = p0.y + (p1.y - p0.y) * CGFloat(fr)
                tick.move(to: CGPoint(x: tx, y: ty)); tick.addLine(to: CGPoint(x: tx, y: ty + h))
                tick.move(to: CGPoint(x: tx - b, y: ty)); tick.addLine(to: CGPoint(x: tx + b, y: ty))
                fr += WnStyle.tickEvery
            }
            ctx.stroke(tick, with: .color(wnColor(WnStyle.wire(night), a * stations)), lineWidth: CGFloat(WnStyle.tickW))
        }
        let sw = CGFloat(WnStyle.stationW), sh = CGFloat(WnStyle.stationH), rr = CGFloat(WnStyle.stationR)
        for p in [p0, p1] { ctx.fill(Path(roundedRect: CGRect(x: p.x - sw / 2, y: p.y - sh / 2, width: sw, height: sh), cornerRadius: rr), with: .color(wnColor(WnStyle.wire(night), a * stations))) }
    }
}

// MARK: the mark's one look (map, shelf, card, menu)

/// The four-point star (`WnStyle.star`).
struct WnStarShape: Shape {
    func path(in r: CGRect) -> Path {
        let pts = WnStyle.star(cx: Float(r.midX), cy: Float(r.midY), r: Float(min(r.width, r.height) / 2))
        var p = Path()
        p.move(to: CGPoint(x: CGFloat(pts[0].0), y: CGFloat(pts[0].1)))
        for q in pts.dropFirst() { p.addLine(to: CGPoint(x: CGFloat(q.0), y: CGFloat(q.1))) }
        p.closeSubpath()
        return p
    }
}

/// The far mark: a casing-colour disc (16) with the accent star (10) and a 1 pt hairline.
struct WnDisc: View {
    let night: Bool
    var body: some View {
        let d = CGFloat(WnStyle.markDisc)
        ZStack {
            Circle().fill(wnColor(WnStyle.casing(night)))
            Circle().strokeBorder(wnColor(WnStyle.line(night)), lineWidth: CGFloat(WnStyle.markHairline))
            WnStarShape().fill(wnColor(WnStyle.accent(night))).frame(width: CGFloat(WnStyle.markStar), height: CGFloat(WnStyle.markStar))
        }
        .frame(width: d, height: d)
    }
}

/// The capsule: 22 high, radius 11, accent fill, the star and the word (app.wn_mark) in `onacc`; on the map `ring` adds the 2 pt
/// casing ring; in a sheet or card it is left out.
struct WnCapsule: View {
    let night: Bool
    var ring = true
    var body: some View {
        let on = wnColor(WnStyle.onAccent(night))
        HStack(spacing: 4) {
            WnStarShape().fill(on).frame(width: CGFloat(WnStyle.markStar), height: CGFloat(WnStyle.markStar))
            StageLabelFont.text(S.appWnMark, size: Double(WnStyle.markCapsuleText), weight: 700).foregroundStyle(on).lineLimit(1).fixedSize()
        }
        .padding(.horizontal, 8)
        .frame(height: CGFloat(WnStyle.markCapsuleH))
        .background(Capsule().fill(wnColor(WnStyle.accent(night))))
        .overlay { if ring { Capsule().strokeBorder(wnColor(WnStyle.casing(night)), lineWidth: CGFloat(WnStyle.markCapsuleRing)) } }
        .environment(\.layoutDirection, Strings.shared.lang.rtl ? .rightToLeft : .leftToRight)
    }
}

/// The chosen route's map tag: a plate in the run's colour with a white edge, the name, and `sub` under it.
struct WnTag: View {
    let name: String
    let sub: String?
    let plate: UInt32
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            StageLabelFont.text(name, size: Double(WnStyle.tagName), weight: 700).foregroundStyle(.white).lineLimit(1)
            if let sub { StageLabelFont.text(sub, size: Double(WnStyle.tagSub), weight: 400).foregroundStyle(.white.opacity(0.9)).lineLimit(1) }
        }
        .padding(.horizontal, 8).padding(.vertical, 3)
        .background(RoundedRectangle(cornerRadius: CGFloat(WnStyle.tagR)).fill(wnColor(plate)))
        .overlay(RoundedRectangle(cornerRadius: CGFloat(WnStyle.tagR)).stroke(.white, lineWidth: 1.5))
    }
}

/// Bring an item to the screen between `top` and `bottom` (screen points from the top and the bottom edge), with the existing
/// Stage calls only (Android's `WnFrame`): a Kobi-face item moves the way the Kobi run does (`showRun` turns to the Kobi side or the
/// picture hands over to the live model); night and snow light their pistes (`showKeys` on the picture; the live model, which has no
/// `showKeys`, frames their points); any other item frames its route's points.
///
/// C-1 (Pini, 14.12.2026: the camera stayed on the Kobi side when the shelf went from Kobi 3 to the new lifts): the old code framed a
/// front item from wherever the camera was (the live model kept the Kobi side's heading) and its one retry waited a fixed 650 ms. Now a
/// front item on the Kobi side first turns back and *waits for the turn to settle* (the stage's own view stops changing), every wait
/// belongs to one request and a newer request (the shelf moved on) drops it, and `show` returns when the camera has settled, so the
/// tour starts its draw-in on a still camera.
@MainActor enum WnFrame {
    /// the newest request; an older one stops at its next wait
    private static var gen = 0

    /// Starts a move and forgets it (the shelf's middle card, the card).
    static func start(_ stage: MountainStage, _ d: WhatsNew.Data, _ itemId: String, top: Double, bottom: Double, refs: [CGPoint] = [], lift: String? = nil) {
        Task { @MainActor in _ = await show(stage, d, itemId, top: top, bottom: bottom, refs: refs, lift: lift) }
    }

    /// Cancels any move in flight (the shelf closed, a touch).
    static func cancel() { gen += 1 }

    /// The move, awaited: true when the camera settled on the item and no newer request came. `refs`: the metres of the item's
    /// pistes (night and snow) for the live model; `lift`: the lift to choose (the night stop's New Goodaura lift).
    @discardableResult
    static func show(_ stage: MountainStage, _ d: WhatsNew.Data, _ itemId: String, top: Double, bottom: Double,
                     refs: [CGPoint] = [], lift: String? = nil,
                     stageNow: (() -> MountainStage?)? = nil, handedOver: () -> Bool = { false }) async -> Bool {
        gen += 1
        let my = gen
        guard let item = d.item(itemId) else { return false }
        if item.side == "kobi" {
            // I-W7 (Pini's 7:55 frame, run 49483198235 `wn-tour-6`): the live model's `showRun` frames the Kobi run from the front
            // heading, so the Kobi valley was seen at a grazing angle (the zigzag) until a late fallback turned it. On the live model
            // the stop now turns to the Kobi face first (the existing `toKobi`), waits for the turn, then frames Kobi 3's own points.
            if let live = stage as? LiveStageModel { return await kobiOnLive(live, d, item, top: top, bottom: bottom, my) }
            stage.showRun(WnRules.kobiRun, top: top, bottom: bottom, shift: 0)
            // I-W4: the picture has no Kobi face and hands the run to the live model (L-2): wait for the live model (its terrain
            // loads), then turn and frame there the same way
            if stage is PictureStageModel, handedOver(), let now = stageNow {
                let t0 = Date()
                var live: LiveStageModel?
                while Date().timeIntervalSince(t0) < 6 {
                    guard my == gen else { return false }
                    if let l = now() as? LiveStageModel, l.drawn { live = l; break }
                    try? await Task.sleep(for: .milliseconds(50))
                }
                guard let live else { return my == gen }
                // let the hand-over's own move start, then take over from it
                try? await Task.sleep(for: .milliseconds(200))
                guard my == gen else { return false }
                return await kobiOnLive(live, d, item, top: top, bottom: bottom, my)
            }
            return await settle(stage, my, until: { stage is PictureStageModel || stage.onKobiSide() }, limit: kobiLimit)
        }
        // I-W4: the picture draws a chosen run's close-up (its own zoom), which ignores the framing below: the shelf's first card left
        // one chosen, so the carpet, the T-bars and the snow kept the cover's view (WN-FRAME identical at every zoom). Picture only.
        await clearChosen(stage)
        guard my == gen else { return false }
        // a front item seen from the Kobi side: turn back first, and wait for the turn itself
        if stage.onKobiSide() {
            stage.backToFront()
            guard await settle(stage, my, until: { !stage.onKobiSide() }) else { return false }
        }
        if item.kind == .night || item.kind == .snow {
            // tour parity 2: Android frames the snow stop by its runs' box padded 260 m a side (`showKeys` into `frameIn`), not by
            // `framePoints` (which pads only up to 260): the box's corners grown by 260 give the live model the same box
            var refs = refs
            if item.kind == .snow, !(stage is PictureStageModel), refs.count >= 2 {
                let xs = refs.map { Double($0.x) }, zs = refs.map { Double($0.y) }
                let x0 = xs.min()! - 260, x1 = xs.max()! + 260, z0 = zs.min()! - 260, z1 = zs.max()! + 260
                refs += [CGPoint(x: x0, y: z0), CGPoint(x: x1, y: z1)]
            }
            if stage is PictureStageModel, !item.refs.isEmpty, d.litLines(of: item) == nil { stage.showKeys(Set(item.refs), top: top, bottom: bottom, shift: 0) }
            else if refs.count >= 2 { _ = stage.framePoints(refs, top: top, bottom: bottom, zoomFloor: floorFor(stage)) }
            stage.chooseLift(lift)
            guard await settle(stage, my) else { return false }
            // I-W6: the snow stop's wide box (Soliko 1 runs down to the village) sat off the band on the live model
            if item.kind == .snow, refs.count >= 2 { return await recentre(stage, refs, top: top, bottom: bottom, my) }
            return my == gen
        }
        guard WhatsNew.allows("frame") else { return await settle(stage, my) }
        let pts = points(d, item)
        guard pts.count >= 2 else { return await settle(stage, my) }
        // tour parity 2: Android's long route rule (`LONG_M`, `LONG_TOP`): a route whose box is over 1.5 km a side (Tatra 3) climbs
        // away from the camera, so its band's top edge is 9 % of the screen lower (live model; the picture fallback is left as proven)
        var top = top
        if !(stage is PictureStageModel) {
            let xs = pts.map { Double($0.x) }, zs = pts.map { Double($0.y) }
            if max(xs.max()! - xs.min()!, zs.max()! - zs.min()!) > 1500 { top += 0.09 * Double(UIScreen.main.bounds.height) }
        }
        if !stage.framePoints(pts, top: top, bottom: bottom, zoomFloor: floorFor(stage)) {
            // the stage cannot frame them from where it is: back to the front, wait for it, try once more
            stage.backToFront()
            guard await settle(stage, my) else { return false }
            _ = stage.framePoints(pts, top: top, bottom: bottom, zoomFloor: floorFor(stage))
        }
        return await settle(stage, my)
    }

    /// A Kobi-face item on the live model: the turn to the Kobi face (when not there), awaited, then the item's own points framed
    /// from there (the C-1 framing the front items get), awaited.
    private static func kobiOnLive(_ live: LiveStageModel, _ d: WhatsNew.Data, _ item: WhatsNew.Item, top: Double, bottom: Double, _ my: Int) async -> Bool {
        // the tour lights only Kobi 3, never the real Kobi run (Pini 15.12: the iPhone also drew Kobi with its tag)
        if live.chosen != nil { live.choose(nil) }
        if !live.onKobiSide() {
            live.toKobi()
            guard await settle(live, my, until: { live.onKobiSide() }, limit: kobiLimit) else { return false }
        }
        let pts = points(d, item)
        guard pts.count >= 2, WhatsNew.allows("frame"), live.framePoints(pts, top: top, bottom: bottom, zoomFloor: floorFor(live)) else {
            return await settle(live, my)
        }
        return await settle(live, my)
    }

    /// The tour's cover and end: these points framed on the front (turning back first from the Kobi side), awaited.
    @discardableResult
    static func show(points pts: [CGPoint], _ stage: MountainStage, top: Double, bottom: Double) async -> Bool {
        gen += 1
        let my = gen
        await clearChosen(stage)
        guard my == gen else { return false }
        if stage.onKobiSide() {
            stage.backToFront()
            guard await settle(stage, my, until: { !stage.onKobiSide() }) else { return false }
        }
        guard pts.count >= 2 else { return await settle(stage, my) }
        if !stage.framePoints(pts, top: top, bottom: bottom, zoomFloor: floorFor(stage)) {
            stage.backToFront()
            guard await settle(stage, my) else { return false }
            _ = stage.framePoints(pts, top: top, bottom: bottom, zoomFloor: floorFor(stage))
        }
        guard await settle(stage, my) else { return false }
        // I-W6: the cover and the end sat off the band's middle on the live model (WN-FRAME cover FAIL)
        return await recentre(stage, pts, top: top, bottom: bottom, my)
    }

    /// I-W6, live model only: `framePoints` aims the box's middle at the band's middle, but on the tilted camera the near half of a
    /// wide box draws larger, so the drawn box sat off the band's middle (WN-FRAME cover FAIL). One correction after the settle: measure
    /// the drawn box, find the ground under its middle (a 2 by 2 step of `toScreen`, read only), and frame the same box again aimed there.
    /// Same calls as before, no new Stage call; the picture is left alone (its `frameBox` already frames in screen points).
    static func recentre(_ stage: MountainStage, _ pts: [CGPoint], top: Double, bottom: Double, _ my: Int) async -> Bool {
        guard !(stage is PictureStageModel), pts.count >= 2, my == gen else { return my == gen }
        let w = Double(UIScreen.main.bounds.width), h = Double(UIScreen.main.bounds.height)
        let bandH = h - bottom - top
        guard w > 1, bandH > 40 else { return my == gen }
        let scr = pts.compactMap { stage.toScreen(x: Double($0.x), y: Double($0.y), up: 0) }.filter { $0.x.isFinite && $0.y.isFinite }
        guard scr.count >= 2 else { return my == gen }
        let sx0 = scr.map { Double($0.x) }.min()!, sx1 = scr.map { Double($0.x) }.max()!
        let sy0 = scr.map { Double($0.y) }.min()!, sy1 = scr.map { Double($0.y) }.max()!
        let ex = (sx0 + sx1) / 2 - w / 2, ey = (sy0 + sy1) / 2 - (top + bandH / 2)
        guard abs(ex) / w > 0.04 || abs(ey) / bandH > 0.04 else { return my == gen }
        var x0 = Double.infinity, x1 = -Double.infinity, z0 = Double.infinity, z1 = -Double.infinity
        for p in pts { x0 = min(x0, Double(p.x)); x1 = max(x1, Double(p.x)); z0 = min(z0, Double(p.y)); z1 = max(z1, Double(p.y)) }
        let cx = (x0 + x1) / 2, cz = (z0 + z1) / 2, step = 100.0
        guard let s0 = stage.toScreen(x: cx, y: cz, up: 0), let sa = stage.toScreen(x: cx + step, y: cz, up: 0),
              let sb = stage.toScreen(x: cx, y: cz + step, up: 0) else { return my == gen }
        let a = Double(sa.x - s0.x) / step, c = Double(sa.y - s0.y) / step
        let b = Double(sb.x - s0.x) / step, d = Double(sb.y - s0.y) / step
        let det = a * d - b * c
        guard abs(det) > 1e-9 else { return my == gen }
        // the ground step that moves a point on the screen by the drawn box's offset, held within half the box's side
        var dx = (d * ex - b * ey) / det, dz = (-c * ex + a * ey) / det
        let cap = max(x1 - x0, z1 - z0, 520) / 2
        let len = (dx * dx + dz * dz).squareRoot()
        guard len.isFinite else { return my == gen }
        if len > cap { dx *= cap / len; dz *= cap / len }
        let moved = pts.map { CGPoint(x: Double($0.x) + dx, y: Double($0.y) + dz) }
        guard stage.framePoints(moved, top: top, bottom: bottom, zoomFloor: floorFor(stage)) else { return my == gen }
        let ok = await settle(stage, my)
        #if DEBUG
        print(String(format: "WN-RECENTRE off %+.2f %+.2f ground %+.0f %+.0f m", ex / w, ey / bandH, dx, dz))
        #endif
        return ok
    }

    /// The picture's chosen run steps aside first (its close-up would hide the framing), and the framing waits for its fade: the
    /// fade ends by setting the view home, which would undo a framing started during it. Picture only; nothing when none is chosen.
    private static func clearChosen(_ stage: MountainStage) async {
        guard let p = stage as? PictureStageModel, p.chosen != nil else { return }
        p.choose(nil)
        try? await Task.sleep(for: .milliseconds(Int(StageMoment.reducedMs) + 60))
    }

    /// The live model's floor is metres (a box never tighter than 400 m a side); the picture reads `zoomFloor` as a zoom (its
    /// `frameBox`), so 400 there pinned every framed stop and the cover to the picture's 2.6 limit (I-W4). Android's picture ignores it.
    static func floorFor(_ stage: MountainStage) -> Double { stage is PictureStageModel ? 1 : 400 }

    /// The metres of an item's drawn routes (a tag on an old line is not one of them).
    static func points(_ d: WhatsNew.Data, _ item: WhatsNew.Item) -> [CGPoint] {
        WnRules.drawnRoutes(d, item).flatMap { r in r.g.map { CGPoint(x: Geo.x($0[1]), y: Geo.y($0[0])) } }
    }

    /// Waits until the stage's view has stopped changing for two polls in a row (and `until` holds), at most 2.6 s; false when a
    /// newer request came meanwhile. The view is read through `viewNow()` (read only), so no new Stage call.
    /// the Kobi stop's limit: the hand-over and the turn (Android waits for its turn the same way)
    static let kobiLimit = 5.5
    private static func settle(_ stage: MountainStage, _ my: Int, until: () -> Bool = { true }, limit: Double = 2.6) async -> Bool {
        var last = ""
        var still = 0
        let t0 = Date()
        try? await Task.sleep(for: .milliseconds(60))
        while Date().timeIntervalSince(t0) < limit {
            guard my == gen else { return false }
            let now = String(describing: stage.viewNow())
            if now == last { still += 1 } else { still = 0; last = now }
            if still >= 2 && until() { return my == gen }
            try? await Task.sleep(for: .milliseconds(50))
        }
        return my == gen
    }
}
