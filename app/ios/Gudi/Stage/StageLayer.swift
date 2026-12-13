import SwiftUI
import GudiData
import GudiDomain

/// One step of the small real things, ready to draw (rivers, roads, buildings, the village lights, a building's shadow).
struct StageOp {
    let k: String
    let path: Path?
    let fill: StagePalette.RGB?, stroke: StagePalette.RGB?
    let w: Double, o: Double
    let i: Int
    let x: Double, y: Double, r: Double
}

/// A lift ready to draw: cable, its ground shadow line, towers, cabins and stations in the view's points.
struct StageLift {
    let wire: Path, ground: Path
    let towers: [[Double]], cabins: [[Double]], stations: [[Double]]
    let gondola: Bool
}

/// Everything one view (the far picture or the close-up) draws over its picture, built once, never per frame.
struct StageLayerData {
    var runs: [StageRun] = []
    var lifts: [StageLift] = []
    var details: [String: [StageOp]] = [:]
    var bshadow: [String: [Path]] = [:]
    var shadow: [String: CGPoint] = [:]
    /// The view's scale in points per metre, and the widths' own factors (the close-up's `zf_runs`, `zf_lifts`).
    var s = StageMoment.farS, zfRuns = 1.0, zfLifts = 1.0
}

enum StageLayerBuild {
    static func rgb(_ h: String?) -> StagePalette.RGB? { h.flatMap { $0.hasPrefix("#") ? UInt32($0.dropFirst(), radix: 16) : nil }.map(StagePalette.RGB.init(hex:)) }

    static func path(_ lines: [[Double]], _ t: CGAffineTransform = .identity, close: Bool = false) -> Path {
        var p = Path()
        for l in lines where l.count >= 4 {
            p.move(to: CGPoint(x: l[0], y: l[1]))
            var i = 2
            while i + 1 < l.count { p.addLine(to: CGPoint(x: l[i], y: l[i + 1])); i += 2 }
            if close { p.closeSubpath() }
        }
        return t.isIdentity ? p : p.applying(t)
    }

    static func ops(_ src: [String: [PeakContract.Op]], _ t: CGAffineTransform = .identity) -> [String: [StageOp]] {
        src.mapValues { list in list.map { (o: PeakContract.Op) -> StageOp in
            let p: Path? = o.p.count >= 4 ? path([o.p], t, close: o.k == "p") : nil
            let s = t.a
            return StageOp(k: o.k, path: p, fill: rgb(o.fill), stroke: rgb(o.stroke), w: o.w, o: o.o, i: o.i,
                           x: o.x * t.a + t.tx, y: o.y * t.d + t.ty, r: o.r * s)
        } }
    }

    static func shadows(_ s: PeakContract.Shadows, _ t: CGAffineTransform = .identity) -> (bs: [String: [Path]], sh: [String: CGPoint]) {
        (s.bshadow.mapValues { $0.map { path([$0], t, close: true) } },
         s.shadow.compactMapValues { $0.count >= 2 ? CGPoint(x: $0[0], y: $0[1]) : nil })
    }

    /// The far picture's layer.
    static func far(_ v: PeakContract.View, runs: [StageRun], gondolas: Set<String>) -> StageLayerData {
        var d = StageLayerData()
        d.runs = runs
        d.lifts = v.lifts.map { l in StageLift(wire: path(l.wire), ground: path(l.ground), towers: l.towers, cabins: l.cabins, stations: l.stations, gondola: gondolas.contains(l.name)) }
        d.details = ops(v.details)
        let s = shadows(v.shadows); d.bshadow = s.bs; d.shadow = s.sh
        return d
    }

    /// The close-up's layer: the far lines moved by `from_hero`, its own towers, cabins, stations, details and shadows.
    static func near(_ v: PeakContract.View, runs: [StageRun], gondolas: Set<String>) -> StageLayerData? {
        guard let z = v.zoom else { return nil }
        let t = CGAffineTransform(a: z.k, b: 0, c: 0, d: z.k, tx: z.tx, ty: z.ty)
        var d = StageLayerData()
        d.s = StageMoment.nearS; d.zfRuns = StageMoment.nearRuns; d.zfLifts = StageMoment.nearLifts
        d.runs = runs.map { StageRun(key: $0.key, color: $0.color, named: $0.named, dashed: $0.dashed, lit: $0.lit, path: $0.path.applying(t)) }
        d.lifts = v.lifts.map { l in
            let e = z.lifts[l.name]
            return StageLift(wire: path(l.wire, t), ground: path(l.ground, t), towers: e?.towers ?? [], cabins: e?.cabins ?? [], stations: e?.stations ?? [], gondola: gondolas.contains(l.name))
        }
        d.details = ops(z.details)
        let s = shadows(z.shadows); d.bshadow = s.bs; d.shadow = s.sh
        return d
    }

