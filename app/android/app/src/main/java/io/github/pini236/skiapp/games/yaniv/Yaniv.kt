package io.github.pini236.skiapp.games.yaniv

import org.json.JSONObject

/*
 * Yaniv with Assaf: the rules engine, plain Kotlin, no Android, no randomness, no clock.
 * It must give exactly the answers of tools/fixtures/yaniv-rules.json and yaniv-games.json (the reference is tools/yaniv/yaniv.js).
 * Cards are two-character codes: rank A 2-9 T J Q K + suit S H D C; the jokers are X1 and X2.
 */

data class YOpts(
    val handSize: Int = 5,          // 5 or 7
    val yanivAt: Int = 7,           // 7 or 5
    val penalty: Int = 30,
    val lowestZero: Boolean = true,
    val limit: Int = 200,           // 200 or 100
    val landings: String = "exact", // exact | fifties | off
    val slapdown: Boolean = true,
    val jokerInSets: Boolean = false,
    val openCard: Boolean = true,
) {
    companion object {
        fun from(o: JSONObject): YOpts {
            val d = YOpts()
            return YOpts(
                o.optInt("handSize", d.handSize), o.optInt("yanivAt", d.yanivAt), o.optInt("penalty", d.penalty),
                o.optBoolean("lowestZero", d.lowestZero), o.optInt("limit", d.limit), o.optString("landings", d.landings),
                o.optBoolean("slapdown", d.slapdown), o.optBoolean("jokerInSets", d.jokerInSets), o.optBoolean("openCard", d.openCard),
            )
        }
    }
}

/** A group on the table. [kind] is single, set or run; [by] is the seat that threw it (-1: the open card). */
class Throw(var kind: String, var cards: MutableList<String>, val by: Int)

class Stats { var roundsWon = 0; var yanivs = 0; var assafsCaught = 0; var assafsSuffered = 0; var landings = 0; var slapdowns = 0 }

class Seat { var hand: MutableList<String> = mutableListOf(); var total = 0; var out = false; val stats = Stats() }

enum class Phase { IDLE, THROW, TAKE, SLAP, REVEAL, GAMEOVER }

class Landing(val p: Int, val from: Int, val to: Int)

class Reveal(
    val caller: Int, val order: List<Int>, val hands: Map<Int, List<String>>?, val sums: Map<Int, Int>, val assaf: Boolean,
    val catchers: List<Int>, val lowest: List<Int>, val roundWinner: Int, val gains: Map<Int, Int>, val before: Map<Int, Int>,
    val after: Map<Int, Int>, val landings: List<Landing>, val out: List<Int>, val winner: Int?, val nextStarter: Int?,
)

sealed class Action {
    object Call : Action()
    class Throw(val cards: List<String>) : Action()
    class Take(val from: String) : Action()   // "deck" or a card code
    object Slap : Action()
    object NoSlap : Action()
}

sealed class Ev {
    class Thrown(val p: Int, val kind: String, val cards: List<String>) : Ev()
    class Reshuffle(val n: Int) : Ev()
    class Draw(val p: Int, val card: String) : Ev()
    class SlapWindow(val p: Int, val card: String) : Ev()
    class Pick(val p: Int, val card: String) : Ev()
    class Slapped(val p: Int, val card: String) : Ev()
    class Turn(val p: Int) : Ev()
    class Round(val r: Reveal) : Ev()
}

class YGame(val n: Int, val opts: YOpts = YOpts()) {
    val players = List(n) { Seat() }
    var round = 0
    var starter = 0
    var phase = Phase.IDLE
    var turn = 0
    var turns = 0
    var deck: MutableList<String> = mutableListOf()
    var prev: Throw? = null
    var cur: Throw? = null
    var buried: MutableList<String> = mutableListOf()
    var slapCard: String? = null
    var winner: Int? = null
    var last: Reveal? = null

    /** A comparable picture of the state (a refused move must not change it). */
    fun snapshot(): String = buildString {
        append(phase).append('|').append(turn).append('|').append(turns).append('|').append(deck).append('|').append(buried).append('|').append(slapCard)
        append('|').append(prev?.let { it.kind + it.cards }).append('|').append(cur?.let { it.kind + it.cards })
        players.forEach { append('|').append(it.hand).append(it.total).append(it.out) }
    }
}

object Yaniv {
    private const val RANKS = "A23456789TJQK"
    private const val SUITS = "SHDC"

