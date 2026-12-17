package io.github.pini236.skiapp.live

import kotlin.math.abs
import kotlin.math.hypot

/**
 * Where member circles, stacks and names go on the mountain (tools/peoplemarks/rules.js; fixture
 * tools/fixtures/people-marks.json, words in tools/fixtures/README.md "People on the mountain"). Screen px.
 */
object PeopleMarks {
    const val STALE_S = 60L; const val GONE_S = 600L
    const val ME_R = 24f; const val SLIDE = 20f; const val TOUCH = 30f
    const val NW = 90f; const val NH = 22f; const val NDY = 26f

    data class In(val id: String, val x: Float, val y: Float, val ageS: Long)
    data class Box(val x: Float, val y: Float, val w: Float, val h: Float)
    data class Mark(val front: String, val ids: List<String>, val x: Float, val y: Float, val stale: Boolean, val slid: Boolean, val named: Boolean) {
        val n: Int get() = ids.size
    }
    data class Out(val marks: List<Mark>, val order: List<String>, val off: List<String>, val gone: List<String>)

    private fun r1(v: Float) = (Math.round(v * 10.0) / 10.0).toFloat()
    private fun hit(a: Box, b: Box) = abs(a.x - b.x) < (a.w + b.w) / 2 && abs(a.y - b.y) < (a.h + b.h) / 2

    private class P(val id: String, val x: Float, val y: Float, val stale: Boolean, val slid: Boolean)

    fun place(x0: Float, y0: Float, x1: Float, y1: Float, centreX: Float, centreY: Float, meX: Float?, meY: Float?,
              members: List<In>, blocks: List<Box> = emptyList()): Out {
        val gone = ArrayList<String>(); val off = ArrayList<String>(); val live = ArrayList<P>()
        for (m in members) {
            if (m.ageS >= GONE_S) { gone += m.id; continue }
            var x = m.x; var y = m.y; var slid = false
            if (meX != null && meY != null) {
                val d = hypot(x - meX, y - meY)
                if (d < ME_R) {
                    val ux = if (d > 0f) (x - meX) / d else 1f; val uy = if (d > 0f) (y - meY) / d else 0f
                    x = r1(x + ux * SLIDE); y = r1(y + uy * SLIDE); slid = true
                }
            }
            if (x < x0 || x > x1 || y < y0 || y > y1) { off += m.id; continue }
            live += P(m.id, x, y, m.ageS > STALE_S, slid)
        }
        fun dc(p: P) = hypot(p.x - centreX, p.y - centreY)
        live.sortWith(compareBy<P>({ dc(it) }, { it.id }))
        val left = live.toMutableList(); val marks = ArrayList<Mark>(); val boxes = blocks.toMutableList()
        while (left.isNotEmpty()) {
            val seed = left[0]
            val g = left.filter { hypot(it.x - seed.x, it.y - seed.y) < TOUCH }
            left.removeAll(g)
            val box = Box(r1(seed.x), r1(seed.y) + NDY, NW, NH)
            val named = boxes.none { hit(it, box) }
            if (named) boxes += box
            marks += Mark(seed.id, g.map { it.id }, r1(seed.x), r1(seed.y), g.all { it.stale }, seed.slid, named)
        }
        val order = marks.sortedWith(compareBy<Mark>({ if (it.stale) 0 else 1 }, { it.y }, { it.front })).map { it.front }.toMutableList()
        if (meX != null) order += "me"
        return Out(marks, order, off, gone)
    }

}
