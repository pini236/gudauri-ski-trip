import SwiftUI
import GudiDomain

/// The painted mountain on the screen: the picture, the small real things, the lifts and the runs, then a chosen run's moment;
/// pan, pinch and tap. Redraws only when the model changes (a move, a light, a moment), never on a timer of its own.
struct PictureStageView: View {
    let model: PictureStageModel

    var body: some View {
        GeometryReader { geo in
            let f = model.frame
            let texts = model.texts()
            ZStack {
                Canvas(opaque: true, rendersAsynchronously: false) { ctx, size in
                    Self.draw(ctx, size: size, f: f)
                }
                StageTextLayer(t: texts)
            }
            .onChange(of: geo.size, initial: true) { _, s in model.size = s }
            .gesture(DragGesture(minimumDistance: 3).onChanged { model.pan($0.translation) }.onEnded { _ in model.endPan() })
            .simultaneousGesture(MagnifyGesture().onChanged { model.pinch($0.magnification, at: $0.startLocation) }.onEnded { _ in model.endPinch() })
            // a turn tried (two fingers turning more than 15 degrees): the picture cannot turn, the shell may offer the live model
            .simultaneousGesture(RotateGesture().onChanged { if abs($0.rotation.degrees) > 15 { model.onRotateTry?() } })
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
        // 1. the pictures: the previous light under the new one while it fades in
        var far = ctx
        far.translateBy(x: f.hero.x, y: f.hero.y)
        far.scaleBy(x: f.hero.k, y: f.hero.k)
        let rect = CGRect(x: 0, y: 0, width: f.pictureW, height: f.pictureH)
        if let p = f.previous, f.fade < 1 { far.draw(Image(decorative: p, scale: 1).interpolation(.high), in: rect) }
        if let i = f.image {
            var l = far; l.opacity = f.previous != nil ? f.fade : 1
            l.draw(Image(decorative: i, scale: 1).interpolation(.high), in: rect)
        }
        // 2 to 5. the live layer of the far picture
        StageLayerDrawer.draw(far, d: f.far, i: f.farInput)
        // the close-up comes in over it, its bottom 48 points fading out
        if f.zoomIn > 0, let nd = f.near {
            if let im = f.nearImage {
                let bottom = f.zoom.y + f.nearH * f.zoom.k
                ctx.drawLayer { l in
                    var p = l
                    p.opacity = f.zoomIn
                    p.translateBy(x: f.zoom.x, y: f.zoom.y); p.scaleBy(x: f.zoom.k, y: f.zoom.k)
                    p.draw(Image(decorative: im, scale: 1).interpolation(.high), in: CGRect(x: 0, y: 0, width: f.nearW, height: f.nearH))
                    var m = l
                    m.blendMode = .destinationIn
                    let fadeAt = max(min((bottom - StageMoment.bottomFadePt) / max(bottom, 1), 1), 0)
                    m.fill(Path(CGRect(x: 0, y: 0, width: size.width, height: max(bottom, 1))),
                           with: .linearGradient(Gradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: fadeAt), .init(color: .clear, location: 1)]),
                                                 startPoint: CGPoint(x: 0, y: 0), endPoint: CGPoint(x: 0, y: max(bottom, 1))))
                }
            }
            var near = ctx
            near.translateBy(x: f.zoom.x, y: f.zoom.y)
            near.scaleBy(x: f.zoom.k, y: f.zoom.k)
            StageLayerDrawer.draw(near, d: nd, i: f.nearInput)
        }
        // the ring from the finger (A-020): a disc and a ring, widening and fading in 300 ms
        if let t = f.touch, f.ring < 1 {
            let r = f.ring, sc = 1 + 0.35 * r
            let d = 14 * sc, g = 26 * sc
            ctx.fill(Path(ellipseIn: CGRect(x: t.x - d, y: t.y - d, width: 2 * d, height: 2 * d)), with: .color(.white.opacity(0.55 * (1 - r))))
            ctx.stroke(Path(ellipseIn: CGRect(x: t.x - g, y: t.y - g, width: 2 * g, height: 2 * g)), with: .color(.white.opacity(0.9 * (1 - r))), lineWidth: 2)
        }
    }
}
