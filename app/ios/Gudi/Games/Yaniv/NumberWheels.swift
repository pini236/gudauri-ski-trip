import SwiftUI
import GudiDomain

/// One counter window of the number wheels (decision 104, approved by Pini on the stills 8.12.2026,
/// `design/games-yaniv/cards-wheels/board.html`; Android `WheelWindow`): an ink body holding one paper wheel per digit, each a
/// cylinder (darker at its top and bottom, bright in the middle) with the neighbouring numerals peeking squeezed above and below.
/// No leading zeros: `47` is two wheels, the window grows a wheel past 99 (callers pass `wheels = YanivWheels.count(total)`; a wheel
/// not yet reached is blank). It **only displays** `value` (the engine's score). Marks, none by colour alone: `lead` (an amber
/// frame; the star is drawn by the caller), `danger` (the last 50 points: red body and numerals), `grey` (out), `red` (a caught
/// caller while the thirty is added), `ochre` (an exact landing). Left to right in every language.
struct NumberWheels: View {
    let value: Double
    var wheels = 2
    var numeral: CGFloat = 34
    var heights: CGFloat = 1.12
    var lead = false
    var danger = false
    var grey = false
    var red = false
    var ochre = false

    /// The window's size for a numeral size and a number of wheels (Rubik's tabular digit is about 0.6 of the size).
    static func size(numeral: CGFloat, wheels: Int, heights: CGFloat = 1.12) -> CGSize {
        let cell = numeral * 0.6 + numeral * 0.12, gap = numeral * 0.05, padX = numeral * 0.12, padY = numeral * 0.15
        return CGSize(width: cell * CGFloat(wheels) + gap * CGFloat(wheels - 1) + padX * 2, height: numeral * heights + padY * 2)
    }

    var body: some View {
        let sz = Self.size(numeral: numeral, wheels: wheels, heights: heights)
        let hot = (danger || red) && !grey
        let ink = ochre ? Color(rgb: 0xC08A2E) : (hot ? YanivStyle.red : YanivStyle.ink)
        let bodyC = grey ? Color(rgb: 0x5B5A60) : (hot ? YanivStyle.red : YanivStyle.ink)
        let paper = grey ? Color(rgb: 0xC9C3B2) : YanivStyle.paper
        let rim = Color(rgb: 0x8C7A55)
        let r = sz.height * 0.16
        Canvas { ctx, size in
            let cell = numeral * 0.72, gap = numeral * 0.05, padX = numeral * 0.12, padY = numeral * 0.15
            let cellH = size.height - 2 * padY, numH = cellH / heights
            let pos = YanivWheels.positions(value, wheels: wheels)
            let cyl = Gradient(stops: [.init(color: rim, location: 0), .init(color: paper, location: 0.22),
                                       .init(color: grey ? paper : Color(rgb: 0xFFFDF6), location: 0.5),
                                       .init(color: paper, location: 0.78), .init(color: rim, location: 1)])
            for k in 0..<wheels {
                let col = wheels - 1 - k                         // the units wheel is the last column: numbers read left to right
                let x0 = padX + CGFloat(col) * (cell + gap)
                let rect = CGRect(x: x0, y: padY, width: cell, height: cellH)
                let cellPath = Path(roundedRect: rect, cornerRadius: cell * 0.12)
                ctx.fill(cellPath, with: .linearGradient(cyl, startPoint: CGPoint(x: 0, y: padY), endPoint: CGPoint(x: 0, y: padY + cellH)))
                var c = ctx
                c.clip(to: cellPath)
                let p = pos[k], base = Int(p.rounded(.down))
                for i in -1...2 {
                    let idx = base + i
                    let n = YanivWheels.numeral(delta: Double(idx) - p)
                    if n.opacity <= 0 || !YanivWheels.shown(wheel: k, index: idx) { continue }
                    // the neighbours peek faintly; the numeral at the window is full ink
                    let a = min(1, max(0, n.opacity * (0.55 + 0.45 * min(1, max(0, (n.squeeze - 0.66) / 0.34)))))
                    var g = c
                    g.opacity = a
                    g.translateBy(x: x0 + cell / 2, y: size.height / 2 + CGFloat(n.offset) * numH)
                    g.scaleBy(x: 1, y: max(0.05, CGFloat(n.squeeze)))
                    g.draw(Text(verbatim: String(((idx % 10) + 10) % 10)).font(YanivStyle.rubik(numeral, 800).monospacedDigit()).foregroundStyle(ink), at: .zero)
                }
            }
        }
        .frame(width: sz.width, height: sz.height)
        .background(RoundedRectangle(cornerRadius: r).fill(bodyC))
        .overlay(RoundedRectangle(cornerRadius: r).inset(by: lead ? 1.25 : 0.5)
            .stroke(lead ? YanivStyle.amber : Color.white.opacity(0.12), lineWidth: lead ? 2.5 : 1))
        .background(RoundedRectangle(cornerRadius: r).fill(YanivStyle.night.opacity(0.45)).offset(y: 2))
        .environment(\.layoutDirection, .leftToRight)
    }
}
