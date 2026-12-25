package io.github.pini236.skiapp.redesign

import io.github.pini236.skiapp.dayrec.ui.DayModel
import org.json.JSONObject
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.ZoneId
import java.util.TimeZone

/** The day screen over the recordings of a date: every case of tools/fixtures/day-screen.json (tools/dayrec/dayscreen.py). */
class DayScreenTest {
    private val fx = RuleFixture.load("day-screen")
    private val tol = fx.getDouble("tol")
    private val phone = TimeZone.getDefault()
    @After fun back() = TimeZone.setDefault(phone)

    private fun JSONObject.lng(k: String) = if (isNull(k)) null else getLong(k)
    private fun JSONObject.dbl(k: String) = if (isNull(k)) null else getDouble(k)

    private fun rec(o: JSONObject) = DaysByDate.Rec(o.getString("id"), o.getLong("start"), o.lng("first"), o.lng("end"), o.str("tz"),
        DaysByDate.State.valueOf(o.getString("state").uppercase()), o.getBoolean("inside"), o.getInt("descents"), o.getDouble("drop_m"), o.getDouble("dist_m"), o.dbl("max_kmh"),
        o.lng("cut_at"), o.getBoolean("record"))

    /** One recording's rows, through the same model and rules as its own page. */
    private fun rowsOf(result: JSONObject, topAt: Long?): List<DayTimelineRules.Row> {
        val lifts = DayScreen.segsOf(result).filter { it.optString("type") == "lift" }
            .map { DayTimelineRules.LiftIn(it.getLong("t0"), it.getString("name"), null, ((it.getLong("t1") - it.getLong("t0")) / 60_000L).toInt(), it.dbl("rise_m")) }
        return DayTimelineRules.rows(DayModel.build(result, ZoneId.of("Asia/Tbilisi")).chapters.flatMap { it.items }, lifts, { 0 }, topAt, { null }) { _, l -> DayTimelineRules.BreakKind.Bench(l) }
    }

    private fun text(r: DayScreen.Row): String = when (r) {
        is DayScreen.Seam -> "seam ${r.t} ${r.at} ${r.to} ${r.minutes} ${r.cut}"
        is DayScreen.Unread -> "${r.rec.state.name.lowercase()} ${r.rec.id} ${r.t} ${r.at} ${r.to}"
        is DayScreen.Own -> "${r.rec.id} ${r.t} ${r.at} " + when (val x = r.row) {
            is DayTimelineRules.Lift -> "lift ${x.name} ${x.minutes} ${x.queueMin}"
            is DayTimelineRules.Descent -> "descent ${x.d.gap} ${x.top}"
            is DayTimelineRules.Queue -> "queue ${x.minutes}"
            is DayTimelineRules.Break -> "break ${x.minutes} ${(x.kind as DayTimelineRules.BreakKind.Bench).atopLift}"
            is DayTimelineRules.Walk -> "walk"
        }
    }

    private fun text(o: JSONObject): String = when (val k = o.getString("kind")) {
        "head" -> "head ${o.optString("part")}${o.optString("date")} ${o.getInt("descents")}"
        "seam" -> "seam ${o.getLong("t")} ${o.getString("at")} ${o.getString("to")} ${o.getInt("min")} ${o.getBoolean("cut")}"
        "pending", "failed", "running" -> "$k ${o.getString("id")} ${o.getLong("t")} ${o.getString("at")} ${o.str("to")}"
        else -> "${o.getString("id")} ${o.getLong("t")} ${o.getString("at")} " + when (k) {
            "lift" -> "lift ${o.getString("name")} ${o.getInt("min")} ${o.getInt("queue")}"
            "descent" -> "descent ${o.getBoolean("gap")} ${o.getBoolean("top")}"
            "queue" -> "queue ${o.getInt("min")}"
            "break" -> "break ${o.getInt("min")} ${o.str("after_lift")}"
            else -> k
        }
    }