    fun isJoker(c: String) = c[0] == 'X'
    fun rank(c: String) = if (isJoker(c)) 0 else RANKS.indexOf(c[0]) + 1
    fun suit(c: String): Char? = if (isJoker(c)) null else c[1]
    fun value(c: String) = rank(c).let { if (it > 10) 10 else it }
    fun sum(hand: List<String>) = hand.sumOf { value(it) }

    fun fullDeck(): List<String> {
        val d = ArrayList<String>(54)
        for (s in SUITS) for (r in RANKS) d.add("$r$s")
        d.add("X1"); d.add("X2"); return d
    }

    class Cls(val kind: String, val cards: List<String>)

    /** What a group of cards is: null (not a legal throw), or its kind with the cards in table order. */
    fun classify(cards: List<String>, o: YOpts = YOpts()): Cls? {
        val n = cards.size
        if (n == 0) return null
        if (cards.toSet().size != n) return null
        if (n == 1) return Cls("single", cards.toList())
        val jok = cards.filter(::isJoker).sorted()
        var nat = cards.filter { !isJoker(it) }
        val sameRank = nat.isNotEmpty() && nat.all { rank(it) == rank(nat[0]) }
        val bySuit = compareBy<String> { SUITS.indexOf(suit(it)!!) }
        if (sameRank && nat.size >= 2 && jok.isEmpty()) return Cls("set", nat.sortedWith(bySuit))
        if (o.jokerInSets && (sameRank || nat.isEmpty())) return Cls("set", nat.sortedWith(bySuit) + jok)
        if (n < 3 || nat.isEmpty()) return null
        if (!nat.all { suit(it) == suit(nat[0]) }) return null
        nat = nat.sortedBy { rank(it) }
        var gaps = 0
        for (i in 1 until nat.size) { val d = rank(nat[i]) - rank(nat[i - 1]); if (d < 1) return null; gaps += d - 1 }
        if (gaps > jok.size) return null
        val extra = jok.size - gaps
        val lowRoom = rank(nat[0]) - 1; val highRoom = 13 - rank(nat.last())
        if (extra > lowRoom + highRoom) return null
        val hi = minOf(extra, highRoom); val lo = extra - hi
        val out = ArrayList<String>(); var j = 0
        repeat(lo) { out.add(jok[j++]) }
        for (i in nat.indices) {
            if (i > 0) { var g = rank(nat[i]) - rank(nat[i - 1]) - 1; while (g > 0) { out.add(jok[j++]); g-- } }
            out.add(nat[i])
        }
        repeat(hi) { out.add(jok[j++]) }
        return Cls("run", out)
    }

    /** Which cards of the previous throw may be taken: from a row only its two ends, otherwise any card. */
    fun takeable(t: Throw?): List<String> {
        if (t == null || t.cards.isEmpty()) return emptyList()
        if (t.kind == "run" && t.cards.size > 1) return listOf(t.cards.first(), t.cards.last())
        return t.cards.toList()
    }

    /** Every legal throw in a hand (at most seven cards). */
    fun legalThrows(hand: List<String>, o: YOpts): List<Cls> {
        val res = ArrayList<Cls>(); val n = hand.size
        for (m in 1 until (1 shl n)) {
            val cs = ArrayList<String>(); for (i in 0 until n) if (m and (1 shl i) != 0) cs.add(hand[i])
            classify(cs, o)?.let { res.add(it) }
        }
        return res
    }

    fun throwsWith(hand: List<String>, sel: List<String>, o: YOpts) = legalThrows(hand, o).filter { t -> sel.all { it in t.cards } }

    /** The cards that could join the current choice. */
    fun joinable(hand: List<String>, sel: List<String>, o: YOpts): List<String> {
        val out = ArrayList<String>()
        throwsWith(hand, sel, o).forEach { t -> t.cards.forEach { if (it !in sel && it !in out) out.add(it) } }
        return out
    }

    /** The best group containing a card: sheds the most points; a tie goes to more cards. */
    fun bestThrowWith(hand: List<String>, card: String, o: YOpts): Cls? {
        var best: Cls? = null; var bs = -1
        throwsWith(hand, listOf(card), o).forEach { t ->
            val s = sum(t.cards)
            if (best == null || s > bs || (s == bs && t.cards.size > best!!.cards.size)) { best = t; bs = s }
        }
        return best
    }

    fun bestThrow(hand: List<String>, o: YOpts): Cls? {
        var best: Cls? = null; var bs = -1
        legalThrows(hand, o).forEach { t ->
            val s = sum(t.cards)
            if (best == null || s > bs || (s == bs && t.cards.size > best!!.cards.size)) { best = t; bs = s }
        }
        return best
    }

