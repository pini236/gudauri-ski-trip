import SwiftUI
import GudiDomain

/// The painted mountain on the screen: the picture, the lifts, the runs; pan, pinch and tap. Redraws only when the model
/// changes (a move, a light, a chosen run), never on a timer.
struct PictureStageView: View {
    let model: PictureStageModel

    var body: some View {
        GeometryReader { geo in
            let f = model.frame
                        Canvas(opaque: true, rendersAsynchronously: false) { ctx, size in
                Self.draw(ctx, size: size, f: f)
            }
            .onChange(of: geo.size, initial: true) { _, s in model.size = s }
            .gesture(DragGesture(minimumDistance: 3).onChanged { model.pan($0.translation) }.onEnded { _ in model.endPan() })
            .simultaneousGesture(MagnifyGesture().onChanged { model.pinch($0.magnification, at: $0.startLocation) }.onEnded { _ in model.endPinch() })
            .onTapGesture(count: 1, coordinateSpace: .local) { model.tap($0) }
            .accessibilityElement()
            .accessibilityLabel(Text(verbatim: "mountain"))
        }
        .ignoresSafeArea()
        .task(id: model.wanted()) { await model.show(model.wanted()) }
    }

    private nonisolated static func color(_ c: StagePalette.RGB, _ a: Double = 1) -> Color { Color(.sRGB, red: c.r, green: c.g, blue: c.b, opacity: a) }

    private nonisolated static func draw(_ ctx: GraphicsContext, size: CGSize, f: StageFrame) {
        ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(color(StagePalette.sky)))
        guard size.width > 0 else { return }
        var c = ctx
        c.translateBy(x: f.place.x, y: f.place.y)
        c.scaleBy(x: f.place.k, y: f.place.k)
        let rect = CGRect(x: 0, y: 0, width: f.pictureW, height: f.pictureH)
        // 1. the picture of the light (the one fading out underneath)
        if let p = f.previous, f.fade < 1 { c.draw(Image(decorative: p, scale: 1).interpolation(.high), in: rect) }
        if let i = f.image {
            var l = c; l.opacity = f.previous != nil ? f.fade : 1
            l.draw(Image(decorative: i, scale: 1).interpolation(.high), in: rect)
        }
        // lines grow with a pinch by z^0.62: their multiplier on the picture's points is z^-0.38 (A-019)
        let pw = StageGeo.lineScale(f.z)
        let pal = StagePalette.set(night: f.night)
        func stroke(_ p: Path, _ col: StagePalette.RGB, _ a: Double, _ w: Double, dashed: Bool = false) {
            c.stroke(p, with: .color(color(col, a)), style: StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round, dash: dashed ? [StagePalette.dots.on * pw, StagePalette.dots.off * pw] : []))
        }
        // 2. the lifts: the cable and a station at each end (A-017; towers and cabins wait for the contract)
        for l in f.lifts {
            stroke(l.wire, pal.wire, 1, StagePalette.wireWidth * pw)
            for e in l.ends {
                let r = CGRect(x: e.x - StagePalette.stationW * pw / 2, y: e.y - StagePalette.stationH * pw * 0.84, width: StagePalette.stationW * pw, height: StagePalette.stationH * pw)
                let rr = Path(roundedRect: r, cornerRadius: StagePalette.stationCorner * pw)
                c.fill(rr, with: .color(color(pal.station)))
                c.stroke(rr, with: .color(color(pal.wire)), lineWidth: StagePalette.stationOutline * pw)
            }
        }
        // 3. the runs: a lit run's glow at night, the white case under named runs, the lines (dotted when unnamed)
        if f.night { for r in f.runs where r.lit {
            stroke(r.path, StagePalette.glowWide.color, StagePalette.glowWide.opacity, StagePalette.glowWide.width * pw)
            stroke(r.path, StagePalette.glowNarrow.color, StagePalette.glowNarrow.opacity, StagePalette.glowNarrow.width * pw)
        } }
        for r in f.runs where r.named && !r.dashed { stroke(r.path, pal.casing, StagePalette.caseOpacity, StagePalette.caseWidth(zr: pw)) }
        for r in f.runs { stroke(r.path, pal.run(r.color), 1, StagePalette.lineWidth(named: r.named, zr: pw), dashed: r.dashed) }
        // the chosen run is only highlighted in this part: a thicker white case and line
        if let k = f.chosen, let r = f.runs.first(where: { $0.key == k }) {
            stroke(r.path, StagePalette.day.casing, 1, StagePalette.chosenCase * pw)
            stroke(r.path, pal.run(r.color), 1, StagePalette.chosenLine * pw)
        }
    }
}
