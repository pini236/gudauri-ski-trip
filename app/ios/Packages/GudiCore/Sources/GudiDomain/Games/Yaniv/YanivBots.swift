import Foundation

/// The five rule-based bots of Yaniv (a port of `tools/yaniv/bots.js`). A bot sees only what a player at the table sees: its own
/// hand, the open throw, how many cards each seat holds. Their personalities are tuning, not rules: the fixtures do not cover
/// them. Not artificial intelligence, and no text may say so.
public enum YanivBots {
    public enum Call: Sendable { case always, soliko, sadzele, pirveli, shino }

    public struct Persona: Sendable {
        public let id: String
        public let keep: Double      // how much a pair or a row in the making is worth keeping (0: sheds points now)
        public let rows: Double
        public let low: Double       // extra pull to low cards on the table
        public let slap: Double      // how often it catches a slapdown
        public let plain: Double     // how often it plays the plain move (highest card, deck)
        public let think: ClosedRange<Int>   // milliseconds before it moves (the screen uses it)
        public let call: Call
    }

    public static let personas: [Persona] = [
        Persona(id: "kudebi", keep: 0.35, rows: 0, low: 0, slap: 0.9, plain: 0, think: 380...650, call: .always),
        Persona(id: "soliko", keep: 0.9, rows: 0.2, low: 0.3, slap: 0.65, plain: 0, think: 800...1250, call: .soliko),
        Persona(id: "sadzele", keep: 0.8, rows: 0, low: 1.0, slap: 0.75, plain: 0, think: 900...1500, call: .sadzele),
        Persona(id: "pirveli", keep: 0.55, rows: 0, low: 0, slap: 0.4, plain: 0.18, think: 600...1000, call: .pirveli),
        Persona(id: "shino", keep: 0.85, rows: 0.9, low: 0, slap: 0.5, plain: 0, think: 700...1150, call: .shino),
    ]
    /// The persona of the n-th bot seat (seats are given the five in turn).
    public static func persona(_ i: Int) -> Persona { personas[((i % personas.count) + personas.count) % personas.count] }

    /// A bot's own small memory between its turns.
    public struct Mem: Sendable { public var waited = 0; public var plan: Plan?; public init() {} }
    public struct Plan: Equatable, Sendable { public var cards: [Yaniv.Card]; public var take: String }   // take: "deck" or a card of the table

    struct Ctx { var minCards: Int; var turns: Int; var n: Int; var waited: Int }

    static func shouldCall(_ p: Persona, _ s: Int, _ k: Ctx) -> Bool {
        switch p.call {
        case .always: return true
        case .soliko: return s <= 3 || (s <= 5 && k.minCards >= 3 && k.turns < 5 * k.n) || k.turns > 12 * k.n
        case .sadzele: return s <= 2 || (s <= 4 && k.waited >= 3) || k.waited >= 6
        case .pirveli: return s <= 5 || k.waited >= 2
        case .shino: return (k.minCards >= 3 ? s <= 6 : s <= 3) || k.waited >= 4
        }
    }

    /// What a hand is worth to keep: its points, minus most of what its best group will shed next turn, minus a little for two
    /// cards of a row that wait for a third. Lower is better.
    static func worth(_ hand: [Yaniv.Card], keep: Double, rows: Double) -> Double {
        let s = Double(Yaniv.sum(hand))
        let best = Yaniv.bestThrow(hand)
        var near = 0.0
        for i in 0..<hand.count {
            let a = hand[i]
            if Yaniv.isJoker(a) { near += 2; continue }
            for j in (i + 1)..<max(i + 1, hand.count) {
                let b = hand[j]
                if Yaniv.isJoker(b) { continue }
                let d = abs(Yaniv.rank(a) - Yaniv.rank(b))
                if Yaniv.suit(a) == Yaniv.suit(b) && d >= 1 && d <= 2 { near += (0.08 + 0.2 * rows) * Double(Yaniv.value(a) + Yaniv.value(b)) / Double(d) }
            }
        }
        return s - min(0.9, keep) * (best.map { Double(Yaniv.sum($0.cards)) } ?? 0) - near
    }

    static func minOthers(_ g: Yaniv.Game, _ me: Int) -> Int {
        var m = 99
        for p in g.active() where p != me { m = min(m, g.players[p].hand.count) }
        return m
    }

    /// The plan for a turn: what to throw and what to take.
    static func plan(_ g: Yaniv.Game, _ me: Int, _ P: Persona, _ rnd: () -> Double) -> Plan? {
        let hand = g.players[me].hand, takes = Yaniv.takeable(g.prev)
        let deckOpen = !g.deck.isEmpty || !g.buried.isEmpty
        let hurry = minOthers(g, me) <= 2 ? 0.5 : 1.0
        let keep = P.keep * hurry
        let late = deckOpen && g.turns > 14 * g.active().count
        if P.plain > 0 && rnd() < P.plain {                                  // the beginner's move
            var hi = hand[0]
            for c in hand where Yaniv.value(c) > Yaniv.value(hi) { hi = c }
            if deckOpen { return Plan(cards: [hi], take: "deck") }
            return takes.first.map { Plan(cards: [hi], take: $0) }
        }
        var best: (w: Double, plan: Plan)?
        for t in Yaniv.legalThrows(hand, g.opts) {
            let rest = hand.filter { !t.cards.contains($0) }
            var opt: [(from: String, w: Double)] = []
            if deckOpen { opt.append(("deck", worth(rest, keep: keep, rows: P.rows) + 5.2)) }
            for c in takes {
                if late { continue }                                         // a long round: stop trading cards over the table
                var w = worth(rest + [c], keep: keep, rows: P.rows)
                if P.low > 0 && Yaniv.value(c) <= 3 { w -= P.low * Double(4 - Yaniv.value(c)) }
                if Yaniv.isJoker(c) { w -= 2 }
                opt.append((c, w))
            }
            for o in opt {
                let w = o.w + rnd() * 0.01
                if best == nil || w < best!.w { best = (w, Plan(cards: t.cards, take: o.from)) }
            }
        }
        return best?.plan
    }

    /// One decision of the bot in seat `me`; `mem` is its memory between turns.
    public static func move(_ g: Yaniv.Game, _ me: Int, _ P: Persona, _ rnd: () -> Double, _ mem: inout Mem) -> Yaniv.Action {
        switch g.phase {
        case .throwing:
            let s = Yaniv.sum(g.players[me].hand)
            if s <= g.opts.yanivAt {
                let k = Ctx(minCards: minOthers(g, me), turns: g.turns, n: g.active().count, waited: mem.waited)
                if shouldCall(P, s, k) || g.turns > 14 * k.n { mem.waited = 0; return .yaniv }
                mem.waited += 1
            } else { mem.waited = 0 }
            mem.plan = plan(g, me, P, rnd)
            return .throwCards(mem.plan?.cards ?? [g.players[me].hand[0]])
        case .take:
            var from = mem.plan?.take ?? "deck"
            if from != "deck" && !Yaniv.takeable(g.prev).contains(from) { from = "deck" }
            if from == "deck" && g.deck.isEmpty && g.buried.isEmpty { from = Yaniv.takeable(g.prev).first ?? "deck" }
            return from == "deck" ? .takeDeck : .takeTable(from)
        case .slap:
            return rnd() < P.slap ? .slap : .noSlap
        default:
            return .noSlap
        }
    }
}
