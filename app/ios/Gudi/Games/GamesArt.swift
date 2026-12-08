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

    // MARK: Yaniv: a red deck and the stamp on blue cloth

    private static func yaniv(_ ctx: inout GraphicsContext, size: CGSize, s: Double) {
        fill(&ctx, size: size, s: s, .color(c(0x1A2A6C)))
        fill(&ctx, size: size, s: s, .radialGradient(Gradient(colors: [c(0xFFC27A, 0.34), c(0xFFC27A, 0)]), center: CGPoint(x: 70, y: 64), startRadius: 0, endRadius: 76))
        var g = ctx
        g.translateBy(x: 70, y: 50); g.scaleBy(x: 0.84, y: 0.84); g.translateBy(x: -70, y: -54)
        g.stroke(Path(ellipseIn: CGRect(x: 24, y: 10, width: 92, height: 92)), with: .color(c(0xF7EFD9, 0.14)), lineWidth: 0.8)
        for a in [-24.0, -11, 16] { cardBack(g, at: CGPoint(x: 70, y: 84), angle: a) }
        var f = g
        f.translateBy(x: 70, y: 84); f.rotate(by: .degrees(3))
        f.fill(rr(-17, -52, 34, 50, 4), with: .color(c(0xFBF5E6)))
        f.stroke(rr(-17, -52, 34, 50, 4), with: .color(c(0xEFE5CC)), lineWidth: 0.8)
        f.draw(Text("7").font(YanivStyle.rubik(10.5, 800)).foregroundColor(c(0x2456C9)), at: CGPoint(x: -9.5, y: -37.5))
        var d = Path(); d.move(to: CGPoint(x: 4, y: -37)); d.addLine(to: CGPoint(x: 10, y: -29)); d.addLine(to: CGPoint(x: 4, y: -21)); d.addLine(to: CGPoint(x: -2, y: -29)); d.closeSubpath()
        f.fill(d, with: .color(c(0x2456C9)))
        var st = g
        st.translateBy(x: 70, y: 76); st.rotate(by: .degrees(-6))
        st.fill(rr(-33, -12, 66, 24, 5), with: .color(c(0xF7EFD9)))
        st.stroke(rr(-30.4, -9.4, 60.8, 18.8, 3), with: .color(c(0x1A1B25)), lineWidth: 0.8)
        st.draw(Text("יניב").font(Font(UIFont(name: "SuezOne-Regular", size: 19) ?? .systemFont(ofSize: 19, weight: .black))).foregroundColor(c(0x1A1B25)), at: CGPoint(x: 0, y: 1.6))
        fill(&ctx, size: size, s: s, .radialGradient(Gradient(colors: [c(0x050818, 0), c(0x050818, 0.6)]), center: CGPoint(x: 70, y: 50), startRadius: 43, endRadius: 95))
    }

    private static func cardBack(_ ctx: GraphicsContext, at p: CGPoint, angle: Double) {
        var g = ctx
        g.translateBy(x: p.x, y: p.y); g.rotate(by: .degrees(angle))
        g.fill(rr(-17, -52, 34, 50, 4), with: .color(c(0xE2472F)))
        g.stroke(rr(-14.2, -49.2, 28.4, 44.4, 2.2), with: .color(c(0xF7EFD9)), lineWidth: 0.8)
        g.fill(Path(ellipseIn: CGRect(x: -5.2, y: -32.2, width: 10.4, height: 10.4)), with: .color(c(0xE2472F)))
        g.stroke(Path(ellipseIn: CGRect(x: -5.2, y: -32.2, width: 10.4, height: 10.4)), with: .color(c(0xF7EFD9)), lineWidth: 0.9)
        g.fill(Path(ellipseIn: CGRect(x: -1.8, y: -28.8, width: 3.6, height: 3.6)), with: .color(c(0xF7EFD9)))
    }

    // MARK: אליאס: our own red box and word card with snow

    private static func alias(_ ctx: inout GraphicsContext, size: CGSize, s: Double) {
        fill(&ctx, size: size, s: s, .color(c(0xC93A2A)))
        fill(&ctx, size: size, s: s, .radialGradient(Gradient(colors: [c(0xFF8A5C, 0.45), c(0xFF8A5C, 0)]), center: CGPoint(x: 70, y: 58), startRadius: 0, endRadius: 80))
        var g = ctx
        g.translateBy(x: 70, y: 52); g.scaleBy(x: 0.84, y: 0.84); g.translateBy(x: -70, y: -54)
        var box = g
        box.translateBy(x: 70, y: 59); box.rotate(by: .degrees(-3))
        box.fill(rr(-52, -30, 104, 70, 9), with: .color(c(0x7E1A10, 0.55)))
        box.fill(rr(-52, -36, 104, 70, 9), with: .color(c(0xA92719)))
        box.stroke(rr(-48, -32, 96, 62, 6), with: .color(c(0xFFE9DC, 0.55)), lineWidth: 0.9)
        var card = g
        card.translateBy(x: 70, y: 55); card.rotate(by: .degrees(4))
        card.fill(rr(-40, -26, 80, 52, 4.5), with: .color(c(0xFBF5E6)))
        card.stroke(rr(-36.5, -22.5, 73, 44, 2.5), with: .color(c(0x1A1B25, 0.2)), lineWidth: 0.6)
        // the game's name on the card, large, like the Yaniv tile's stamp (a sample sentence read as random words)
        card.draw(Text(S.explainName).font(Font(UIFont(name: "SuezOne-Regular", size: 24) ?? .systemFont(ofSize: 24, weight: .black))).foregroundColor(c(0x1A1B25)), at: CGPoint(x: 0, y: 1))
        var chk = g
        chk.translateBy(x: 113, y: 30); chk.rotate(by: .degrees(9))
        chk.fill(rr(-13, -13, 26, 26, 4), with: .color(c(0xFBF5E6, 0.95)))
        chk.stroke(rr(-13, -13, 26, 26, 4), with: .color(c(0x1A1B25)), lineWidth: 2.2)
        var tick = Path(); tick.move(to: CGPoint(x: -6, y: 0.5)); tick.addLine(to: CGPoint(x: -1.4, y: 5.4)); tick.addLine(to: CGPoint(x: 6.4, y: -5))
        chk.stroke(tick, with: .color(c(0x1A1B25)), style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
        // snow along the top and a few flakes
        var snow = Path()
        snow.move(to: CGPoint(x: -10, y: -13)); snow.addLine(to: CGPoint(x: -10, y: 9))
        snow.addCurve(to: CGPoint(x: 40, y: 11), control1: CGPoint(x: -2, y: 12), control2: CGPoint(x: 14, y: 8))
        snow.addCurve(to: CGPoint(x: 96, y: 11), control1: CGPoint(x: 50, y: 14), control2: CGPoint(x: 56, y: 19))
        snow.addCurve(to: CGPoint(x: 150, y: 13), control1: CGPoint(x: 106, y: 15), control2: CGPoint(x: 124, y: 18))
        snow.addLine(to: CGPoint(x: 150, y: -13)); snow.closeSubpath()
        ctx.fill(snow, with: .color(c(0xF7FAFD)))
        for p in [(22.0, 46.0, 1.1), (48, 38, 0.8), (118, 52, 1.1), (96, 70, 0.8), (30, 76, 0.9), (126, 78, 0.8), (74, 30, 0.7)] {
            ctx.fill(Path(ellipseIn: CGRect(x: p.0 - p.2, y: p.1 - p.2, width: p.2 * 2, height: p.2 * 2)), with: .color(.white.opacity(0.85)))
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
