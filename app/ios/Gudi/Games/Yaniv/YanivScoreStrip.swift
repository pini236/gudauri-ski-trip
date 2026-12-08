import SwiftUI
import GudiDomain

/// The score display: one paper window per seat with its total on the number wheels (decision 104). The strip (in play) and the
/// full view (the reveal, the round table, the end) are the same windows at two sizes. Marks, none by colour alone: the leader has
/// a star and an amber frame, the last 50 points hatched bands, a seat that is out is grey with its word. The wheels only show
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
            HStack(spacing: 4) {
                SeatShape(seat: s).fill(out ? YanivStyle.grey : YanivStyle.seatColors[s % 6]).frame(width: 10, height: 10)
                Text(m.name(s)).font(YanivStyle.rubik(full ? 13 : 11, 700)).foregroundStyle(out ? YanivStyle.grey : YanivStyle.cream)
                    .lineLimit(1).truncationMode(.tail)
                if leader && !out { Image(systemName: "star.fill").font(.system(size: 9)).foregroundStyle(YanivStyle.amber) }
            }
            .frame(maxWidth: .infinity)
            NumberWheels(value: v, wheels: 3, numeral: size, hatched: !out && YanivWheels.inLast50(total: total, limit: limit), grey: out)
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(YanivStyle.amber, lineWidth: leader && !out ? 2 : 0))
            // a thin line of the way to the limit
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(YanivStyle.cream.opacity(0.18))
                    Capsule().fill(out ? YanivStyle.grey : YanivStyle.cream.opacity(0.85))
                        .frame(width: g.size.width * CGFloat(YanivWheels.progress(total: total, limit: limit)))
                }
            }
            .frame(height: 4)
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
