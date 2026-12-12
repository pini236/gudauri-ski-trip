import SwiftUI
import GudiDomain

/// The score display: one paper window per seat with its total on the number wheels (decision 104). The strip (in play) and the
/// full view (the reveal, the round table, the end) are the same windows at two sizes. Marks, none by colour alone: the leader has
/// a star and an amber frame, the last 50 points a red window, a seat that is out is grey with its word. The wheels only show
/// what the engine says.
struct YanivScoreStrip: View {
    let m: YanivModel
    var full = false

    var body: some View {
        TimelineView(.animation(minimumInterval: nil, paused: m.turning.isEmpty)) { tl in
            let n = m.game.n
            let vals = (0..<n).map { m.value($0, tl.date) }
            let out = (0..<n).map { seatOut($0) }
            let leaders = YanivWheels.leaders(totals: vals.map { Int($0.rounded()) }, out: out)
            let cols = full ? (n <= 2 ? n : 3) : n
            let grid = Array(repeating: GridItem(.flexible(), spacing: full ? 12 : 4, alignment: .top), count: max(1, cols))
            LazyVGrid(columns: grid, spacing: full ? 14 : 4) {
                ForEach(0..<n, id: \.self) { s in
                    window(s, vals[s], out[s], leaders.contains(s))
                }
            }
        }
    }

    /// A seat is shown out once its round has been counted.
    private func seatOut(_ s: Int) -> Bool { m.game.players[s].out && (m.stage != .reveal || m.scoreDone) }

    private func window(_ s: Int, _ v: Double, _ out: Bool, _ leader: Bool) -> some View {
        let total = Int(v.rounded()), limit = m.game.opts.limit
        let size = full ? CGFloat(bigSize()) : CGFloat(YanivWheels.stripNumeralSize(seats: m.game.n))
        let change = m.reveal?.gains[s]
        return VStack(spacing: 3) {
            // the seat's name over its window: my own (seat 0) as a cream label, the others in cream; the shape at the start
            HStack(spacing: 4) {
                SeatShape(seat: s).fill(out ? YanivStyle.grey : YanivStyle.seatColors[s % 6]).frame(width: full ? 15 : 10, height: full ? 15 : 10)
                if s == 0 {
                    Text(m.name(s)).font(YanivStyle.rubik(full ? 14 : (m.game.n >= 5 ? 11 : 12), 800)).foregroundStyle(YanivStyle.ink)
                        .lineLimit(1).truncationMode(.tail).padding(.horizontal, 6).padding(.vertical, 1)
                        .background(RoundedRectangle(cornerRadius: 6).fill(YanivStyle.cream))
                } else {
                    Text(m.name(s)).font(YanivStyle.rubik(full ? 14 : (m.game.n >= 5 ? 11 : 12), 700)).foregroundStyle(out ? YanivStyle.grey : YanivStyle.cream.opacity(0.92))
                        .lineLimit(1).truncationMode(.tail)
                }
            }
            .frame(maxWidth: .infinity)
            // one wheel per digit, the window grows past 99 (approved stills, 8.12.2026); red in the last 50; no limit line;
            // the leader's eight-point star on the window's top end corner
            NumberWheels(value: v, wheels: max(YanivWheels.count(total), YanivWheels.count(Int(v.rounded(.up)))), numeral: size,
                         heights: full ? 1.4 : 1.12, lead: leader && !out,
                         danger: !out && YanivWheels.danger(total: total, limit: limit), grey: out,
                         red: m.reveal?.assaf == true && m.reveal?.caller == s && m.turning[s] != nil)
                .overlay(alignment: .topTrailing) {
                    if leader && !out { EightStar().fill(YanivStyle.amber).frame(width: full ? 20 : 15, height: full ? 20 : 15).offset(x: full ? 8 : 6, y: -7).accessibilityHidden(true) }
                }
            if out {
                Text(S.yanivUOut).font(YanivStyle.rubik(11, 700)).foregroundStyle(YanivStyle.grey)
            } else if full, m.stage == .reveal, let c = change, m.scoreDone || m.turning[s] != nil {
                Text(c == 0 ? "0" : "+\(c)").font(YanivStyle.rubik(14, 800))
                    .foregroundStyle(c == 0 ? YanivStyle.amber : (s == m.reveal?.caller && m.reveal?.assaf == true ? YanivStyle.red : YanivStyle.cream))
            }
        }
        .padding(.horizontal, 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(S.yanivScoreWin(name: m.name(s), n: String(Int(m.value(s, .distantFuture)))))
    }

    private func bigSize() -> Int { m.game.n <= 2 ? 64 : (m.game.n <= 3 ? 52 : 44) }
}

/// The leader's eight-point star (Android `star`, inner radius .45).
struct EightStar: Shape {
    var inner: CGFloat = 0.45
    func path(in r: CGRect) -> Path {
        let c = CGPoint(x: r.midX, y: r.midY), R = min(r.width, r.height) / 2
        var p = Path()
        for i in 0 ..< 16 {
            let rr = i % 2 == 0 ? R : R * inner, a = -Double.pi / 2 + Double(i) * Double.pi / 8
            let pt = CGPoint(x: c.x + rr * CGFloat(cos(a)), y: c.y + rr * CGFloat(sin(a)))
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath(); return p
    }
}
