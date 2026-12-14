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

    init(_ d: WhatsNew.Data, runs: RunsData) {
        self.d = d
        // the architect's gate (approx-routes-use.json): an approximate line is drawn, tapped, marked and framed, nothing else
        lines = WhatsNew.allows("draw") ? d.drawableRoutes().map { r in
            WnLine(route: r, item: d.itemForRoute(r.id)?.id ?? r.id, kobi: WnRules.onKobi(d, r.id),
                   m: r.g.map { (Geo.x($0[1]), Geo.y($0[0])) })
        } : []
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
    }

    private static let guardTop = Double(LiftFocus.topInset)

    var body: some View {
        let night = g.t.night
        TimelineView(.animation) { _ in
            let f = frame(night: night)
            ZStack(alignment: .topLeading) {
                Canvas { ctx, _ in draw(f, into: &ctx, night: night) }
                ForEach(Array(f.marks.enumerated()), id: \.offset) { _, mk in
                    Group {
                        if mk.0.capsule { WnCapsule(night: night, ring: true) } else { WnDisc(night: night) }
                    }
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

    private func frame(night: Bool) -> Frame {
        var f = Frame()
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
                f.tag = (p, first.route.name, sub, first.isLift ? WnStyle.wire(night) : WnStyle.runColour(first.route.color, night: night))
                let s = tagSize(first.route.name, sub)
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
            cands.append(WnStyle.markSlides.map { fr -> (Float, Float)? in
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
        for (l, runs) in f.paths {
            var path = Path()
            for r in runs where !r.isEmpty { path.move(to: r[0]); for p in r.dropFirst() { path.addLine(to: p) } }
            let chosen = l.item == selected
            let a = lit == nil || lit!.contains(l.item) || chosen ? 1.0 : Double(WnStyle.quietA)
            if l.isLift { drawCable(&ctx, path, runs, l, f.picture, night, a, k) }
            else { drawRun(&ctx, path, l, f.picture, chosen, night, a, chosen && f.near ? k * Double(WnStyle.runSelNear) : k) }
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
    private func drawCable(_ ctx: inout GraphicsContext, _ path: Path, _ runs: [[CGPoint]], _ l: WnLine, _ picture: Bool, _ night: Bool, _ a0: Double, _ k: Double) {
        let a = a0 * (picture ? 1 : Double(WnStyle.liftLiveA))
        let wire = wnColor(WnStyle.wire(night), a), core = wnColor(WnStyle.core(night), a)
        func st(_ w: Float) -> StrokeStyle { StrokeStyle(lineWidth: CGFloat(Double(w) * k), lineCap: .round, lineJoin: .round) }
        ctx.stroke(path, with: .color(wire), style: st(picture ? WnStyle.liftPicWire : WnStyle.liftLiveWire))
        ctx.stroke(path, with: .color(core), style: st(picture ? WnStyle.liftPicCore : WnStyle.liftLiveCore))
        // both ends must be on the screen (a cable cut by the top edge has no stations to draw)
        guard runs.count == 1, let r = runs.first, r.count == l.m.count, let p0 = r.first, let p1 = r.last else { return }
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
            ctx.stroke(tick, with: .color(wire), lineWidth: CGFloat(WnStyle.tickW))
        }
        let sw = CGFloat(WnStyle.stationW), sh = CGFloat(WnStyle.stationH), rr = CGFloat(WnStyle.stationR)
        for p in [p0, p1] { ctx.fill(Path(roundedRect: CGRect(x: p.x - sw / 2, y: p.y - sh / 2, width: sw, height: sh), cornerRadius: rr), with: .color(wire)) }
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
/// picture hands over to the live model); night and snow light their pistes (`showKeys`); any other item frames its route's points
/// (`framePoints`), back to the front first when the stage cannot frame them from where it is.
@MainActor enum WnFrame {
    static func show(_ stage: MountainStage, _ d: WhatsNew.Data, _ itemId: String, top: Double, bottom: Double) {
        guard let item = d.item(itemId) else { return }
        if item.side == "kobi" { stage.showRun(WnRules.kobiRun, top: top, bottom: bottom, shift: 0); return }
        if item.kind == .night || item.kind == .snow {
            if !item.refs.isEmpty { stage.showKeys(Set(item.refs), top: top, bottom: bottom, shift: 0) }
            return
        }
        guard WhatsNew.allows("frame"), let item = d.item(itemId) else { return }
        let pts = WnRules.drawnRoutes(d, item).flatMap { r in r.g.map { CGPoint(x: Geo.x($0[1]), y: Geo.y($0[0])) } }
        guard pts.count >= 2 else { return }
        if !stage.framePoints(pts, top: top, bottom: bottom, zoomFloor: 400) {
            stage.backToFront()
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(650))
                _ = stage.framePoints(pts, top: top, bottom: bottom, zoomFloor: 400)
            }
        }
    }
}