    static func path(_ lines: [[(x: Double, y: Double)]]) -> Path {
        var p = Path()
        for l in lines where l.count >= 2 {
            p.move(to: CGPoint(x: l[0].x, y: l[0].y))
            for q in l.dropFirst() { p.addLine(to: CGPoint(x: q.x, y: q.y)) }
        }
        return p
    }
}

/// What a layer needs besides its data to be drawn at one moment.
struct StageLayerInput {
    var a = 1.0                 // the layer's own opacity (the far one fades out as the close-up comes in)
    var night = false
    var light = "noon"
    var pal: StagePalette.Colors
    var pw = 1.0                // a pinch's multiplier on small things (z^-0.38)
    var wf = 1.0                // the far picture's line growth while it grows into the close-up
    var dm = 0.0                // the shade over the rest of the mountain
    var lit = 0.0               // the chosen run's light
    var ms = 0.0
    var key: String?
    var marks: RunMarks?
    var closeUp = false
    var slope: [StagePalette.RGB]
    // a chosen lift (L-3): its index in `lifts`, how far it is in, its stations (bottom, top) and one screen point in layer units
    var lift: Int?
    var liftOn = 0.0
    var liftEnds: [CGPoint] = []
    var px = 1.0
}

enum StageLayerDrawer {
    private nonisolated static func color(_ c: StagePalette.RGB, _ a: Double = 1) -> Color { Color(.sRGB, red: c.r, green: c.g, blue: c.b, opacity: a) }
    private nonisolated static func st(_ w: Double, dash: [CGFloat] = []) -> StrokeStyle { StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round, dash: dash) }
    private nonisolated static func dots(_ zf: Double) -> [CGFloat] { [CGFloat(StagePalette.dots.on * zf), CGFloat(StagePalette.dots.off * zf)] }
    private nonisolated static func rgbHex(_ h: UInt32) -> StagePalette.RGB { StagePalette.RGB(hex: h) }

    /// The layer of one view in its own points: `c` is already moved and scaled to the view's place.
    nonisolated static func draw(_ c: GraphicsContext, d: StageLayerData, i: StageLayerInput) {
        let a = i.a
        guard a > 0 else { return }
        let pal = i.pal
        let zr = d.zfRuns * i.wf, zl = d.zfLifts * i.wf
        let sh = i.night ? nil : d.shadow[i.light]
        // L-3: with a chosen lift every run and lift goes quiet (`LiftFocus.quiet`), the lift is drawn last at full strength
        let rest = i.lift == nil ? 1 : LiftFocus.rest(on: i.liftOn)
        let normal = a * (1 - i.dm) * rest
        // 2. the small real things
        let bsh = d.bshadow[i.light]
        for op in d.details[i.night ? "night" : "day"] ?? [] {
            switch op.k {
            case "l":
                if let p = op.path { c.stroke(p, with: .color(color(op.stroke ?? rgbHex(0x808080), op.o * a)), style: st(op.w * i.pw)) }
            case "p":
                if let p = op.path {
                    if let f = op.fill { c.fill(p, with: .color(color(f, op.o * a))) }
                    if let s = op.stroke, op.w > 0 { c.stroke(p, with: .color(color(s, op.o * a)), style: st(op.w * i.pw)) }
                }
            case "c":
                let r = op.r * i.pw
                c.fill(Path(ellipseIn: CGRect(x: op.x - r, y: op.y - r, width: 2 * r, height: 2 * r)), with: .color(color(op.fill ?? rgbHex(0xFFFFFF), op.o * a)))
            case "sh":
                if let b = bsh, b.indices.contains(op.i) { c.fill(b[op.i], with: .color(color(op.fill ?? pal.shadow, op.o * a))) }
            default: break
            }
        }
        // 3. the runs: a lit run's glow at night, the cases, the lines
        if normal > 0 {
            if i.night { for r in d.runs where r.lit {
                c.stroke(r.path, with: .color(color(StagePalette.glowWide.color, StagePalette.glowWide.opacity * normal)), style: st(StagePalette.glowWide.width * i.pw))
                c.stroke(r.path, with: .color(color(StagePalette.glowNarrow.color, StagePalette.glowNarrow.opacity * normal)), style: st(StagePalette.glowNarrow.width * i.pw))
            } }
            for r in d.runs where r.named && !r.dashed { c.stroke(r.path, with: .color(color(pal.casing, StagePalette.caseOpacity * normal)), style: st(StagePalette.caseWidth(zr: zr))) }
            for r in d.runs {
                c.stroke(r.path, with: .color(color(pal.run(r.color), normal)), style: st(StagePalette.lineWidth(named: r.named, zr: zr), dash: r.dashed ? dots(zr) : []))
            }
        }
        if i.dm > 0 {
            // the shade over everything but a soft corridor around the chosen run
            let toCorridor = min(max((i.ms - StageMoment.revealMs) / StageMoment.settleMs, 0), 1)
            let veil = i.night ? rgbHex(0x020612) : rgbHex(0x364E80)
            if toCorridor < 1 {
                c.fill(Path(CGRect(x: -20000, y: -20000, width: 40000, height: 40000)), with: .color(color(veil, StageMoment.veilAlpha * a * i.dm * (1 - toCorridor))))
            }
            if let m = i.marks, toCorridor > 0 {
                let alpha = (i.night ? StageMoment.corridorAlphaNight : StageMoment.corridorAlphaDay) * a * i.dm * toCorridor
                c.drawLayer { l in
                    l.fill(Path(CGRect(x: -20000, y: -20000, width: 40000, height: 40000)), with: .color(color(veil, alpha)))
                    var h = l
                    h.blendMode = .destinationOut
                    h.addFilter(.blur(radius: d.s * StageMoment.corridorBlurM * 0.5))
                    for g in m.segs { h.stroke(StageLayerBuild.path(g.lines()), with: .color(.black), style: st(d.s * StageMoment.corridorWidthM)) }
                }
            }
            for r in d.runs where r.key != i.key {
                c.stroke(r.path, with: .color(color(pal.run(r.color), a * i.dm * (r.named ? StageMoment.ghostNamed : StageMoment.ghostUnnamed))), style: st(1.5 * zr, dash: r.dashed ? dots(zr) : []))
            }
        }
        // 4. the lifts (dimmed with a chosen run: no cabins, no cabin shadows)
        let la = a * (1 - StageMoment.liftDim * i.dm) * rest
        for l in d.lifts {
            if let s = sh, normal > 0 {
                var g = c; g.translateBy(x: s.x * 0.11, y: s.y * 0.11)
                g.stroke(l.ground, with: .color(color(pal.shadow, 0.16 * la)), style: st(0.8 * zl))
            }
            c.stroke(l.wire, with: .color(color(pal.wire, la)), style: st(1 * zl))
            for t in l.towers where t.count >= 4 {
                var p = Path(); p.move(to: CGPoint(x: t[0], y: t[1])); p.addLine(to: CGPoint(x: t[2], y: t[3]))
                p.move(to: CGPoint(x: t[2] - 1.6 * zl, y: t[3])); p.addLine(to: CGPoint(x: t[2] + 1.6 * zl, y: t[3]))
                c.stroke(p, with: .color(color(pal.wire, la)), style: st(1.15 * zl))
            }
            if normal > 0 { for cb in l.cabins where cb.count >= 4 {
                if let s = sh {
                    c.fill(Path(ellipseIn: CGRect(x: cb[2] + s.x * 0.11 - 1.5 * zl, y: cb[3] + s.y * 0.11 - 0.8 * zl, width: 3 * zl, height: 1.6 * zl)), with: .color(color(pal.shadow, 0.3 * normal)))
                }
                let r = CGRect(x: cb[0] - 1.3 * zl, y: cb[1] + 0.4 * zl, width: 2.6 * zl, height: (l.gondola ? 2.6 : 1.7) * zl)
                let rr = Path(roundedRect: r, cornerRadius: 0.7 * zl)
                c.fill(rr, with: .color(color(i.night ? rgbHex(0xFFD873) : rgbHex(0xF6C445), normal)))
                c.stroke(rr, with: .color(color(pal.wire, normal)), lineWidth: 0.5)
            } }
            for s in l.stations where s.count >= 2 {
                let r = CGRect(x: s[0] - StagePalette.stationW * zl / 2, y: s[1] - StagePalette.stationH * zl * 0.84, width: StagePalette.stationW * zl, height: StagePalette.stationH * zl)
                let rr = Path(roundedRect: r, cornerRadius: StagePalette.stationCorner * zl)
                c.fill(rr, with: .color(color(pal.station, la)))
                c.stroke(rr, with: .color(color(pal.wire, la)), lineWidth: StagePalette.stationOutline * zl)
            }
        }
        // 5. the chosen lift, then the chosen run
        if let n = i.lift, d.lifts.indices.contains(n), i.liftOn > 0 { chosenLift(c, d.lifts[n], i: i, a: a * i.liftOn) }
        if let m = i.marks, i.lit > 0 { chosen(c, m, i: i, s: d.s, a: a * i.lit) }
    }

    /// The chosen lift (design section 1): halo 20, casing 9, line 4.5 in ink; a ring at the bottom station, the top one filled.
    /// The widths are screen points (`px` turns them into the layer's units).
    private nonisolated static func chosenLift(_ c: GraphicsContext, _ l: StageLift, i: StageLayerInput, a: Double) {
        let px = i.px
        let halo = i.night ? rgbHex(LiftFocus.haloNight) : rgbHex(LiftFocus.haloDay)
        let haloA = i.night ? LiftFocus.haloNightAlpha : LiftFocus.haloDayAlpha
        let cas = i.night ? rgbHex(LiftFocus.caseNight) : rgbHex(LiftFocus.caseDay)
        let ink = i.night ? rgbHex(LiftFocus.inkNight) : rgbHex(LiftFocus.inkDay)
        c.stroke(l.wire, with: .color(color(halo, haloA * a)), style: st(LiftFocus.haloWidth * px))
        c.stroke(l.wire, with: .color(color(cas, a)), style: st(LiftFocus.caseWidth * px))
        c.stroke(l.wire, with: .color(color(ink, a)), style: st(LiftFocus.lineWidth * px))
        func circle(_ p: CGPoint, _ r: Double) -> Path { Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r)) }
        let w = LiftFocus.stationStroke * px
        if i.liftEnds.count == 2 {
            let b = circle(i.liftEnds[0], LiftFocus.bottomRing * px), t = circle(i.liftEnds[1], LiftFocus.topDot * px)
            c.fill(b, with: .color(color(cas, a))); c.stroke(b, with: .color(color(ink, a)), lineWidth: w)
            c.fill(t, with: .color(color(ink, a))); c.stroke(t, with: .color(color(cas, a)), lineWidth: w)
        }
    }

    /// The light running down the chosen run (0 to 600 ms), then its final marking (K11 a by day, c by night).
    private nonisolated static func chosen(_ c: GraphicsContext, _ marks: RunMarks, i: StageLayerInput, s: Double, a: Double) {
        let m = marks.mainSeg, pw = i.pw
        let head = m.length * min(max(i.ms / StageMoment.revealMs, 0), 1)
        let after = min(max((i.ms - StageMoment.revealMs) / StageMoment.settleMs, 0), 1)
        let white = StagePalette.RGB(hex: 0xFFFFFF)
        let ra = a * (1 - after)
        if ra > 0 {
            let p = StageLayerBuild.path(m.lines(to: head))
            c.stroke(p, with: .color(color(white, 0.35 * ra)), style: st(16 * pw))
            c.stroke(p, with: .color(color(white, ra)), style: st(6 * pw))
            slopeLine(c, m, to: head, w: 3.6 * pw, a: ra, slope: i.slope)
            if i.ms < StageMoment.revealMs {
                let q = m.at(head)
                for (r, al) in [(13.0, 0.5), (5.0, 1.0)] {
                    let rr = r * pw
                    c.fill(Path(ellipseIn: CGRect(x: q.x - rr, y: q.y - rr, width: 2 * rr, height: 2 * rr)), with: .color(color(white, al * ra)))
                }
            }
        }
        let others = a * after
        let fa = a * after
        guard fa > 0 else { return }
        func circle(_ x: Double, _ y: Double, _ r: Double) -> Path { Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)) }
        if !i.night {
            let caseW = i.closeUp ? 8.2 : 6.0, lineW = i.closeUp ? 5.2 : 3.6
            for (n, g) in marks.segs.enumerated() {
                let al = n == marks.main ? fa : min(fa, others)
                c.stroke(StageLayerBuild.path(g.lines()), with: .color(color(white, al)), style: st(caseW * pw))
                slopeLine(c, g, to: .greatestFiniteMagnitude, w: lineW * pw, a: al, slope: i.slope)
                for j in StageBeads.arrows(g) {
                    let d = g.dir(g.m[j]), x = g.x[j], y = g.y[j], ax = d.x, ay = d.y
                    var p = Path()
                    p.move(to: CGPoint(x: x - 1.6 * pw * ax - 2.1 * pw * ay, y: y - 1.6 * pw * ay + 2.1 * pw * ax))
                    p.addLine(to: CGPoint(x: x + 1.3 * pw * ax, y: y + 1.3 * pw * ay))
                    p.addLine(to: CGPoint(x: x - 1.6 * pw * ax + 2.1 * pw * ay, y: y - 1.6 * pw * ay - 2.1 * pw * ax))
                    c.stroke(p, with: .color(color(white, al)), style: st(1.3 * pw))
                }
            }
            let ink = StagePalette.RGB(hex: 0x0E2233), accent = StagePalette.RGB(hex: 0x6B3FD4)
            for b in StageBeads.km(m) {
                c.fill(circle(b.x, b.y, 3.1 * pw), with: .color(color(white, fa)))
                c.stroke(circle(b.x, b.y, 3.1 * pw), with: .color(color(ink, fa)), lineWidth: 1.2 * pw)
            }
            if m.n > 0, m.vis[0] {
                c.fill(circle(m.x[0], m.y[0], 4.6 * pw), with: .color(color(white, fa)))
                c.stroke(circle(m.x[0], m.y[0], 4.6 * pw), with: .color(color(accent, fa)), lineWidth: 2 * pw)
            }
            let e = m.n - 1
            if e >= 0, m.vis[e] {
                c.fill(circle(m.x[e], m.y[e], 3.6 * pw), with: .color(color(accent, fa)))
                c.stroke(circle(m.x[e], m.y[e], 3.6 * pw), with: .color(color(white, fa)), lineWidth: 1.4 * pw)
            }
        } else {
            let glow = StagePalette.RGB(hex: 0xFFD08A), bead = StagePalette.RGB(hex: 0xFFF3D6)
            for (n, g) in marks.segs.enumerated() {
                let al = n == marks.main ? fa : min(fa, others)
                c.stroke(StageLayerBuild.path(g.lines()), with: .color(color(glow, 0.2 * al)), style: st(14 * pw))
                for b in StageBeads.night(g, s: s, pw: pw) {
                    c.fill(circle(b.x, b.y, 2.3 * pw), with: .color(color(bead, al)))
                    c.fill(circle(b.x, b.y, 4.4 * pw), with: .color(color(i.slope[min(max(b.cls, 0), i.slope.count - 1)], 0.4 * al)))
                }
            }
        }
    }

    private nonisolated static func slopeLine(_ c: GraphicsContext, _ g: MarkSeg, to: Double, w: Double, a: Double, slope: [StagePalette.RGB]) {
        var i = 0
        while i < g.n - 1 && g.m[i] < to {
            if g.vis[i] && g.vis[i + 1] {
                let b = g.m[i + 1] <= to ? (g.x[i + 1], g.y[i + 1]) : (g.at(to).x, g.at(to).y)
                var p = Path(); p.move(to: CGPoint(x: g.x[i], y: g.y[i])); p.addLine(to: CGPoint(x: b.0, y: b.1))
                c.stroke(p, with: .color(color(slope[min(max(g.cls[i], 0), slope.count - 1)], a)), style: st(w))
            }
            i += 1
        }
    }
}
