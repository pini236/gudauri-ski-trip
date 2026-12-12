import SwiftUI
import GudiDomain

/// The places a bot's card flies between, measured on the screen (global, physical points: a named space counts x from the
/// trailing edge in Hebrew, see `hintTarget`): `seat1` to `seat5` the bots' fans, `piles` the table centre.
struct YanivFlightFrames: PreferenceKey {
    static let defaultValue: [String: CGRect] = [:]
    static func reduce(value: inout [String: CGRect], nextValue: () -> [String: CGRect]) { value.merge(nextValue()) { $1 } }
}

extension View {
    func yanivFlightFrame(_ id: String) -> some View {
        background(GeometryReader { Color.clear.preference(key: YanivFlightFrames.self, value: [id: $0.frame(in: .global)]) })
    }
}

/// The table centre's box, in its own left-to-right points (the deck at the start side, the pile beside it): one place for the
/// numbers the table and the flights both use.
struct YanivPileLayout {
    let vk: Double, width: Double, height: Double, deckX: Double, pileX: Double, pileY: Double
    init() {
        let G = YanivTableGeo.self
        vk = G.squeeze(190)
        width = G.deckW + G.gap + G.pileW + 24
        height = max(G.pileH, G.deckH) + G.prevUp * vk + 18
        deckX = G.deckW / 2 + 4
        pileX = G.deckW + G.gap + G.pileW / 2 + 4
        pileY = height / 2 + G.prevUp * vk / 2 - 4
    }
}

/// A bot's cards in the air (I-60, I-64; MOTION.md "A bot throws / takes"; Android `CardStage`): a throw leaves the bot's fan as a
/// small back and lands on its spot on the pile face up; a take from the deck flies a back into the fan; a take from the pile flies
/// the card face up to the seat, holds it 240 ms so everyone sees which, then turns it down into the fan. Above the table, under
/// the reveal; never touched (the table keeps its taps). Reduce Motion: a short fade at the destination.
struct YanivFlightLayer: View {
    let m: YanivModel
    let frames: [String: CGRect]

    /// One end of a flight: the card's centre (physical points), its width and turn.
    private struct End { var p: CGPoint; var w: Double; var r: Double }

    var body: some View {
        GeometryReader { g in
            let origin = g.frame(in: .global).origin
            TimelineView(.animation(minimumInterval: nil, paused: m.qaNow != nil)) { tl in
                let now = m.qaNow ?? tl.date
                ZStack(alignment: .topLeading) {
                    ForEach(m.flights) { f in
                        ForEach(Array(f.cards.enumerated()), id: \.element) { i, c in
                            if let a = from(f, i), let b = to(f, i) {
                                card(c, f, a, b, now, origin)
                            }
                        }
                    }
                }
                .frame(width: g.size.width, height: g.size.height, alignment: .topLeading)
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func card(_ c: String, _ f: YanivModel.Flight, _ a: End, _ b: End, _ now: Date, _ origin: CGPoint) -> some View {
        let ms = max(0, now.timeIntervalSince(f.start) * 1000)
        let pose = YanivFlightPath.pose(f.kind, ms: ms, calm: m.still, delay: f.delay, flipAt: f.flipAt)
        let x = a.p.x + (b.p.x - a.p.x) * pose.move - origin.x
        let y = a.p.y + (b.p.y - a.p.y) * pose.move - origin.y
        let w = a.w + (b.w - a.w) * pose.scale
        let r = a.r + (b.r - a.r) * pose.move
        let drawW = max(a.w, b.w)
        return YanivCard(code: pose.face > 0.5 ? c : nil, width: drawW)
            .scaleEffect(w / drawW)
            .rotation3DEffect(.degrees(YanivFlightPath.turnDegrees(pose.face)), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
            .rotationEffect(.degrees(r))
            .opacity(pose.alpha)
            .position(x: x, y: y)
    }

    // MARK: the ends

    private var fanW: Double { 22 }

    private func seat(_ f: YanivModel.Flight, _ i: Int) -> End? {
        guard let s = frames["seat\(f.seat)"] else { return nil }
        let t = Double(i) - Double(f.cards.count - 1) / 2
        return End(p: CGPoint(x: s.midX + t * 9, y: s.midY), w: fanW, r: t * 5)
    }

    /// One of my cards in the hand row, where the hand lays it.
    private func hand(_ c: String) -> End? {
        guard let h = frames["hand-\(c)"] else { return nil }
        return End(p: CGPoint(x: h.midX, y: h.midY), w: h.width, r: 0)
    }

    private func deck() -> End? {
        guard let box = frames["piles"] else { return nil }
        let L = YanivPileLayout()
        return End(p: CGPoint(x: box.minX + L.deckX, y: box.minY + L.pileY), w: YanivTableGeo.deckW, r: 0)
    }

    /// A card's spot on the pile, as the table lays it (`YanivTableGeo.pileSpots`), for a pile of `prev` then `cur`.
    private func pile(_ c: String, prev: [String], cur: [String]) -> End? {
        guard let box = frames["piles"] else { return nil }
        let L = YanivPileLayout()
        let sp = YanivTableGeo.pileSpots(prev: prev.count, cur: cur.count, pileX: L.pileX, pileY: L.pileY, vk: L.vk)
        let spot: YanivTableGeo.Spot
        if let i = cur.firstIndex(of: c), i < sp.cur.count { spot = sp.cur[i] }
        else if let i = prev.firstIndex(of: c), i < sp.prev.count { spot = sp.prev[i] }
        else { spot = YanivTableGeo.fan(1, L.pileX, L.pileY, YanivTableGeo.curS)[0] }
        return End(p: CGPoint(x: box.minX + spot.x, y: box.minY + spot.y), w: YanivTableGeo.cardW * spot.s, r: spot.r)
    }

    private func from(_ f: YanivModel.Flight, _ i: Int) -> End? {
        switch f.kind {
        case .botThrow: return seat(f, i)
        case .takeDeck, .deal: return deck()
        case .takePile: return pile(f.cards[i], prev: f.prevBefore, cur: f.curBefore)
        }
    }

    private func to(_ f: YanivModel.Flight, _ i: Int) -> End? {
        switch f.kind {
        case .botThrow: return pile(f.cards[i], prev: m.game.prev?.cards ?? [], cur: m.game.cur?.cards ?? [])
        case .takeDeck, .takePile: return seat(f, i)
        case .deal:
            if f.seat < 0 { return pile(f.cards[i], prev: m.game.prev?.cards ?? [], cur: m.game.cur?.cards ?? []) }
            if f.seat == 0 { return hand(f.cards[i]) }
            return seat(f, i)
        }
    }
}
