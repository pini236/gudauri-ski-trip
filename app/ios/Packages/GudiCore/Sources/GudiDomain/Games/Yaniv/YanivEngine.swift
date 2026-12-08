import Foundation

/// Yaniv with Assaf: the rules engine, a port of the reference `tools/yaniv/yaniv.js` and checked against the shared
/// fixtures (`tools/fixtures/yaniv-*.json`) by `YanivFixtureTests`. Pure: no randomness inside (the deck order and the
/// reshuffle come from outside), no time. Cards are two-character codes: rank `A 2..9 T J Q K` and suit `S H D C`; the
/// jokers are `X1` and `X2`. A refused action throws and changes nothing.
public enum Yaniv {
    public typealias Card = String

    public static let ranks = Array("A23456789TJQK")
    public static let suits = Array("SHDC")

    public enum Landings: String, Codable, Sendable { case exact, fifties, off }

    public struct Options: Equatable, Codable, Sendable {
        public var handSize = 5
        public var yanivAt = 7
        public var penalty = 30
        public var lowestZero = true
        public var limit = 200
        public var landings = Landings.exact
        public var slapdown = true
        public var jokerInSets = false
        public var openCard = true
        public init() {}
        /// From the fixtures' JSON: every key is optional.
        public init(json d: [String: Any]) {
            if let v = d["handSize"] as? Int { handSize = v }
            if let v = d["yanivAt"] as? Int { yanivAt = v }
            if let v = d["penalty"] as? Int { penalty = v }
            if let v = d["lowestZero"] as? Bool { lowestZero = v }
            if let v = d["limit"] as? Int { limit = v }
            if let v = d["landings"] as? String, let l = Landings(rawValue: v) { landings = l }
            if let v = d["slapdown"] as? Bool { slapdown = v }
            if let v = d["jokerInSets"] as? Bool { jokerInSets = v }
            if let v = d["openCard"] as? Bool { openCard = v }
        }
    }

    // MARK: cards

    public static func isJoker(_ c: Card) -> Bool { c.first == "X" }
    /// 1 to 13; the joker 0.
    public static func rank(_ c: Card) -> Int {
        guard let f = c.first, !isJoker(c), let i = ranks.firstIndex(of: f) else { return 0 }
        return i + 1
    }
    public static func suit(_ c: Card) -> Character? { isJoker(c) ? nil : c.last }
    /// Ace 1, 2 to 10 as printed, J Q K 10, the joker 0.
    public static func value(_ c: Card) -> Int { min(10, rank(c)) }
    public static func sum(_ hand: [Card]) -> Int { hand.reduce(0) { $0 + value($1) } }
    public static func fullDeck() -> [Card] {
        var d: [Card] = []
        for s in suits { for r in ranks { d.append(String(r) + String(s)) } }
        return d + ["X1", "X2"]
    }
    private static func suitIndex(_ c: Card) -> Int { suit(c).flatMap { suits.firstIndex(of: $0) } ?? -1 }

    // MARK: what a group of cards is

    public enum Kind: String, Codable, Sendable { case single, set, run }
    public struct Group: Equatable, Codable, Sendable {
        public var kind: Kind
        public var cards: [Card]
        public var by: Int
        public init(kind: Kind, cards: [Card], by: Int = -1) { self.kind = kind; self.cards = cards; self.by = by }
    }

