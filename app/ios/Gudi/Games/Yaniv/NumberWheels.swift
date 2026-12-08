import SwiftUI
import GudiDomain

/// The number wheels (decision 104): a paper drum of numerals printed in ink, as a counter. One component at two sizes, used by the
/// score strip and by the full view (and, with two wheels, by אליאס's stamp card). It **only displays** the value it is given: the
/// turning, the clicks and the totals come from the engine and the model. Numerals are drawn on a cylinder (four per wheel, 0.85 rad
/// apart); a short number shows a pale zero in the empty wheels. Left to right in every language.
struct NumberWheels: View {
    let value: Double
    var wheels = 3
    var numeral: CGFloat = 34
    var hatched = false            // the last 50 points: hatched bands inside the window
    var grey = false               // out of the game

    var body: some View {
        let w = numeral * 0.62 * CGFloat(wheels) + 8, h = numeral * 1.12
        let paper = grey ? YanivStyle.grey.opacity(0.5) : YanivStyle.paper
        ZStack {
            RoundedRectangle(cornerRadius: 5).fill(paper)
            Canvas { ctx, size in
                let pos = YanivWheels.positions(value, wheels: wheels)
                let ww = size.width / CGFloat(wheels)
                for k in 0..<wheels {
                    let x = (CGFloat(wheels - 1 - k) + 0.5) * ww      // the units wheel is the rightmost
                    let p = pos[k]
                    let base = Int(p.rounded(.down))
                    let pale = YanivWheels.isPale(wheel: k, value: value)
                    for n in (base - 1)...(base + 2) {
                        let r = YanivWheels.numeral(delta: Double(n) - p)
                        if r.opacity <= 0 { continue }
                        var c = ctx
                        c.opacity = r.opacity * (pale ? 0.22 : 1)
                        c.translateBy(x: x, y: size.height / 2 + CGFloat(r.offset) * numeral)
                        c.scaleBy(x: 1, y: CGFloat(r.squeeze))
                        c.draw(Text(verbatim: String(((n % 10) + 10) % 10)).font(YanivStyle.rubik(numeral, 800)).foregroundStyle(YanivStyle.ink), at: .zero)
                    }
                }
                if hatched {
                    var band = Path()
                    for i in stride(from: -size.height, to: size.width, by: 5) {
                        band.move(to: CGPoint(x: i, y: 0)); band.addLine(to: CGPoint(x: i + 3, y: 3))
                        band.move(to: CGPoint(x: i, y: size.height - 3)); band.addLine(to: CGPoint(x: i + 3, y: size.height))
                    }
                    ctx.stroke(band, with: .color(YanivStyle.red.opacity(0.8)), lineWidth: 1.5)
                }
            }
            // the warm shade of paper at the top and the bottom, not metal and not glass
            LinearGradient(colors: [paper, paper.opacity(0), paper.opacity(0), paper], startPoint: .top, endPoint: .bottom).allowsHitTesting(false)
        }
        .frame(width: w, height: h)
        .clipShape(RoundedRectangle(cornerRadius: 5))
        .environment(\.layoutDirection, .leftToRight)
    }
}
