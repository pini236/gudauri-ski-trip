import SwiftUI
import GudiDomain

typealias TL = DayRec.DayTimelineRules

/// The pieces of the day's ridge page (boards DT1 to DT5): the four numbers, the "where the day went" bar, the rows on their
/// spine and the scrolled strip. Pure views of the values they get. Android's `DayTimelineUi.kt`.
enum TlNode { case lift, descent, cup, fork, bench, walk, queue, off, wait }

/// The glyphs, drawn small and plain, in a square of `side` (Android's `drawNode`).
struct NodeGlyph: View {
    let node: TlNode
    var color: Color = .white
    var body: some View {
        Canvas { ctx, size in
            let w = size.width
            let sw = w * 0.11
            let st = StrokeStyle(lineWidth: sw, lineCap: .round, lineJoin: .round)
            func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: w * x, y: w * y) }
            func line(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat) {
                var p = Path(); p.move(to: pt(x1, y1)); p.addLine(to: pt(x2, y2)); ctx.stroke(p, with: .color(color), style: st)
            }
            switch node {
            case .descent: line(0.5, 0.15, 0.5, 0.85); line(0.22, 0.58, 0.5, 0.86); line(0.78, 0.58, 0.5, 0.86)
            case .lift:
                line(0.1, 0.2, 0.9, 0.2); line(0.5, 0.2, 0.5, 0.45)
                ctx.stroke(Path(roundedRect: CGRect(x: w * 0.28, y: w * 0.45, width: w * 0.44, height: w * 0.38), cornerRadius: w * 0.08), with: .color(color), style: st)
            case .cup:
                var p = Path(); p.move(to: pt(0.2, 0.3)); p.addLine(to: pt(0.2, 0.6)); p.addQuadCurve(to: pt(0.45, 0.85), control: pt(0.2, 0.85))
                p.addLine(to: pt(0.5, 0.85)); p.addQuadCurve(to: pt(0.7, 0.6), control: pt(0.7, 0.85)); p.addLine(to: pt(0.7, 0.3)); p.closeSubpath()
                ctx.stroke(p, with: .color(color), style: st)
                line(0.7, 0.42, 0.85, 0.42); line(0.85, 0.42, 0.85, 0.55)
            case .fork:
                line(0.3, 0.12, 0.3, 0.88); line(0.18, 0.12, 0.18, 0.38); line(0.42, 0.12, 0.42, 0.38); line(0.7, 0.12, 0.7, 0.88); line(0.7, 0.12, 0.85, 0.4)
            case .bench: line(0.15, 0.45, 0.85, 0.45); line(0.15, 0.45, 0.15, 0.8); line(0.85, 0.45, 0.85, 0.8); line(0.2, 0.25, 0.8, 0.25)
            case .walk:
                ctx.fill(Path(ellipseIn: CGRect(x: w * 0.47, y: w * 0.07, width: w * 0.16, height: w * 0.16)), with: .color(color))
                line(0.5, 0.3, 0.4, 0.62); line(0.4, 0.62, 0.25, 0.88); line(0.4, 0.62, 0.6, 0.88); line(0.5, 0.3, 0.7, 0.5)
            case .queue:
                line(0.25, 0.12, 0.75, 0.12); line(0.25, 0.88, 0.75, 0.88); line(0.3, 0.12, 0.7, 0.5); line(0.7, 0.5, 0.3, 0.88)
                line(0.7, 0.12, 0.3, 0.5); line(0.3, 0.5, 0.7, 0.88)
            case .off:
                ctx.stroke(Path(ellipseIn: CGRect(x: w * 0.29, y: w * 0.29, width: w * 0.42, height: w * 0.42)), with: .color(color), style: st)
                line(0.21, 0.79, 0.79, 0.21)
            case .wait:
                var p = Path(); p.addArc(center: pt(0.5, 0.5), radius: w * 0.3, startAngle: .degrees(-40), endAngle: .degrees(230), clockwise: false)
                ctx.stroke(p, with: .color(color), style: st)
            }
        }
        .accessibilityHidden(true)
    }
}

/// The amber of queues and breaks, the purple of descents (Android's `TlColors`).
enum TlTone {
    static let amber = Color(rgb: 0xE2B13C)
    static let acc = Color(rgb: 0x7C5BD8)
}

