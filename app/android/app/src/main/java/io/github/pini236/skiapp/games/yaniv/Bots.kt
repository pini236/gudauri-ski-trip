package io.github.pini236.skiapp.games.yaniv

import kotlin.random.Random

/*
 * The rule-based bots of Yaniv: five personalities over one small evaluator (the reference is tools/yaniv/bots.js).
 * A bot sees only what a player at the table sees: its own hand, the open throws, how many cards each seat holds.
 * Bots are tuning, not contract: only the rules engine must match the fixtures. No bot claims to be AI in any text.
 */
class Persona(
    val id: String,
    private val keep: Double, private val rows: Double, private val low: Double, private val slap: Double, private val plain: Double,
    val thinkMs: IntRange,
    private val callIf: (s: Int, k: Knowledge) -> Boolean,
) {
    class Knowledge(val minCards: Int, val turns: Int, val n: Int, val waited: Int)

    /** What a hand is worth to keep: its points, minus most of what its best group will shed next turn, minus a little for near-rows. Lower is better. */
    private fun worth(hand: List<String>, keepV: Double): Double {
        val s = Yaniv.sum(hand); val best = Yaniv.bestThrow(hand, YOpts()); var near = 0.0
        for (i in hand.indices) {
            val a = hand[i]
            if (Yaniv.isJoker(a)) { near += 2; continue }
            for (j in i + 1 until hand.size) {
                val b = hand[j]; if (Yaniv.isJoker(b)) continue
                val d = Math.abs(Yaniv.rank(a) - Yaniv.rank(b))
                if (Yaniv.suit(a) == Yaniv.suit(b) && d in 1..2) near += (0.08 + 0.2 * rows) * (Yaniv.value(a) + Yaniv.value(b)) / d
            }
        }
        return s - minOf(0.9, keepV) * (best?.let { Yaniv.sum(it.cards) } ?: 0) - near
    }

    class Plan(val cards: List<String>, val take: String, val w: Double = 0.0)

    private fun plan(g: YGame, me: Int, rnd: Random): Plan {
        val hand = g.players[me].hand; val takes = Yaniv.takeable(g.prev)
        val deckOpen = g.deck.isNotEmpty() || g.buried.isNotEmpty()
        var minCards = 99; Yaniv.active(g).forEach { if (it != me) minCards = minOf(minCards, g.players[it].hand.size) }
        val hurry = if (minCards <= 2) 0.5 else 1.0
        val q = keep * hurry; val late = deckOpen && g.turns > 14 * Yaniv.active(g).size
        if (plain > 0 && rnd.nextDouble() < plain) {
            val hi = hand.sortedByDescending { Yaniv.value(it) }[0]
            return Plan(listOf(hi), if (deckOpen) "deck" else takes[0])
        }
        var best: Plan? = null
        Yaniv.legalThrows(hand, g.opts).forEach { t ->
            val rest = hand.filter { it !in t.cards }
            val opt = ArrayList<Pair<String, Double>>()
            if (deckOpen) opt.add("deck" to worth(rest, q) + 5.2)
            takes.forEach { c ->
                if (late) return@forEach
                var w = worth(rest + c, q)
                if (low > 0 && Yaniv.value(c) <= 3) w -= low * (4 - Yaniv.value(c))
                if (Yaniv.isJoker(c)) w -= 2
                opt.add(c to w)
            }
            opt.forEach { (from, w0) ->
                val w = w0 + rnd.nextDouble() * 0.01
                if (best == null || w < best!!.w) best = Plan(t.cards, from, w)
            }
        }
        return best ?: Plan(listOf(hand[0]), if (deckOpen) "deck" else takes[0])
    }

    /** One decision; [mem] is the bot's own small memory between its turns. */
    fun move(g: YGame, me: Int, rnd: Random, mem: Mem): Action {
        val pl = g.players[me]
        when (g.phase) {
            Phase.THROW -> {
                val s = Yaniv.sum(pl.hand)
                if (s <= g.opts.yanivAt) {
                    var minCards = 99; Yaniv.active(g).forEach { if (it != me) minCards = minOf(minCards, g.players[it].hand.size) }
                    val k = Knowledge(minCards, g.turns, Yaniv.active(g).size, mem.waited)
                    if (callIf(s, k) || g.turns > 14 * k.n) { mem.waited = 0; return Action.Call }
                    mem.waited++
                } else mem.waited = 0
                val p = plan(g, me, rnd); mem.plan = p
                return Action.Throw(p.cards)
            }
            Phase.TAKE -> {
                var from = mem.plan?.take ?: "deck"
                if (from != "deck" && from !in Yaniv.takeable(g.prev)) from = "deck"
                if (from == "deck" && g.deck.isEmpty() && g.buried.isEmpty()) from = Yaniv.takeable(g.prev)[0]
                return Action.Take(from)
            }
            Phase.SLAP -> return if (rnd.nextDouble() < slap) Action.Slap else Action.NoSlap
            else -> error("bot: nothing to do")
        }
    }

    class Mem { var waited = 0; var plan: Plan? = null }

    companion object {
        val ALL: Map<String, Persona> = listOf(
            Persona("kudebi", 0.35, 0.0, 0.0, 0.9, 0.0, 380..650) { _, _ -> true },
            Persona("soliko", 0.9, 0.2, 0.3, 0.65, 0.0, 800..1250) { s, k -> s <= 3 || (s <= 5 && k.minCards >= 3 && k.turns < 5 * k.n) || k.turns > 12 * k.n },
            Persona("sadzele", 0.8, 0.0, 1.0, 0.75, 0.0, 900..1500) { s, k -> s <= 2 || (s <= 4 && k.waited >= 3) || k.waited >= 6 },
            Persona("pirveli", 0.55, 0.0, 0.0, 0.4, 0.18, 600..1000) { s, k -> s <= 5 || k.waited >= 2 },
            Persona("shino", 0.85, 0.9, 0.0, 0.5, 0.0, 700..1150) { s, k -> (if (k.minCards >= 3) s <= 6 else s <= 3) || k.waited >= 4 },
        ).associateBy { it.id }
        /** Order of joining a table. */
        val ORDER = listOf("kudebi", "soliko", "sadzele", "pirveli", "shino")
    }
}
