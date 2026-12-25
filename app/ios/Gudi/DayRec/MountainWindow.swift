import SwiftUI
import GudiData
import GudiDomain

/// The painted mountain for the day pictures (story, my days, records, share): the front picture of `peak.json` for a light,
/// its projection and the height model. Not a stage method (I9 brief): it reads `StagePictures` and `PeakContract` only.
/// One picture decoded at a time (the architect: at most two decoded pictures).
struct PaintedMountain: @unchecked Sendable {
    let view: PeakContract.View
    let image: CGImage
    let elev: @Sendable (Double, Double) -> Double?

    var vw: Float { Float(view.width) }
    var vh: Float { Float(view.height) }

    /// Nil when the picture, the contract or the height model cannot be read (the window then shows its plain tint).
    static func load(night: Bool, terrainURL: URL?) async -> PaintedMountain? {
        await Task.detached(priority: .userInitiated) { () -> PaintedMountain? in
            guard let u = Bundle.main.url(forResource: "peak", withExtension: "json", subdirectory: "Data"),
                  let c = (try? Data(contentsOf: u)).flatMap({ try? PeakContract.parse($0) }), let v = c.view("front"),
                  let file = v.images.first(where: { $0.light == (night ? "night" : "noon") })?.file,
                  let pu = StagePictures.url(file), let img = StagePictures.decode(pu),
                  let tu = terrainURL, let t = (try? Data(contentsOf: tu)).flatMap({ try? Terrain.parse($0) }) else { return nil }
            return PaintedMountain(view: v, image: img, elev: { x, y in t.elev(x, y) })
        }.value
    }
}

/// A window on the painted mountain: the day's descents in the speed light, the resort's runs faint behind them.
struct WinData: @unchecked Sendable {
    var faint: [[Float]] = []
    var lines: [(xy: [Float], band: [Int])] = []
    var pin: (x: Float, y: Float)?

    /// The day's descents projected onto the picture. Without a picture the window has no lines.
    static func make(_ m: PaintedMountain, day: DayPaint.Day, pin: (x: Float, y: Float)? = nil) -> WinData {
        var w = WinData()
        w.faint = m.view.runs.flatMap(\.lines).map { $0.map { Float($0) } }
        w.lines = day.lines.map { (OnMountain.project(m.view, elev: m.elev, xy: $0.xy, up: 2), $0.band) }
        if let p = pin {
            let q = OnMountain.project(m.view, elev: m.elev, xy: [p.x, p.y], up: 2)
            if !q[0].isNaN { w.pin = (q[0], q[1]) }
        }
        return w
    }

    /// The day as drawn, from its journal and the analysis' segments; empty when the journal cannot be read.
    static func paint(journal: URL, segments: [DayRec.Segment]) -> DayPaint.Day {
        guard let day = (try? Data(contentsOf: journal)).flatMap(DayJournal.read) else { return DayPaint.Day(lines: [], lifts: []) }
        return paint(day, segments: segments)
    }

    static func paint(_ day: DayJournal.Day, segments: [DayRec.Segment]) -> DayPaint.Day {
        let pts = day.points.map { DayPaint.Pt(t: $0.t, x: Float(Geo.x($0.lon)), y: Float(Geo.y($0.lat)), kmh: $0.spd.map { $0 * 3.6 }) }
        return DayPaint.build(pts, segments.map { DayPaint.Seg(type: $0.type, t0: $0.t0, t1: $0.t1) })
    }
}

/// The window itself: the picture framed on the day (`MyDaysRules.frame`), the runs faint, the descents lit over a case, and
/// an optional pin drawn by the caller. Without the picture, the plain tint. Android's `MountainWindow`.
struct MountainWindow<Over: View>: View {
    let mountain: PaintedMountain?
    let win: WinData?
    let night: Bool
    var line: CGFloat = 3
    var faintOn = true
    /// Drawn at the pin (window points) over the picture.
    var over: (CGPoint, CGFloat) -> Over