    /// nil (not a legal throw), or the group with its cards in table order. A row is three or more in one suit, the ace low only
    /// (A 2 3, never Q K A); a joker fills a gap or stands at an end; spare jokers go to the high end first.
    public static func classify(_ cards: [Card], _ opts: Options = Options()) -> Group? {
        let n = cards.count
        if n == 0 { return nil }
        if Set(cards).count != n { return nil }
        if n == 1 { return Group(kind: .single, cards: cards) }
        let jok = cards.filter(isJoker).sorted()
        var nat = cards.filter { !isJoker($0) }
        let sameRank = !nat.isEmpty && nat.allSatisfy { rank($0) == rank(nat[0]) }
        if sameRank && nat.count >= 2 && jok.isEmpty { return Group(kind: .set, cards: nat.sorted { suitIndex($0) < suitIndex($1) }) }
        if opts.jokerInSets && (sameRank || nat.isEmpty) { return Group(kind: .set, cards: nat.sorted { suitIndex($0) < suitIndex($1) } + jok) }
        if n < 3 || nat.isEmpty { return nil }
        if !nat.allSatisfy({ suit($0) == suit(nat[0]) }) { return nil }
        nat.sort { rank($0) < rank($1) }
        var gaps = 0
        for i in 1..<nat.count {
            let d = rank(nat[i]) - rank(nat[i - 1])
            if d < 1 { return nil }
            gaps += d - 1
        }
        if gaps > jok.count { return nil }
        let extra = jok.count - gaps, lowRoom = rank(nat[0]) - 1, highRoom = 13 - rank(nat[nat.count - 1])
        if extra > lowRoom + highRoom { return nil }
        let hi = min(extra, highRoom), lo = extra - hi
        var out: [Card] = [], j = 0
        for _ in 0..<lo { out.append(jok[j]); j += 1 }
        for i in 0..<nat.count {
            if i > 0 { for _ in 0..<(rank(nat[i]) - rank(nat[i - 1]) - 1) { out.append(jok[j]); j += 1 } }
            out.append(nat[i])
        }
        for _ in 0..<hi { out.append(jok[j]); j += 1 }
        return Group(kind: .run, cards: out)
    }

    /// The cards of the previous player's throw that may be taken: from a row only its two ends, otherwise any card.
    public static func takeable(_ g: Group?) -> [Card] {
        guard let g, !g.cards.isEmpty else { return [] }
        if g.kind == .run && g.cards.count > 1 { return [g.cards[0], g.cards[g.cards.count - 1]] }
        return g.cards
    }

    /// Every legal throw in a hand (at most seven cards: at most 127 subsets).
    public static func legalThrows(_ hand: [Card], _ opts: Options = Options()) -> [Group] {
        var res: [Group] = []
        let n = hand.count
        if n == 0 { return res }
        for m in 1..<(1 << n) {
            var cs: [Card] = []
            for i in 0..<n where m & (1 << i) != 0 { cs.append(hand[i]) }
            if let c = classify(cs, opts) { res.append(c) }
        }
        return res
    }
    fileprivate static func contains(_ big: [Card], _ small: [Card]) -> Bool { small.allSatisfy { big.contains($0) } }
    /// The legal throws that contain every card of `sel` (which may itself not be a throw yet).
    public static func throwsWith(_ hand: [Card], _ sel: [Card], _ opts: Options = Options()) -> [Group] {
        legalThrows(hand, opts).filter { contains($0.cards, sel) }
    }
    /// The cards that could join the current choice.
    public static func joinable(_ hand: [Card], _ sel: [Card], _ opts: Options = Options()) -> [Card] {
        var out: [Card] = []
        for t in throwsWith(hand, sel, opts) { for c in t.cards where !sel.contains(c) && !out.contains(c) { out.append(c) } }
        return out
    }
    /// The throw that sheds the most points; a tie goes to more cards.
    public static func bestThrow(_ hand: [Card], _ opts: Options = Options()) -> Group? { best(legalThrows(hand, opts)) }
    public static func bestThrowWith(_ hand: [Card], _ card: Card, _ opts: Options = Options()) -> Group? { best(throwsWith(hand, [card], opts)) }
    private static func best(_ ts: [Group]) -> Group? {
        var b: (s: Int, t: Group)?
        for t in ts {
            let s = sum(t.cards)
            if b == nil || s > b!.s || (s == b!.s && t.cards.count > b!.t.cards.count) { b = (s, t) }
        }
        return b?.t
    }

    // MARK: the game

    public enum Phase: String, Codable, Sendable { case idle, throwing = "throw", take, slap, reveal, gameover }

