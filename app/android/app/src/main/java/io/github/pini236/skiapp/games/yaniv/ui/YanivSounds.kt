package io.github.pini236.skiapp.games.yaniv.ui

import android.content.Context
import io.github.pini236.skiapp.fx.Synth
import io.github.pini236.skiapp.fx.Synth.Filter

/**
 * The sounds of Yaniv (design/games-yaniv/SOUND.md), made on the phone by [Synth] (the app's own synthesis, no files, so no
 * asset budget and no licence beyond ours: listed in licenses/sounds.md). Stand-ins for a recorded set. Off with the settings'
 * sound switch (Synth checks it). Every sound has a visible twin, so nothing depends on hearing.
 */
class YanivSounds(context: Context) {
    private val s = Synth(context)

    fun pick() = s.grain(0.0, .03, .22f, Filter.HIGH, 3000.0, 1.0)
    fun join() { pick(); s.tone(0.0, 880.0, 880.0, .16, .1f, tri = true) }
    fun putBack() = s.grain(0.0, .04, .15f, Filter.BAND, 1500.0, 1.0)
    fun deal(i: Int) = s.grain(0.0, .08, .18f, Filter.BAND, 2000.0 + i * 60, 1.0)
    fun put(cards: Int) {
        s.tone(0.0, 150.0, 68.0, .1, .5f); s.grain(0.0, .08, .3f, Filter.BAND, 1500.0, 1.0)
        if (cards > 1) s.grain(.06, .09, .15f, Filter.HIGH, 2600.0, 1.0)
    }
    fun take() { s.grain(0.0, .06, .22f, Filter.BAND, 2200.0, 1.0); s.grain(.07, .05, .14f, Filter.BAND, 1200.0, 1.0) }
    fun shuffle() { for (i in 0 until 14) s.grain(i * .022, .02, .12f, Filter.HIGH, 2500.0 + i * 90, 1.0) }
    fun slapOpen() { s.tone(0.0, 659.0, 659.0, .2, .14f, tri = true); s.tone(.09, 880.0, 880.0, .2, .14f, tri = true) }
    fun clockTick(last: Boolean) = s.tone(0.0, 440.0, 440.0, .035, if (last) .3f else .18f, tri = true)
    fun slap() { s.grain(0.0, .16, .5f, Filter.HIGH, 1800.0, .7); s.tone(0.0, 125.0, 48.0, .16, .6f) }
    fun callNotes() { s.tone(0.0, 587.0, 587.0, .5, .16f, tri = true); s.tone(.12, 740.0, 740.0, .5, .16f, tri = true); s.tone(.24, 880.0, 880.0, .7, .16f, tri = true) }
    fun stamp() { s.tone(0.0, 330.0, 170.0, .06, .6f); s.grain(0.0, .03, .4f, Filter.HIGH, 2000.0, 1.0) }
    fun flipTick(sum: Int) = s.tone(0.0, 520.0 + 16 * sum, 520.0 + 16 * sum, .04, .2f)
    fun heart() { s.tone(0.0, 62.0, 50.0, .2, .4f); s.tone(.22, 58.0, 45.0, .2, .4f) }
    fun assaf() {
        s.tone(0.0, 128.0, 40.0, .8, .9f); s.tone(0.0, 293.0, 55.0, 1.0, .3f, saw = true, band = 400.0, q = 1.0)
        s.tone(0.0, 587.0, 110.0, .8, .22f, tri = true); s.grain(0.0, .3, .5f, Filter.LOW, 400.0, .7)
    }
    fun secondCatcher() = s.tone(0.0, 140.0, 52.0, .2, .6f)
    fun thirtyTick(i: Int) = s.tone(0.0, 440.0, 440.0, .04, if (i == 5) .3f else .15f)
    fun safe() { listOf(587.0, 740.0, 880.0, 1175.0).forEachIndexed { i, f -> s.tone(i * .13, f, f, .8, .15f, tri = true) } }
    fun landingBell() { s.tone(0.0, 1175.0, 1175.0, .6, .16f, tri = true); s.tone(.02, 880.0, 880.0, .6, .14f, tri = true) }
    fun out() = s.tone(0.0, 196.0, 82.0, .7, .4f)
    fun win() { listOf(293.0, 440.0, 587.0, 740.0, 880.0, 1175.0).forEachIndexed { i, f -> s.tone(i * .22, f, f, .9, .15f, tri = true) } }
    fun lose() { listOf(440.0, 370.0, 293.0).forEachIndexed { i, f -> s.tone(i * .3, f, f, .6, .15f, tri = true) } }
    fun sheet() = s.swish()
    fun zero() = s.tone(0.0, 880.0, 880.0, .16, .12f, tri = true)

    // the number wheels (SOUND.md rows wheel.tick, wheel.tok, wheel.stop, wheel.back, wheel.ten, wheel.lock)
    fun wheelTick(k: Int) { s.grain(0.0, .012, .18f, Filter.HIGH, 3000.0, 1.0); s.tone(0.0, 700.0 + 7 * k, 480.0 + 7 * k, .012, .1f) }
    fun wheelDown(k: Int) { s.grain(0.0, .012, .1f, Filter.HIGH, 2600.0, 1.0); s.tone(0.0, (640.0 - 9 * k).coerceAtLeast(260.0), 260.0, .012, .08f) }
    fun wheelTok() = s.tone(0.0, 330.0, 190.0, .05, .3f)
    fun wheelStop() { s.tone(0.0, 215.0, 96.0, .09, .5f); s.grain(.07, .01, .1f, Filter.HIGH, 3000.0, 1.0) }
    fun wheelTen(k: Int) = s.tone(0.0, 150.0, 58.0, .16, (.5f + .15f * k).coerceAtMost(.9f))
    fun wheelLock() { s.tone(0.0, 180.0, 70.0, .12, .5f); s.tone(.1, 180.0, 70.0, .12, .5f) }
}