/// Four numbers over the ridge (board DT1): runs, km skied, metres down, hours on the mountain. They wrap in large text.
struct FourNumbers: View {
    /// `distM` nil: no way was recorded (board DD64), so there is no kilometres cell.
    let descents: Int, distM: Double?, dropM: Double, hours: String
    @Environment(\.ski) private var ski
    @Environment(\.dynamicTypeSize) private var dts
    var body: some View {
        let c = ski.colors
        let items: [(String, String)] = [
            (String(descents), S.appDaySumDescentsN(count: descents)),
            (DayRec.LiveNumbers.km(distM), S.appMdKm),
            (DayRec.LiveNumbers.metres(dropM), S.appRecMDown),
            (hours, S.appDtHours),
        ]
        let shown = distM == nil ? [0, 2, 3] : [0, 1, 2, 3]
        let cell = { (i: Int) in
            VStack(alignment: .leading, spacing: 0) {
                GudiNumber(items[i].0, 26).foregroundStyle(c.ink)
                GudiText(items[i].1, 12).foregroundStyle(c.muted).fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        }
        // large text: two rows of two, as on Android
        Group {
            if dts.isAccessibilitySize {
                VStack(spacing: 8) {
                    HStack(alignment: .top, spacing: 20) { ForEach(shown.prefix(2), id: \.self) { cell($0) } }
                    HStack(alignment: .top, spacing: 20) { ForEach(shown.dropFirst(2), id: \.self) { cell($0) } }
                }
            } else {
                HStack(alignment: .top, spacing: 20) { ForEach(shown, id: \.self) { cell($0) } }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(.bottom, 12)
    }
}

/// "Where the day went" (board DT1): one bar of four parts by time, and its legend with the minutes.
struct WhereBar: View {
    let w: TL.Where
    let ramp: [UInt32]
    @Environment(\.ski) private var ski
    @Environment(\.layoutDirection) private var dir
    var body: some View {
        let c = ski.colors
        let total = max(w.total, 1)
        let parts: [(String, Double, Color?)] = [
            (S.appDtSkiing, w.ski, nil), (S.appDtLifts, w.lift, c.muted), (S.appDtQueues, w.queue, TlTone.amber), (S.appDtBreaks, w.rest, c.rule),
        ]
        VStack(alignment: .leading, spacing: 8) {
            GudiText(S.appDtWhere, 15, 700).foregroundStyle(c.ink).padding(.top, 4).accessibilityAddTraits(.isHeader)
            GeometryReader { geo in
                HStack(spacing: 0) {
                    ForEach(0..<4, id: \.self) { i in
                        let p = parts[i]
                        if p.1 > 0 {
                            Group {
                                if let col = p.2 { Rectangle().fill(col) } else { speedBar }
                            }
                            .frame(width: max(geo.size.width * CGFloat(p.1 / total), 1))
                        }
                    }
                }
            }
            .frame(height: 14).clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            Flow(spacing: 14) {
                ForEach(0..<4, id: \.self) { i in
                    HStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 3).fill(parts[i].2 ?? Color(rgb: ramp[ramp.count / 2])).frame(width: 10, height: 10)
                        GudiText(parts[i].0 + " \u{00B7} " + String(TL.minutes(parts[i].1)), 12).foregroundStyle(c.muted)
                    }
                }
            }
            .padding(.vertical, 4)
        }
        .accessibilityElement(children: .combine)
    }

    /// Skiing takes the speed light, slow to fast, left to right.
    private var speedBar: some View {
        LinearGradient(colors: ramp.map { Color(rgb: $0) }, startPoint: .leading, endPoint: .trailing)
            .environment(\.layoutDirection, .leftToRight)
    }
}

/// A chapter's head with its descents count.
struct ChapterHead: View {
    let title: String
    let descents: Int
    @Environment(\.ski) private var ski
    var body: some View {
        HStack(alignment: .lastTextBaseline, spacing: 8) {
            GudiText(title, 13, 700).foregroundStyle(ski.colors.muted).accessibilityAddTraits(.isHeader)
            GudiText(S.appDayNDescents(n: String(descents)), 12).foregroundStyle(ski.colors.muted)
        }
        .padding(.top, 14).padding(.bottom, 4)
    }
}

private struct TlLineKey: EnvironmentKey { static let defaultValue = true }
extension EnvironmentValues {
    /// False: no spine through the row (the last one of a recording that another follows, DD53).
    var tlLine: Bool { get { self[TlLineKey.self] } set { self[TlLineKey.self] = newValue } }
}

/// One row on the spine: time column, node, content (board DT1). `dotted` draws the spine through it as dots.
struct TimelineLine<Content: View>: View {
    let time: String
    let node: TlNode
    let nodeColor: Color
    let spine: Color
    let dotted: Bool
    /// Nothing was recorded here, so the node is a dashed ring (board DD63).
    var outline = false
    /// Between the recordings of a date (boards DD54, DD65, DD67): a plain ring, and no spine through it.
    var apart = false
    @ViewBuilder let content: Content
    @Environment(\.dynamicTypeSize) private var dts
    @Environment(\.tlLine) private var line

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            GudiText(time, 13).foregroundStyle(spineMuted).frame(width: dts.isAccessibilitySize ? 55 : 44, alignment: .leading)
                .padding(.top, 8).environment(\.layoutDirection, .leftToRight)
            ZStack(alignment: .top) {
                Canvas { ctx, size in
                    if apart || !line { return }
                    var p = Path(); p.move(to: CGPoint(x: size.width / 2, y: 0)); p.addLine(to: CGPoint(x: size.width / 2, y: size.height))
                    ctx.stroke(p, with: .color(spine), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: dotted ? [2, 5] : []))
                }
                ZStack {
                    if apart {
                        Circle().inset(by: 1).stroke(nodeColor, lineWidth: 2)
                    } else if outline {
                        Circle().fill(ski.colors.snow)
                        Circle().inset(by: 1).stroke(nodeColor, style: StrokeStyle(lineWidth: 2, dash: [4, 3]))
                    } else { Circle().fill(nodeColor) }
                    NodeGlyph(node: node, color: outline || apart ? nodeColor : .white).frame(width: 18, height: 18)
                }
                    .frame(width: 30, height: 30).padding(.top, 4)
            }
            .frame(width: 38).frame(maxHeight: .infinity)
            VStack(alignment: .leading, spacing: 0) { content }
                .frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 6)
        }
        .frame(minHeight: 40)
    }
    @Environment(\.ski) private var ski
    private var spineMuted: Color { ski.colors.muted }
}