    fun active(g: YGame): List<Int> = (0 until g.n).filter { !g.players[it].out }
    fun nextActive(g: YGame, i: Int): Int {
        for (k in 1..g.n) { val j = (i + k) % g.n; if (!g.players[j].out) return j }
        return i
    }

    /** Deal a round. [deckOrder]: all 54 codes, index 0 is the top. One card at a time from the starter, then the open card. */
    fun deal(g: YGame, deckOrder: List<String>): YGame {
        check(g.phase == Phase.IDLE || g.phase == Phase.REVEAL) { "deal: a round is in play" }
        check(g.winner == null) { "deal: the game is over" }
        val d = deckOrder.toMutableList()
        check(d.size == 54 && d.toSet() == fullDeck().toSet()) { "deal: not a full deck" }
        if (g.players[g.starter].out) g.starter = nextActive(g, g.starter)
        active(g).forEach { g.players[it].hand = mutableListOf() }
        val order = ArrayList<Int>(); var i = g.starter
        do { order.add(i); i = nextActive(g, i) } while (i != g.starter)
        repeat(g.opts.handSize) { order.forEach { p -> g.players[p].hand.add(d.removeAt(0)) } }
        g.prev = if (g.opts.openCard) Throw("single", mutableListOf(d.removeAt(0)), -1) else null
        g.cur = null; g.buried = mutableListOf(); g.deck = d; g.slapCard = null; g.turn = g.starter; g.turns = 0
        g.phase = Phase.THROW; g.round++; g.last = null
        return g
    }

    fun canCall(g: YGame, p: Int) = g.phase == Phase.THROW && g.turn == p && sum(g.players[p].hand) <= g.opts.yanivAt

    fun canSlap(g: YGame, card: String): Boolean {
        val c = g.cur ?: return false
        if (!g.opts.slapdown || c.kind == "run" || isJoker(card)) return false
        val nat = c.cards.filter { !isJoker(it) }
        return nat.isNotEmpty() && rank(nat[0]) == rank(card)
    }

    private fun endTurn(g: YGame) {
        g.prev?.let { g.buried.addAll(it.cards) }
        g.prev = g.cur; g.cur = null; g.slapCard = null
        g.turn = nextActive(g, g.turn); g.turns++; g.phase = Phase.THROW
    }

    /**
     * One action of the player whose turn it is; returns what happened (for the screen). [reshuffle] is called only when the
     * deck is empty (the buried throws become the new deck). An illegal action throws and changes nothing.
     */
    fun apply(g: YGame, a: Action, reshuffle: ((List<String>) -> List<String>)? = null): List<Ev> {
        val p = g.turn; val pl = g.players[p]; val ev = ArrayList<Ev>()
        when (a) {
            is Action.Call -> {
                check(canCall(g, p)) { "yaniv: not allowed" }
                ev.add(Ev.Round(scoreRound(g, p))); return ev
            }
            is Action.Throw -> {
                check(g.phase == Phase.THROW) { "throw: wrong phase" }
                check(a.cards.all { it in pl.hand }) { "throw: not in hand" }
                val c = checkNotNull(classify(a.cards, g.opts)) { "throw: not a legal group" }
                check(!(c.cards.size == pl.hand.size && g.prev == null && g.deck.isEmpty() && g.buried.isEmpty())) { "throw: nothing to take" }
                pl.hand = pl.hand.filter { it !in c.cards }.toMutableList()
                g.cur = Throw(c.kind, c.cards.toMutableList(), p); g.phase = Phase.TAKE
                ev.add(Ev.Thrown(p, c.kind, c.cards)); return ev
            }
            is Action.Take -> {
                check(g.phase == Phase.TAKE) { "take: wrong phase" }
                if (a.from == "deck") {
                    if (g.deck.isEmpty()) {
                        check(g.buried.isNotEmpty()) { "take: the deck is empty, take from the table" }
                        val shuffled = (reshuffle ?: { x -> x.reversed() })(g.buried.toList())
                        g.deck = shuffled.toMutableList(); g.buried = mutableListOf()
                        ev.add(Ev.Reshuffle(g.deck.size))
                    }
                    val card = g.deck.removeAt(0); pl.hand.add(card)
                    ev.add(Ev.Draw(p, card))
                    if (canSlap(g, card)) { g.phase = Phase.SLAP; g.slapCard = card; ev.add(Ev.SlapWindow(p, card)); return ev }
                } else {
                    check(a.from in takeable(g.prev)) { "take: that card may not be taken" }
                    g.prev!!.cards = g.prev!!.cards.filter { it != a.from }.toMutableList()
                    pl.hand.add(a.from); ev.add(Ev.Pick(p, a.from))
                }
                endTurn(g); ev.add(Ev.Turn(g.turn)); return ev
            }
            is Action.Slap, is Action.NoSlap -> {
                check(g.phase == Phase.SLAP) { "slap: no window" }
                if (a is Action.Slap) {
                    val sc = g.slapCard!!
                    pl.hand = pl.hand.filter { it != sc }.toMutableList()
                    g.cur!!.cards.add(sc); g.cur!!.kind = "set"; pl.stats.slapdowns++
                    ev.add(Ev.Slapped(p, sc))
                }
                endTurn(g); ev.add(Ev.Turn(g.turn)); return ev
            }
        }
    }