    public struct Stats: Equatable, Codable, Sendable {
        public var roundsWon = 0, yanivs = 0, assafsCaught = 0, assafsSuffered = 0, landings = 0, slapdowns = 0
    }
    public struct Player: Equatable, Codable, Sendable {
        public var hand: [Card] = []
        public var total = 0
        public var out = false
        public var stats = Stats()
    }
    public struct Landing: Equatable, Codable, Sendable { public var p: Int; public var from: Int; public var to: Int }

    public enum Action: Equatable, Sendable { case yaniv, throwCards([Card]), takeDeck, takeTable(Card), slap, noSlap }

    /// The result of a call; per seat dictionaries hold only the seats that played this round.
    public struct Reveal: Equatable, Codable, Sendable {
        public var caller = 0
        public var order: [Int] = []
        public var hands: [Int: [Card]] = [:]
        public var sums: [Int: Int] = [:]
        public var assaf = false
        public var catchers: [Int] = []
        public var lowest: [Int] = []
        public var roundWinner = 0
        public var gains: [Int: Int] = [:]
        public var before: [Int: Int] = [:]
        public var after: [Int: Int] = [:]
        public var landings: [Landing] = []
        public var out: [Int] = []
        public var winner: Int?
        public var nextStarter: Int?
    }

    public enum Event: Equatable, Sendable {
        case thrown(p: Int, kind: Kind, cards: [Card])
        case reshuffle(n: Int)
        case draw(p: Int, card: Card)
        case slapWindow(p: Int, card: Card)
        case pick(p: Int, card: Card)
        case slapped(p: Int, card: Card)
        case turn(p: Int)
        case reveal(Reveal)
    }

    public struct Refused: Error, Equatable { public var why: String }

    public struct Game: Equatable, Codable, Sendable {
        public var opts: Options
        public var n: Int
        public var players: [Player]
        public var round = 0
        public var starter = 0
        public var phase = Phase.idle
        public var turn = 0
        public var turns = 0
        public var deck: [Card] = []
        public var prev: Group?
        public var cur: Group?
        public var buried: [Card] = []
        public var slapCard: Card?
        public var winner: Int?
        public var last: Reveal?

        public init(players n: Int, opts: Options = Options()) {
            self.opts = opts; self.n = n
            players = Array(repeating: Player(), count: n)
        }

        public func active() -> [Int] { (0..<n).filter { !players[$0].out } }
        public func nextActive(_ i: Int) -> Int {
            for k in 1...n { let j = (i + k) % n; if !players[j].out { return j } }
            return i
        }

        /// Deal a round: `deckOrder` is all 54 codes, index 0 the top. One card at a time from the starter, then one open card.
        public mutating func deal(_ deckOrder: [Card]) throws {
            if phase != .idle && phase != .reveal { throw Refused(why: "deal: a round is in play") }
            if winner != nil { throw Refused(why: "deal: the game is over") }
            let full = Yaniv.fullDeck()
            if deckOrder.count != 54 || !full.allSatisfy({ deckOrder.contains($0) }) { throw Refused(why: "deal: not a full deck") }
            var d = deckOrder
            if players[starter].out { starter = nextActive(starter) }
            for p in active() { players[p].hand = [] }
            var order: [Int] = [], i = starter
        repeat { order.append(i); i = nextActive(i) } while i != starter
            for _ in 0..<opts.handSize { for p in order { players[p].hand.append(d.removeFirst()) } }
            prev = opts.openCard ? Group(kind: .single, cards: [d.removeFirst()], by: -1) : nil
            cur = nil; buried = []; deck = d; slapCard = nil; turn = starter; turns = 0
            phase = .throwing; round += 1; last = nil
        }

        public func canCall(_ p: Int) -> Bool { phase == .throwing && turn == p && Yaniv.sum(players[p].hand) <= opts.yanivAt }
        public func canSlap(_ card: Card) -> Bool {
            guard opts.slapdown, let cur, cur.kind != .run, !Yaniv.isJoker(card) else { return false }
            guard let first = cur.cards.first(where: { !Yaniv.isJoker($0) }) else { return false }
            return Yaniv.rank(first) == Yaniv.rank(card)
        }
        private mutating func endTurn() {
            if let prev { buried += prev.cards }
            prev = cur; cur = nil; slapCard = nil
            turn = nextActive(turn); turns += 1; phase = .throwing
        }

