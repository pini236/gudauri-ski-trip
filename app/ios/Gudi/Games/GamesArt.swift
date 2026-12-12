import SwiftUI
import GudiDomain

/// The pictures of the two new tiles, drawn in code (vector, 0 bytes): `ArtYaniv` and `ArtAliasA` of `design/games-page/project/`
/// (viewBox 140 by 100, "slice": the drawing fills the frame and the overflow is cut). Our own red tile for אליאס: the real box
/// picture is never in a build (architect condition 9).
struct GameArt: View {
    enum Kind { case yaniv, alias }
    let kind: Kind

    var body: some View {
        Canvas { ctx, size in
            let s = max(size.width / 140, size.height / 100)
            ctx.translateBy(x: (size.width - 140 * s) / 2, y: (size.height - 100 * s) / 2)
            ctx.scaleBy(x: s, y: s)
            switch kind {
            case .yaniv: GameArt.yaniv(&ctx, size: size, s: s)
            case .alias: GameArt.alias(&ctx, size: size, s: s)
            }
        }
        .accessibilityHidden(true)
    }

    private static func c(_ v: UInt32, _ a: Double = 1) -> Color { Color(rgb: v).opacity(a) }
    private static func rr(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double) -> Path {
        Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r)
    }
    /// Fills the whole frame (the drawing's background is bigger than the viewBox).
    private static func fill(_ ctx: inout GraphicsContext, size: CGSize, s: Double, _ shading: GraphicsContext.Shading) {
        ctx.fill(Path(CGRect(x: -400, y: -400, width: 1000 + size.width / s, height: 1000 + size.height / s)), with: shading)
    }

    /// The cloth's printed flowers (the boards' 26-unit pattern): four petals and a dot, plus a speck at the tile corners.
    private static func flowers(_ ctx: GraphicsContext, _ col: UInt32) {
        var p = Path()
        var y = -26.0
        while y < 126 {
            var x = -26.0
            while x < 166 {
                p.addEllipse(in: CGRect(x: x + 11.3, y: y + 5, width: 3.4, height: 7)); p.addEllipse(in: CGRect(x: x + 11.3, y: y + 14, width: 3.4, height: 7))
                p.addEllipse(in: CGRect(x: x + 5, y: y + 11.3, width: 7, height: 3.4)); p.addEllipse(in: CGRect(x: x + 14, y: y + 11.3, width: 7, height: 3.4))
                p.addEllipse(in: CGRect(x: x + 13 - 1.3, y: y + 13 - 1.3, width: 2.6, height: 2.6)); p.addEllipse(in: CGRect(x: x - 0.9, y: y - 0.9, width: 1.8, height: 1.8))
                x += 26
            }
            y += 26
        }
        ctx.fill(p, with: .color(c(col, 0.1)))
    }

    /// The lamp's warm pool and the dark vignette at the edges (the boards' two radial gradients).
    private static func lampAndVignette(_ ctx: inout GraphicsContext, size: CGSize, s: Double, lamp: UInt32, lampA: Double, lc: CGPoint, lr: Double,
                                        vig: UInt32, vigA: Double, vigFrom: Double, vc: CGPoint, vr: Double) {
        fill(&ctx, size: size, s: s, .radialGradient(Gradient(colors: [c(lamp, lampA), c(lamp, 0)]), center: lc, startRadius: 0, endRadius: lr))
        fill(&ctx, size: size, s: s, .radialGradient(Gradient(stops: [.init(color: c(vig, 0), location: vigFrom), .init(color: c(vig, vigA), location: 1)]),
                                                     center: vc, startRadius: 0, endRadius: vr))
    }

    // MARK: Yaniv: a red deck and the stamp on blue cloth (`ArtYaniv.dc.html`, Android `ArtYaniv`)

    private static func yaniv(_ ctx: inout GraphicsContext, size: CGSize, s: Double) {
        fill(&ctx, size: size, s: s, .color(c(0x1A2A6C)))
        flowers(ctx, 0xF7EFD9)
        lampAndVignette(&ctx, size: size, s: s, lamp: 0xFFC27A, lampA: 0.34, lc: CGPoint(x: 70, y: 64), lr: 76,
                        vig: 0x050818, vigA: 0.6, vigFrom: 0.45, vc: CGPoint(x: 70, y: 50), vr: 95)
        var g = ctx
        g.translateBy(x: 70, y: 50); g.scaleBy(x: 0.84, y: 0.84); g.translateBy(x: -70, y: -54)
        // two printed rings round the deck
        g.stroke(Path(ellipseIn: CGRect(x: 24, y: 10, width: 92, height: 92)), with: .color(c(0xF7EFD9, 0.14)), lineWidth: 0.8)
        g.stroke(Path(ellipseIn: CGRect(x: 29, y: 15, width: 82, height: 82)), with: .color(c(0xF7EFD9, 0.12)), style: StrokeStyle(lineWidth: 0.6, dash: [2, 2.4]))
        for a in [-24.0, -11, 16] { cardBack(g, at: CGPoint(x: 70, y: 84), angle: a) }
        var f = g
        f.translateBy(x: 70, y: 84); f.rotate(by: .degrees(3))
        f.fill(rr(-17, -52, 34, 50, 4), with: .color(c(0xFBF5E6)))
        f.stroke(rr(-17, -52, 34, 50, 4), with: .color(c(0xEFE5CC)), lineWidth: 0.8)
        f.stroke(rr(-14.2, -49.2, 28.4, 44.4, 2.2), with: .color(c(0x1A1B25, 0.18)), lineWidth: 0.5)
        var d = Path(); d.move(to: CGPoint(x: 4, y: -37)); d.addLine(to: CGPoint(x: 10, y: -29)); d.addLine(to: CGPoint(x: 4, y: -21)); d.addLine(to: CGPoint(x: -2, y: -29)); d.closeSubpath()
        f.fill(d, with: .color(c(0x2456C9)))
        // the corner index: the 7 centred on x -9.5 with its baseline at -37.5, the small diamond under it
        f.draw(Text("7").font(YanivStyle.rubik(10.5, 800)).foregroundColor(c(0x2456C9)), at: CGPoint(x: -9.5, y: -37.5), anchor: UnitPoint(x: 0.5, y: 0.78))
        var sd = Path(); sd.move(to: CGPoint(x: -9.5, y: -34.5)); sd.addLine(to: CGPoint(x: -6.9, y: -31.1)); sd.addLine(to: CGPoint(x: -9.5, y: -27.7)); sd.addLine(to: CGPoint(x: -12.1, y: -31.1)); sd.closeSubpath()
        f.fill(sd, with: .color(c(0x2456C9)))
        var st = g
        st.translateBy(x: 70, y: 76); st.rotate(by: .degrees(-6))
        st.fill(rr(-33, -12, 66, 24, 5), with: .color(c(0xF7EFD9)))
        st.stroke(rr(-30.4, -9.4, 60.8, 18.8, 3), with: .color(c(0x1A1B25)), lineWidth: 0.8)
        st.draw(Text(S.yanivName).font(Font(UIFont(name: "SuezOne-Regular", size: 19) ?? .systemFont(ofSize: 19, weight: .black))).foregroundColor(c(0x1A1B25)), at: CGPoint(x: 0, y: 1.6))
    }

    private static func cardBack(_ ctx: GraphicsContext, at p: CGPoint, angle: Double) {
        var g = ctx
        g.translateBy(x: p.x, y: p.y); g.rotate(by: .degrees(angle))
        g.fill(rr(-17, -52, 34, 50, 4), with: .color(c(0xE2472F)))
        // the back's fine lattice (a 6-unit grid turned 45 degrees) inside its cream frame
        var lat = g
        lat.clip(to: Path(CGRect(x: -14.2, y: -49.2, width: 28.4, height: 44.4)))
        var l = Path()
        var k = -60.0
        while k < 60 {
            l.move(to: CGPoint(x: k - 30, y: -60)); l.addLine(to: CGPoint(x: k + 30, y: 0))
            l.move(to: CGPoint(x: k + 30, y: -60)); l.addLine(to: CGPoint(x: k - 30, y: 0))
            k += 6 * 1.4142
        }
        lat.stroke(l, with: .color(c(0xF7EFD9, 0.38)), lineWidth: 0.6)
        g.stroke(rr(-14.2, -49.2, 28.4, 44.4, 2.2), with: .color(c(0xF7EFD9)), lineWidth: 0.8)
        g.fill(Path(ellipseIn: CGRect(x: -5.2, y: -32.2, width: 10.4, height: 10.4)), with: .color(c(0xE2472F)))
        g.stroke(Path(ellipseIn: CGRect(x: -5.2, y: -32.2, width: 10.4, height: 10.4)), with: .color(c(0xF7EFD9)), lineWidth: 0.9)
        g.fill(Path(ellipseIn: CGRect(x: -1.8, y: -28.8, width: 3.6, height: 3.6)), with: .color(c(0xF7EFD9)))
    }

    // MARK: אליאס: our own red box and word card with snow (`ArtAliasA.dc.html`, Android `ArtAlias`)

    private static func alias(_ ctx: inout GraphicsContext, size: CGSize, s: Double) {
        fill(&ctx, size: size, s: s, .color(c(0xC93A2A)))
        flowers(ctx, 0xFFE9DC)
        lampAndVignette(&ctx, size: size, s: s, lamp: 0xFF8A5C, lampA: 0.45, lc: CGPoint(x: 70, y: 58), lr: 80,
                        vig: 0x4A0C06, vigA: 0.55, vigFrom: 0.42, vc: CGPoint(x: 70, y: 52), vr: 96)
        var g = ctx
        g.translateBy(x: 70, y: 52); g.scaleBy(x: 0.84, y: 0.84); g.translateBy(x: -70, y: -54)
        var box = g
        box.translateBy(x: 70, y: 59); box.rotate(by: .degrees(-3))
        box.fill(rr(-52, -32, 104, 70, 9), with: .color(c(0x7E1A10, 0.55)))
        box.fill(rr(-52, -36, 104, 70, 9), with: .color(c(0xA92719)))
        box.stroke(rr(-48, -32, 96, 62, 6), with: .color(c(0xFFE9DC, 0.55)), lineWidth: 0.9)
        var card = g
        card.translateBy(x: 70, y: 55); card.rotate(by: .degrees(4))
        card.fill(rr(-40, -25, 80, 52, 4.5), with: .color(c(0xEFE5CC)))
        card.fill(rr(-40, -26, 80, 51, 4.5), with: .color(c(0xFBF5E6)))
        card.stroke(rr(-36.5, -22.5, 73, 44, 2.5), with: .color(c(0x1A1B25, 0.2)), lineWidth: 0.6)
        // the game's name on the card, large, as the Yaniv card carries its name (not sample words); never wider than 70
        let name = card.resolve(Text(S.gameExplainName).font(Font(UIFont(name: "SuezOne-Regular", size: 26) ?? .systemFont(ofSize: 26, weight: .black))).foregroundColor(c(0x1A1B25)))
        let w = name.measure(in: CGSize(width: 400, height: 100)).width
        var nm = card
        let k = min(1, 70 / max(1, w)); nm.scaleBy(x: k, y: k)
        nm.draw(name, at: .zero)
        var chk = g
        chk.translateBy(x: 113, y: 30); chk.rotate(by: .degrees(9))
        chk.fill(rr(-13, -13, 26, 26, 4), with: .color(c(0xFBF5E6, 0.95)))
        chk.stroke(rr(-13, -13, 26, 26, 4), with: .color(c(0x1A1B25)), lineWidth: 2.2)
        chk.stroke(rr(-10, -10, 20, 20, 2), with: .color(c(0x1A1B25)), lineWidth: 0.7)
        var tick = Path(); tick.move(to: CGPoint(x: -6, y: 0.5)); tick.addLine(to: CGPoint(x: -1.4, y: 5.4)); tick.addLine(to: CGPoint(x: 6.4, y: -5))
        chk.stroke(tick, with: .color(c(0x1A1B25)), style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
        // a little snow lying on the card's top edge
        var lie = Path()
        lie.move(to: CGPoint(x: 36, y: 31)); lie.addCurve(to: CGPoint(x: 52, y: 28), control1: CGPoint(x: 40, y: 24), control2: CGPoint(x: 48, y: 25))
        lie.addCurve(to: CGPoint(x: 64, y: 31), control1: CGPoint(x: 56, y: 24), control2: CGPoint(x: 63, y: 26))
        lie.addCurve(to: CGPoint(x: 46, y: 33), control1: CGPoint(x: 60, y: 33), control2: CGPoint(x: 52, y: 30))
        lie.addCurve(to: CGPoint(x: 36, y: 31), control1: CGPoint(x: 42, y: 34), control2: CGPoint(x: 38, y: 34)); lie.closeSubpath()
        g.fill(lie, with: .color(c(0xF7FAFD)))
        // the snow on top, its soft blue edge and two icicles
        var top = ctx
        top.translateBy(x: 0, y: -3)
        var edge = Path()
        edge.move(to: CGPoint(x: -10, y: 12))
        edge.addCurve(to: CGPoint(x: 16, y: 17), control1: CGPoint(x: -2, y: 15), control2: CGPoint(x: 6, y: 20))
        edge.addCurve(to: CGPoint(x: 40, y: 14), control1: CGPoint(x: 24, y: 15), control2: CGPoint(x: 30, y: 11))
        edge.addCurve(to: CGPoint(x: 68, y: 17), control1: CGPoint(x: 50, y: 17), control2: CGPoint(x: 56, y: 22))
        edge.addCurve(to: CGPoint(x: 96, y: 14), control1: CGPoint(x: 78, y: 13), control2: CGPoint(x: 84, y: 10))
        edge.addCurve(to: CGPoint(x: 124, y: 15), control1: CGPoint(x: 106, y: 18), control2: CGPoint(x: 114, y: 21))
        edge.addCurve(to: CGPoint(x: 150, y: 16), control1: CGPoint(x: 132, y: 11), control2: CGPoint(x: 140, y: 12))
        var snow = edge
        snow.addLine(to: CGPoint(x: 150, y: -40)); snow.addLine(to: CGPoint(x: -10, y: -40)); snow.closeSubpath()
        top.fill(snow, with: .color(c(0xF7FAFD)))
        top.stroke(edge, with: .color(c(0xB9CBE0, 0.7)), lineWidth: 0.8)
        top.fill(Path(roundedRect: CGRect(x: 24, y: 15, width: 4, height: 8), cornerRadius: 2), with: .color(c(0xF7FAFD)))
        top.fill(Path(roundedRect: CGRect(x: 102.2, y: 17, width: 3.6, height: 7), cornerRadius: 1.8), with: .color(c(0xF7FAFD)))
        for p in [(22.0, 46.0), (48, 38), (118, 52), (96, 70), (30, 76), (126, 78), (74, 30)] {
            ctx.fill(Path(ellipseIn: CGRect(x: p.0 - 1, y: p.1 - 1, width: 2, height: 2)), with: .color(.white.opacity(0.85)))
        }
    }
}

/// The `חדש` stamp: cream with ink, tilted 5 degrees, at the end-top corner of the picture (Suez One 13; other languages use their shout face).
struct NewStamp: View {
    var body: some View {
        Text(S.appGamesNew).font(YanivStyle.shout(13, Strings.shared.lang)).foregroundStyle(Color(rgb: 0x1A1B25))
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(RoundedRectangle(cornerRadius: 4).fill(Color(rgb: 0xF7EFD9)))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color(rgb: 0x1A1B25), lineWidth: 1.2).padding(2))
            .rotationEffect(.degrees(5))
            .accessibilityHidden(true)
    }
}
