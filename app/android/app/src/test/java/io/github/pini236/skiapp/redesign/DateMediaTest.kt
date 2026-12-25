package io.github.pini236.skiapp.redesign

import io.github.pini236.skiapp.dayrec.Moments
import io.github.pini236.skiapp.dayrec.ui.StoryData
import org.json.JSONArray
import org.json.JSONObject
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.Locale
import java.util.TimeZone
import kotlin.math.abs

/** The film and the story of a date with several recordings: every case of tools/fixtures/day-media.json (tools/dayrec/daymedia.py). */
class DateMediaTest {
    private val fx = RuleFixture.load("day-media")
    private val tol = fx.getDouble("tol")
    private val M = RuleFixture.load("dayrec-params").getJSONObject("moments")
    private val phone = TimeZone.getDefault(); private val words = Locale.getDefault()
    @After fun back() { TimeZone.setDefault(phone); Locale.setDefault(words) }

    private fun JSONObject.lng(k: String) = if (isNull(k)) null else getLong(k)
    private fun JSONObject.dbl(k: String) = if (isNull(k)) null else getDouble(k)
    private fun rec(o: JSONObject) = DaysByDate.Rec(o.getString("id"), o.getLong("start"), o.lng("first"), o.lng("end"), o.str("tz"),
        DaysByDate.State.valueOf(o.getString("state").uppercase(Locale.ROOT)), o.getBoolean("inside"), o.getInt("descents"), o.getDouble("drop_m"), o.getDouble("dist_m"), o.dbl("max_kmh"),
        o.lng("cut_at"), o.getBoolean("record"))

    /** Equal as JSON: a number by its value, an object by its keys, an array by its order. */
    private fun same(at: String, want: Any?, got: Any?) {
        when (want) {
            is JSONObject -> { got as JSONObject; assertEquals("$at keys", want.keys().asSequence().toSet(), got.keys().asSequence().toSet()); for (k in want.keys()) same("$at.$k", want.get(k), got.get(k)) }
            is JSONArray -> { got as JSONArray; assertEquals("$at length", want.length(), got.length()); for (i in 0 until want.length()) same("$at[$i]", want.get(i), got.get(i)) }
            is Number -> assertTrue("$at: $want, $got", got is Number && abs(want.toDouble() - got.toDouble()) <= tol)
            else -> assertEquals(at, want, got)
        }
    }

    private fun check(name: String, recs: List<DaysByDate.Rec>, results: Map<String, JSONObject>, saved: Map<String, StoryData?>, want: JSONObject) {
        val rs = DayScreen.inDay(recs)
        val n = DayScreen.numbers(rs, results)
        assertEquals("$name ready", want.getBoolean("ready"), DateStory.ready(rs, n))
        if (want.isNull("film")) assertEquals("$name film", false, want.getBoolean("ready")) else {
            val w = want.getJSONObject("film"); val film = DateFilm.of(DayScreen.chart(rs), results, n!!.maxAt)
            // whole milliseconds, and equal: no tolerance
            assertEquals("$name length", w.getLong("length_ms").toFloat(), film.length, 0f)
            for (x in w.getJSONArray("at").let { a -> (0 until a.length()).map { a.getJSONArray(it) } }) assertEquals("$name at ${x.getLong(0)}", x.getLong(1), film.at(x.getLong(0).toFloat()))
            for (x in w.getJSONArray("of").let { a -> (0 until a.length()).map { a.getJSONArray(it) } }) assertEquals("$name of ${x.getLong(0)}", x.getLong(1).toFloat(), film.of(x.getLong(0)), 0f)
        }
        val s = DateStory.of(rs, results, saved, n, M)
        assertEquals("$name story", want.isNull("story"), s == null)
        if (s != null) same(name, want.getJSONObject("story"), JSONObject().put("items", JSONArray(s.items)).put("story", JSONArray(s.story)).put("share", s.share ?: JSONObject.NULL).put("theme", s.theme ?: JSONObject.NULL))
    }

    private fun every() {
        for (c in fx.getJSONArray("cases").objs()) {
            val name = c.getString("name")
            var recs = c.getJSONArray("recordings").objs().map(::rec)
            val results = c.getJSONObject("results").let { o -> o.keys().asSequence().associateWith { o.getJSONObject(it) } }
            val saved = c.getJSONObject("saved").let { o -> o.keys().asSequence().associateWith { if (o.isNull(it)) null else StoryData.of(o.getJSONObject(it)) } }
            val given = c.toString()
            check(name, recs, results, saved, c.getJSONObject("want"))
            // the order they are given in says nothing
            check("$name, turned", recs.reversed(), results, saved, c.getJSONObject("want"))
            val del = c.getJSONArray("delete").strings()
            for ((i, id) in del.withIndex()) { recs = recs.filter { it.id != id }; check("$name, without $id", recs, results, saved, c.getJSONArray("after").getJSONObject(i)) }
            assertEquals("$name: what is given is not changed", given, c.toString())
        }
    }

    @Test fun everyCase() {
        assertTrue(fx.getJSONArray("cases").length() >= 40)
        every()
    }

    /** No clock and no language of the phone inside. */
    @Test fun aPhoneElsewhereSaysTheSame() {
        TimeZone.setDefault(TimeZone.getTimeZone("Pacific/Auckland")); Locale.setDefault(Locale.forLanguageTag("ar-EG-u-nu-arab"))
        every()
    }

    /** Every moment the engine has is in a case, told or on purpose not. */
    @Test fun everyMomentIsInACase() {
        val seen = fx.getJSONArray("cases").objs().flatMap { c -> c.getJSONObject("saved").let { o -> o.keys().asSequence().filter { !o.isNull(it) }.flatMap { o.getJSONObject(it).getJSONArray("items").objs() } } }
        assertEquals(M.getJSONObject("priority").keys().asSequence().toSet(), seen.map { it.getString("key") }.toSet())
        for (m in seen) assertEquals(m.getLong("seed"), Moments.seed(m.getString("key"), m.getLong("t")))
    }
}
