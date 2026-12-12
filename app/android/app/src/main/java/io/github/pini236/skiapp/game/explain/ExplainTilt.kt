package io.github.pini236.skiapp.game.explain

import kotlin.math.abs

/**
 * The forehead mode's tilt, a pure state machine (docs/handoff/2026-12-03-games-explain-design/HANDOFF.md, section 3, rule 11).
 * n is the vertical part of the screen's outward normal: -1 the screen faces the floor, +1 the ceiling.
 * Ready when |n| stays under 0.25 for 0.9 s; correct when n goes under -0.52, skip over 0.52; armed again at |n| under 0.28;
 * at least 420 ms between two results.
 */
class ExplainTilt {
    enum class Event { READY, CORRECT, SKIP }

    var ready = false; private set
    private var armed = true
    private var levelSince = -1L
    private var lastResult = Long.MIN_VALUE / 2

    fun reset() { ready = false; armed = true; levelSince = -1L; lastResult = Long.MIN_VALUE / 2 }

    fun update(n: Float, nowMs: Long): Event? {
        if (!ready) {
            if (abs(n) < 0.25f) {
                if (levelSince < 0) levelSince = nowMs
                if (nowMs - levelSince >= 900) { ready = true; armed = true; lastResult = nowMs; return Event.READY }
            } else levelSince = -1L
            return null
        }
        if (!armed) { if (abs(n) < 0.28f) armed = true; return null }
        if (nowMs - lastResult < 420) return null
        if (n < -0.52f) { armed = false; lastResult = nowMs; return Event.CORRECT }
        if (n > 0.52f) { armed = false; lastResult = nowMs; return Event.SKIP }
        return null
    }
}