    init(mountain: PaintedMountain?, win: WinData?, night: Bool, line: CGFloat = 3, faintOn: Bool = true,
         @ViewBuilder over: @escaping (CGPoint, CGFloat) -> Over) {
        self.mountain = mountain; self.win = win; self.night = night; self.line = line; self.faintOn = faintOn; self.over = over
    }

    private var ramp: [UInt32] { night ? DayPaint.night : DayPaint.day }

    var body: some View {
        GeometryReader { geo in
            let f = frame(geo.size)
            ZStack(alignment: .topLeading) {
                (night ? Color(rgb: 0x0E1A2C) : Color(rgb: 0xE4EAF1))
                if let m = mountain {
                    Canvas { ctx, size in draw(ctx, m, f) }
                        .frame(width: geo.size.width, height: geo.size.height)
                    if let p = win?.pin, !p.x.isNaN {
                        over(CGPoint(x: CGFloat(f.ox + p.x * f.k), y: CGFloat(f.oy + p.y * f.k)), CGFloat(f.k))
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }

    private func frame(_ s: CGSize) -> MyDaysRules.Frame {
        guard let m = mountain else { return MyDaysRules.Frame(k: 1, ox: 0, oy: 0) }
        return MyDaysRules.frame(pts: win?.lines.map(\.xy) ?? [], w: Float(s.width), h: Float(s.height), vw: m.vw, vh: m.vh)
    }

    private func draw(_ ctx: GraphicsContext, _ m: PaintedMountain, _ f: MyDaysRules.Frame) {
        let rect = CGRect(x: CGFloat(f.ox), y: CGFloat(f.oy), width: CGFloat(m.vw * f.k), height: CGFloat(m.vh * f.k))
        ctx.draw(Image(decorative: m.image, scale: 1), in: rect)
        guard let win else { return }
        func at(_ q: [Float], _ i: Int) -> CGPoint { CGPoint(x: CGFloat(f.ox + q[i * 2] * f.k), y: CGFloat(f.oy + q[i * 2 + 1] * f.k)) }
        func ok(_ q: [Float], _ i: Int) -> Bool { !(q[i * 2].isNaN || q[i * 2 + 1].isNaN || q[i * 2 + 2].isNaN || q[i * 2 + 3].isNaN) }
        if faintOn {
            var p = Path()
            for q in win.faint where q.count >= 4 { for i in 0..<(q.count / 2 - 1) where ok(q, i) { p.move(to: at(q, i)); p.addLine(to: at(q, i + 1)) } }
            ctx.stroke(p, with: .color(.white.opacity(0.38)), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
        }
        let caseColor = Color(rgb: night ? DayPaint.caseNight : DayPaint.caseDay)
        for (q, _) in win.lines where q.count >= 4 {
            for i in 0..<(q.count / 2 - 1) where ok(q, i) {
                var p = Path(); p.move(to: at(q, i)); p.addLine(to: at(q, i + 1))
                ctx.stroke(p, with: .color(caseColor), style: StrokeStyle(lineWidth: line + 1.8, lineCap: .round))
            }
        }
        for (q, b) in win.lines where q.count >= 4 {
            for i in 0..<(q.count / 2 - 1) where ok(q, i) {
                var p = Path(); p.move(to: at(q, i)); p.addLine(to: at(q, i + 1))
                ctx.stroke(p, with: .color(Color(rgb: ramp[min(max(b[i], 0), ramp.count - 1)])), style: StrokeStyle(lineWidth: line, lineCap: .round))
            }
        }
    }
}

extension MountainWindow where Over == EmptyView {
    init(mountain: PaintedMountain?, win: WinData?, night: Bool, line: CGFloat = 3, faintOn: Bool = true) {
        self.init(mountain: mountain, win: win, night: night, line: line, faintOn: faintOn) { _, _ in EmptyView() }
    }
}