    private fun check(name: String, recs: List<DaysByDate.Rec>, results: Map<String, JSONObject>, want: JSONObject) {
        val rs = DayScreen.inDay(recs)
        assertEquals(name, want.getJSONArray("ids").strings(), rs.map { it.id })
        val page = DayScreen.page(rs)
        assertEquals(name, want.getString("page"), page.name.lowercase())
        if (page == DayScreen.Page.CLOSED) return
        val n = DayScreen.numbers(rs, results)
        assertEquals(name, want.isNull("numbers"), n == null)
        if (n != null) {
            val w = want.getJSONObject("numbers"); val p = w.getJSONObject("where")
            assertEquals(name, w.getInt("descents"), n.descents); assertEquals(name, w.getDouble("drop_m"), n.dropM, tol); assertEquals(name, w.getDouble("dist_m"), n.distM, tol)
            assertEquals(name, w.dbl("max_kmh"), n.maxKmh); assertEquals(name, w.str("max_id"), n.maxId); assertEquals(name, w.lng("max_at"), n.maxAt)
            assertEquals(name, w.getBoolean("hole_only"), n.holeOnly); assertEquals(name, w.getLong("time_ms"), n.timeMs); assertEquals(name, w.getString("hours"), n.hours)
            for ((k, v) in listOf("ski_s" to n.where.ski, "lift_s" to n.where.lift, "queue_s" to n.where.queue, "rest_s" to n.where.rest)) assertEquals("$name $k", p.getDouble(k), v, tol + 1e-6)
        }
        if (page == DayScreen.Page.ONE) return
        assertEquals(name, want.getBoolean("whole"), DayScreen.whole(rs))
        val rows = DayScreen.rows(rs) { r -> rowsOf(results.getValue(r.id), if (r.id == n?.maxId) n.maxAt else null) }
            .flatMap { g -> listOf("head ${g.date ?: if (g.part == 0) "morning" else "noon"} ${g.descents}") + g.rows.map { text(it) } }
        assertEquals(name, want.getJSONArray("rows").objs().map { text(it) }, rows)
        val seams = DayScreen.rows(rs) { r -> rowsOf(results.getValue(r.id), null) }.flatMap { it.rows }.filterIsInstance<DayScreen.Seam>()
        assertEquals("$name hidden", want.getJSONArray("rows").objs().filter { it.getString("kind") == "seam" }.map { it.getBoolean("hidden") },
            seams.map { DayScreen.hidden(recs, it.t, it.t + it.minutes * 60_000L) })
        val pieces = DayScreen.chart(rs)
        assertEquals(name, want.getJSONArray("chart").objs().map { o -> listOf(o.getString("kind"), o.getLong("from"), o.getLong("to"), if (o.has("ids")) o.getJSONArray("ids").strings() else o.lng("min")?.toInt()) },
            pieces.map { p -> listOf(if (p.seam) "seam" else "block", p.from, p.to, if (p.seam) p.minutes else p.ids) })
        for (a in want.getJSONArray("axis").objs()) {
            val axis = DayScreen.Axis(pieces, a.getDouble("w").toFloat(), a.getDouble("seam").toFloat())
            val xs = a.getJSONArray("x")
            for (i in 0 until xs.length()) {
                val t = xs.getJSONArray(i).getLong(0); val x = axis.x(t)
                assertEquals("$name x", xs.getJSONArray(i).getDouble(1), x.toDouble(), tol)
                assertTrue("$name back", kotlin.math.abs(axis.x(axis.time(x)) - x) < 0.1f)
            }
        }
    }

    @Test fun everyCaseAndEveryDeleteInAnyPhoneZone() {
        val cases = fx.getJSONArray("cases").objs()
        assertTrue(cases.size >= 25)
        for (zone in listOf("Asia/Tbilisi", "America/Los_Angeles", "Pacific/Auckland")) {
            TimeZone.setDefault(TimeZone.getTimeZone(zone))
            for (c in cases) {
                val name = c.getString("name") + " " + zone
                var recs = c.getJSONArray("recordings").objs().map(::rec)
                val res = c.getJSONObject("results").let { r -> r.keys().asSequence().associateWith { r.getJSONObject(it) } }
                assertEquals(name, 1, DaysByDate.dates(recs).size)
                check(name, recs, res, c.getJSONObject("screen"))
                c.getJSONArray("delete").strings().zip(c.getJSONArray("after").objs()).forEach { (id, want) -> recs = recs.filter { it.id != id }; check("$name without $id", recs, res, want) }
            }
        }
    }
}