        /// One action of the player whose turn it is. `reshuffle` is called only when the deck is empty: the buried throws
        /// become the new deck. An illegal action throws and changes nothing.
        @discardableResult
        public mutating func apply(_ a: Action, reshuffle: ([Card]) -> [Card] = { Array($0.reversed()) }) throws -> [Event] {
            let p = turn
            var ev: [Event] = []
            switch a {
            case .yaniv:
                if !canCall(p) { throw Refused(why: "yaniv: not allowed") }
                return [.reveal(scoreRound(caller: p))]
            case .throwCards(let cards):
                if phase != .throwing { throw Refused(why: "throw: wrong phase") }
                if !Yaniv.contains(players[p].hand, cards) { throw Refused(why: "throw: not in hand") }
                guard let c = Yaniv.classify(cards, opts) else { throw Refused(why: "throw: not a legal group") }
                if c.cards.count == players[p].hand.count && prev == nil && deck.isEmpty && buried.isEmpty { throw Refused(why: "throw: nothing to take") }
                players[p].hand = players[p].hand.filter { !c.cards.contains($0) }
                cur = Group(kind: c.kind, cards: c.cards, by: p); phase = .take
                ev.append(.thrown(p: p, kind: c.kind, cards: c.cards))
                return ev
            case .takeDeck:
                if phase != .take { throw Refused(why: "take: wrong phase") }
                if deck.isEmpty && buried.isEmpty { throw Refused(why: "take: the deck is empty, take from the table") }
                if deck.isEmpty {
                    let fresh = reshuffle(buried)
                    if fresh.isEmpty { throw Refused(why: "take: the reshuffle gave no cards") }
                    deck = fresh; buried = []
                    ev.append(.reshuffle(n: deck.count))
                }
                let card = deck.removeFirst(); players[p].hand.append(card)
                ev.append(.draw(p: p, card: card))
                if canSlap(card) { phase = .slap; slapCard = card; ev.append(.slapWindow(p: p, card: card)); return ev }
            case .takeTable(let card):
                if phase != .take { throw Refused(why: "take: wrong phase") }
                if !Yaniv.takeable(prev).contains(card) { throw Refused(why: "take: that card may not be taken") }
                prev?.cards.removeAll { $0 == card }
                players[p].hand.append(card); ev.append(.pick(p: p, card: card))
            case .slap, .noSlap:
                if phase != .slap { throw Refused(why: "slap: no window") }
                if a == .slap, let s = slapCard {
                    players[p].hand.removeAll { $0 == s }
                    cur?.cards.append(s); cur?.kind = .set; players[p].stats.slapdowns += 1
                    ev.append(.slapped(p: p, card: s))
                }
            }
            endTurn(); ev.append(.turn(p: turn))
            return ev
        }
    }

    /// Where a total lands. Only a total that changed this round can land.
    public static func landing(_ total: Int, _ gain: Int, _ o: Options) -> Int {
        if gain <= 0 || o.landings == .off { return total }
        if o.landings == .fifties { return (total > 0 && total % 50 == 0) ? total - 50 : total }
        if total == o.limit { return o.limit / 2 }
        if o.limit == 200 && total == 100 { return 50 }
        return total
    }

}

extension Yaniv.Game {
    /// The call. Scores the round, applies the landings, puts out whoever passed the limit, names the next starter and, when
    /// one player is left, the winner.
    public mutating func scoreRound(caller: Int) -> Yaniv.Reveal {
        var sums: [Int: Int] = [:], hands: [Int: [Yaniv.Card]] = [:]
        for p in active() { sums[p] = Yaniv.sum(players[p].hand); hands[p] = players[p].hand }
        var r = scoreFromSums(caller: caller, sums: sums)
        r.hands = hands; last = r
        return r
    }