    /** Where a total lands. Only a total that changed this round can land. */
    fun landing(total: Int, gain: Int, o: YOpts): Int {
        if (gain <= 0 || o.landings == "off") return total
        if (o.landings == "fifties") return if (total > 0 && total % 50 == 0) total - 50 else total
        if (total == o.limit) return o.limit / 2
        if (o.limit == 200 && total == 100) return 50
        return total
    }

    fun scoreRound(g: YGame, caller: Int): Reveal {
        val sums = HashMap<Int, Int>(); val hands = HashMap<Int, List<String>>()
        active(g).forEach { sums[it] = sum(g.players[it].hand); hands[it] = g.players[it].hand.toList() }
        return scoreFromSums(g, caller, sums, hands)
    }

    /** The call from the hand totals alone: all the real-cards scoreboard knows ([sums]: seat to the total of its hand). */
    fun scoreFromSums(g: YGame, caller: Int, sums: Map<Int, Int>, hands: Map<Int, List<String>>? = null): Reveal {
        val a = active(g); val o = g.opts
        val gains = HashMap<Int, Int>(); val before = HashMap<Int, Int>(); val after = HashMap<Int, Int>()
        val landings = ArrayList<Landing>(); val out = ArrayList<Int>()
        a.forEach { before[it] = g.players[it].total }
        val s = sums.getValue(caller); val others = ArrayList<Int>()
        var i = nextActive(g, caller)
        while (i != caller) { others.add(i); i = nextActive(g, i) }
        val catchers = others.filter { sums.getValue(it) <= s }; val assaf = catchers.isNotEmpty()
        val roundWinner: Int; var lowest: List<Int> = emptyList()
        if (!assaf) {
            gains[caller] = 0; others.forEach { gains[it] = sums.getValue(it) }; roundWinner = caller
            g.players[caller].stats.yanivs++
        } else {
            val low = others.minOf { sums.getValue(it) }
            lowest = others.filter { sums.getValue(it) == low }
            gains[caller] = s + o.penalty
            others.forEach { gains[it] = if (o.lowestZero && sums.getValue(it) == low) 0 else sums.getValue(it) }
            roundWinner = lowest[0]
            g.players[caller].stats.assafsSuffered++
            catchers.forEach { g.players[it].stats.assafsCaught++ }
        }
        g.players[roundWinner].stats.roundsWon++
        a.forEach { p ->
            val t = before.getValue(p) + gains.getValue(p); val l = landing(t, gains.getValue(p), o)
            if (l != t) { landings.add(Landing(p, t, l)); g.players[p].stats.landings++ }
            after[p] = l; g.players[p].total = l
        }
        a.forEach { if (after.getValue(it) > o.limit) { g.players[it].out = true; out.add(it) } }
        val left = active(g)
        if (left.size <= 1) {
            if (left.size == 1) g.winner = left[0]
            else {                                   // everyone passed the limit at once: the lowest total wins
                val best = a.minOf { after.getValue(it) }
                g.winner = if (roundWinner in a && after.getValue(roundWinner) == best) roundWinner else a.first { after.getValue(it) == best }
            }
            g.phase = Phase.GAMEOVER
        } else {
            g.phase = Phase.REVEAL
            g.starter = if (g.players[roundWinner].out) nextActive(g, roundWinner) else roundWinner
        }
        val r = Reveal(caller, listOf(caller) + others, hands, sums, assaf, catchers, lowest, roundWinner, gains, before, after, landings, out,
            g.winner, if (g.phase == Phase.GAMEOVER) null else g.starter)
        g.last = r
        return r
    }
}