struct LiftRowView: View {
    let name: String, minutes: Int, riseM: Double?, queueMin: Int, at: String
    @Environment(\.ski) private var ski
    var body: some View {
        let c = ski.colors
        TimelineLine(time: at, node: .lift, nodeColor: c.muted, spine: c.muted, dotted: true) {
            GudiText(S.appTlLiftHead(lift: name), 15.5, 700).foregroundStyle(c.ink)
            GudiText(S.appTlLiftMeta(min: String(minutes), m: riseM.map { DayRec.LiveNumbers.metres($0) } ?? "\u{2014}"), 13).foregroundStyle(c.muted)
            if queueMin > 0 {
                GudiText(S.appDayQueue(min: String(queueMin)), 12).foregroundStyle(c.ink)
                    .padding(.horizontal, 8).padding(.vertical, 2)
                    .background(TlTone.amber.opacity(0.22), in: RoundedRectangle(cornerRadius: 10, style: .continuous)).padding(.top, 4)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct QueueRowView: View {
    let minutes: Int, at: String
    @Environment(\.ski) private var ski
    var body: some View {
        let c = ski.colors
        TimelineLine(time: at, node: .queue, nodeColor: TlTone.amber, spine: c.muted, dotted: true) {
            GudiText(S.appDayQueue(min: String(minutes)), 13).foregroundStyle(c.muted).padding(.top, 4)
        }
        .accessibilityElement(children: .combine)
    }
}

struct WalkRowView: View {
    let distM: Double, at: String
    @Environment(\.ski) private var ski
    var body: some View {
        let c = ski.colors
        TimelineLine(time: at, node: .walk, nodeColor: c.muted, spine: c.muted, dotted: true) {
            GudiText(S.appTlWalk(m: DayRec.LiveNumbers.metres(distM)), 13).foregroundStyle(c.muted).padding(.top, 4)
        }
        .accessibilityElement(children: .combine)
    }
}

struct BreakRowView: View {
    let minutes: Int, kind: TL.BreakKind, from: String, to: String
    @Environment(\.ski) private var ski

    private var look: (node: TlNode, place: String?) {
        switch kind {
        case .cafe(let n): return (.cup, n)
        case .food(let n): return (.fork, n)
        case .bench(let l): return (.bench, l.map { S.appDtAtop(lift: $0) })
        }
    }

    var body: some View {
        let c = ski.colors
        let l = look
        TimelineLine(time: from, node: l.node, nodeColor: TlTone.amber, spine: c.muted, dotted: true) {
            VStack(alignment: .leading, spacing: 0) {
                GudiText(S.appDayLunch(min: String(minutes)), 15, 700).foregroundStyle(c.ink)
                GudiText(from + "\u{2013}" + to + (l.place.map { " \u{00B7} " + $0 } ?? ""), 13).foregroundStyle(c.muted)
            }
            .padding(12).frame(maxWidth: .infinity, alignment: .leading)
            .background(TlTone.amber.opacity(0.18), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .accessibilityElement(children: .combine)
    }
}

/// "A minute with no signal", "4 min with no signal".
@MainActor func gapTitle(_ minutes: Int) -> String { minutes <= 1 ? S.appRecGapTitle : S.appRecGapLen(min: String(minutes)) }

/// A descent in a hole of the recording (board DD63): how long there was no signal and how far down it went. No run, no speed, and no
/// film, so it is not a button.
struct GapDescentRowView: View {
    let d: DayRec.DayModel.Descent
    let at: String
    @Environment(\.ski) private var ski
    var body: some View {
        let c = ski.colors
        TimelineLine(time: at, node: .descent, nodeColor: TlTone.acc, spine: TlTone.acc.opacity(0.55), dotted: false, outline: true) {
            VStack(alignment: .leading, spacing: 0) {
                GudiText(gapTitle(d.gapMinutes), 16, 700).foregroundStyle(c.ink).fixedSize(horizontal: false, vertical: true)
                Canvas { ctx, size in // in place of the speed strip
                    var p = Path(); p.move(to: CGPoint(x: 0, y: size.height / 2)); p.addLine(to: CGPoint(x: size.width, y: size.height / 2))
                    ctx.stroke(p, with: .color(TlTone.acc), style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
                }
                .frame(height: 10).padding(.top, 8).accessibilityHidden(true)
                GudiText(S.appDaysTripDrop(m: DayRec.LiveNumbers.metres(d.dropM)), 13).foregroundStyle(c.muted).padding(.top, 6)
            }
            .padding(12).frame(maxWidth: .infinity, alignment: .leading)
            .background(c.paper.opacity(c.dark ? 0.92 : 0.96), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .accessibilityElement(children: .combine)
    }
}

/// A descent: a glass card with the run signs and names (every leg its own line, wrapping and never cut), the speed strip of
/// the descent, the meta and its chips (board DT1). `strip`: speed bands slow to fast, one per bin.
struct DescentRowView: View {
    let d: DayRec.DayModel.Descent
    let stops: Int, top: Bool
    let at: String, gapAt: String?
    let strip: [Int], topBin: Int
    let ramp: [UInt32]
    let name: (String) -> String
    let signColor: (String) -> Color
    let topRun: String
    let onOpen: () -> Void
    @Environment(\.ski) private var ski

    var body: some View {
        let c = ski.colors
        TimelineLine(time: at, node: .descent, nodeColor: TlTone.acc, spine: TlTone.acc.opacity(0.55), dotted: false) {
            Button(action: onOpen) {
                VStack(alignment: .leading, spacing: 0) {
                    if d.runs.isEmpty {
                        GudiText(S.appDayOff, 16, 700).foregroundStyle(c.ink)
                    } else {
                        ForEach(Array(d.runs.enumerated()), id: \.offset) { i, leg in
                            let keys = leg.components(separatedBy: " \u{00B7} ")
                            HStack(alignment: .top, spacing: 6) {
                                if i > 0 { GudiText("\u{203A}", 16).foregroundStyle(c.muted) }
                                RoundedRectangle(cornerRadius: 2).fill(signColor(keys[0])).frame(width: 11, height: 11).padding(.top, 5)
                                GudiText(shortRuns(keys.map(name)), 16, 700).foregroundStyle(c.ink).fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    if !strip.isEmpty { StripBar(strip: strip, ramp: ramp, topBin: topBin).frame(height: 10).padding(.top, 8) }
                    GudiText(S.appTlRunMeta(km: DayRec.LiveNumbers.km(d.distM), m: DayRec.LiveNumbers.metres(d.dropM), kmh: DayRec.LiveNumbers.maxKmh(d.maxKmh)), 13)
                        .foregroundStyle(c.muted).padding(.top, 6)
                    if top {
                        GudiText(S.appTlTopSpeed(kmh: DayRec.LiveNumbers.maxKmh(d.maxKmh), run: topRun), 13).foregroundStyle(c.muted)
                    }
                    let chips = self.chips
                    if !chips.isEmpty {
                        Flow(spacing: 6) {
                            ForEach(chips, id: \.self) { t in
                                GudiText(t, 12).foregroundStyle(c.ink).padding(.horizontal, 8).padding(.vertical, 3)
                                    .background(c.rule, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                        }
                        .padding(.top, 6)
                    }
                }
                .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                .background(c.paper.opacity(c.dark ? 0.92 : 0.96), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .accessibilityElement(children: .combine).accessibilityAddTraits(.isButton)
    }

    private var chips: [String] {
        var out: [String] = []
        if stops > 0 { out.append(stops == 1 ? S.appTlOneStop : S.appDtStops(count: stops)) }
        if !d.runs.isEmpty && d.offRuns { out.append(S.appDayOff) }
        if d.holeMinutes > 0 { out.append(gapTitle(d.holeMinutes)) } else if let g = gapAt { out.append(S.appTlGapAt(time: g)) }
        return out
    }
}

/// The speed strip of one descent: bands slow to fast, left to right in every language, a dot at the top speed.
struct StripBar: View {
    let strip: [Int], ramp: [UInt32], topBin: Int
    var body: some View {
        Canvas { ctx, size in
            let n = strip.count
            for i in 0..<n {
                let col = Color(rgb: ramp[min(max(strip[i], 0), ramp.count - 1)])
                ctx.fill(Path(CGRect(x: size.width * CGFloat(i) / CGFloat(n), y: 0, width: size.width / CGFloat(n) + 1, height: size.height)), with: .color(col))
            }
            if topBin >= 0 && topBin < n {
                let x = size.width * (CGFloat(topBin) + 0.5) / CGFloat(n), r: CGFloat = 5
                let dot = Path(ellipseIn: CGRect(x: x - r, y: size.height / 2 - r, width: r * 2, height: r * 2))
                ctx.fill(dot, with: .color(.white)); ctx.stroke(dot, with: .color(Color(rgb: 0x0E2233)), lineWidth: 1.5)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
        .environment(\.layoutDirection, .leftToRight).accessibilityHidden(true)
    }
}

/// The scrolled ridge strip (board DT2): the whole day's ridge in a 52 high glass strip under the pill, with a window over
/// the rows on screen. A tap gives the time under the finger; the chart reads left to right in every language.
struct RidgeStrip: View {
    let paint: DayPaint.Day
    let elev: [Float]
    let ramp: [UInt32]
    let window: (Int64, Int64)?
    let onTap: (Int64) -> Void
    @Environment(\.ski) private var ski

    var body: some View {
        let c = ski.colors
        Canvas { ctx, size in
            let tr = paint.track
            guard tr.t.count >= 2, elev.count == tr.t.count else { return }
            let lo = elev.min() ?? 0, hi = elev.max() ?? 1
            let span = Float(max(paint.t1 - paint.t0, 1))
            let top: CGFloat = 8, bottom = size.height - 8
            func px(_ t: Int64) -> CGFloat { CGFloat(Float(t - paint.t0) / span) * size.width }
            func py(_ e: Float) -> CGFloat { bottom - CGFloat((e - lo) / max(hi - lo, 1)) * (bottom - top) }
            var area = Path(); area.move(to: CGPoint(x: px(tr.t[0]), y: bottom))
            for i in tr.t.indices { area.addLine(to: CGPoint(x: px(tr.t[i]), y: py(elev[i]))) }
            area.addLine(to: CGPoint(x: px(tr.t[tr.t.count - 1]), y: bottom)); area.closeSubpath()
            ctx.fill(area, with: .color(Color(rgb: ramp[0]).opacity(0.30)))
            for i in 0..<(tr.t.count - 1) {
                var p = Path(); p.move(to: CGPoint(x: px(tr.t[i]), y: py(elev[i]))); p.addLine(to: CGPoint(x: px(tr.t[i + 1]), y: py(elev[i + 1])))
                if tr.down[i] { ctx.stroke(p, with: .color(Color(rgb: ramp[min(max(tr.band[i], 0), ramp.count - 1)])), lineWidth: 1.8) }
                else { ctx.stroke(p, with: .color(c.muted), lineWidth: 0.8) }
            }
            if let (a, b) = window {
                let x0 = min(max(px(a), 0), size.width), x1 = min(max(px(b), x0 + 2), size.width)
                let r = CGRect(x: x0, y: 2, width: x1 - x0, height: size.height - 4)
                ctx.fill(Path(roundedRect: r, cornerRadius: 6), with: .color(TlTone.acc.opacity(0.14)))
                ctx.stroke(Path(roundedRect: r, cornerRadius: 6), with: .color(TlTone.acc), lineWidth: 2)
            }
        }
        .frame(height: 52).frame(maxWidth: .infinity)
        .background(c.paper.opacity(0.94), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(c.rule, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .environment(\.layoutDirection, .leftToRight)
        .overlay(GeometryReader { g in
            Color.clear.contentShape(Rectangle()).gesture(SpatialTapGesture().onEnded { v in
                onTap(TL.tapTime(x: Float(v.location.x), w: Float(g.size.width), t0: paint.t0, t1: paint.t1))
            })
        })
        .accessibilityElement(children: .ignore).accessibilityLabel(S.appDtTitle).accessibilityAddTraits(.isButton)
    }
}