    /// The same, from the hand totals alone: all the real-cards scoreboard knows (`sums`: seat to the total of its hand).
    public mutating func scoreFromSums(caller: Int, sums: [Int: Int]) -> Yaniv.Reveal {
        let a = active(), o = opts
        var gains: [Int: Int] = [:], before: [Int: Int] = [:], after: [Int: Int] = [:]
        var landings: [Yaniv.Landing] = [], out: [Int] = [], lowest: [Int] = []
        for p in a { before[p] = players[p].total }
        let s = sums[caller] ?? 0
        var others: [Int] = [], i = nextActive(caller)
        while i != caller { others.append(i); i = nextActive(i) }          // in turn order after the caller
        let catchers = others.filter { (sums[$0] ?? Int.max) <= s }
        let assaf = !catchers.isEmpty
        var roundWinner = caller
        if !assaf {
            gains[caller] = 0
            for p in others { gains[p] = sums[p] ?? 0 }
            players[caller].stats.yanivs += 1
        } else {
            let low = others.map { sums[$0] ?? 0 }.min() ?? 0
            lowest = others.filter { (sums[$0] ?? 0) == low }
            gains[caller] = s + o.penalty
            for p in others { gains[p] = (o.lowestZero && (sums[p] ?? 0) == low) ? 0 : (sums[p] ?? 0) }
            roundWinner = lowest[0]
            players[caller].stats.assafsSuffered += 1
            for p in catchers { players[p].stats.assafsCaught += 1 }
        }
        players[roundWinner].stats.roundsWon += 1
        for p in a {
            let t = (before[p] ?? 0) + (gains[p] ?? 0), l = Yaniv.landing(t, gains[p] ?? 0, o)
            if l != t { landings.append(Yaniv.Landing(p: p, from: t, to: l)); players[p].stats.landings += 1 }
            after[p] = l; players[p].total = l
        }
        for p in a where (after[p] ?? 0) > o.limit { players[p].out = true; out.append(p) }
        let left = active()
        if left.count <= 1 {
            if left.count == 1 { winner = left[0] } else {                  // everyone passed the limit at once: the lowest total wins
                let best = a.compactMap { after[$0] }.min() ?? 0
                winner = (a.contains(roundWinner) && after[roundWinner] == best) ? roundWinner : a.first { after[$0] == best }
            }
            phase = .gameover
        } else {
            phase = .reveal
            starter = players[roundWinner].out ? nextActive(roundWinner) : roundWinner
        }
        var r = Yaniv.Reveal()
        r.caller = caller; r.order = [caller] + others; r.sums = sums; r.assaf = assaf; r.catchers = catchers; r.lowest = lowest
        r.roundWinner = roundWinner; r.gains = gains; r.before = before; r.after = after; r.landings = landings; r.out = out
        r.winner = winner; r.nextStarter = phase == .gameover ? nil : starter
        last = r
        return r
    }
}

// MARK: shuffling

extension Yaniv {
    /// A repeatable generator for tests (mulberry32, the reference's `rng`); the app seeds `GameRandom` from secure random.
    public struct Mulberry: Sendable {
        var s: UInt32
        public init(seed: UInt32) { s = seed }
        public mutating func next() -> Double {
            s = s &+ 0x6D2B_79F5
            var t = s
            t = (t ^ (t >> 15)) &* (t | 1)
            t ^= t &+ ((t ^ (t >> 7)) &* (t | 61))
            return Double(t ^ (t >> 14)) / 4_294_967_296.0
        }
    }
    /// Fisher-Yates with an injected generator (`rnd` returns 0 ..< 1).
    public static func shuffle(_ cards: [Card], _ rnd: () -> Double) -> [Card] {
        var d = cards
        if d.count < 2 { return d }
        for i in stride(from: d.count - 1, to: 0, by: -1) { d.swapAt(i, min(i, Int(rnd() * Double(i + 1)))) }
        return d
    }
}
