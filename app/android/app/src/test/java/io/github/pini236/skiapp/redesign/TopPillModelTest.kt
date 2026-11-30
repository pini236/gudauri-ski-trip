package io.github.pini236.skiapp.redesign

import io.github.pini236.skiapp.redesign.TopPillModel.Cond
import io.github.pini236.skiapp.redesign.TopPillModel.Line
import io.github.pini236.skiapp.redesign.TopPillModel.LiftsKind
import io.github.pini236.skiapp.season.OpeningView
import io.github.pini236.skiapp.season.Season
import io.github.pini236.skiapp.status.LiftStatus
import io.github.pini236.skiapp.status.Report
import io.github.pini236.skiapp.weather.Forecast
import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import java.io.File
import java.time.Instant
import java.time.LocalDate
import java.time.LocalDateTime

/**
 * P.25: every state of the top pill (TP1 to TP7); the live report only starts in December (S-20). The shared values are
 * tools/fixtures/top-pill.json, which the iPhone suite reads too.
 */
class TopPillModelTest {
    private val t0 = Instant.parse("2027-01-12T08:00:00Z")
    private val names = (1..14).map { "L$it" }

    private fun status(open: Int, wind: Int = 0, ageMin: Long = 5, total: Int = 14): LiftStatus {
        val ls = names.take(total).mapIndexed { i, n ->
            val o = i < open
            val reason = if (!o && i < open + wind) ",\"reason\":\"wind\"" else ""
            "\"$n\":{\"open\":$o$reason}"
        }.joinToString(",")
        val r = Report.parse("""{"updated":"$t0","lifts":{$ls}}""")
        return LiftStatus(names.take(total), r, t0.toEpochMilli() + ageMin * 60_000)
    }
    private fun opening(kind: Season.Kind, days: Int, progress: Float = .4f, moved: Boolean = false) =
        OpeningView(kind, days, LocalDate.of(2026, 12, 20), progress, moved)

    private val dir = File(System.getProperty("site.data") ?: "../../../site/data")
    private val f by lazy { JSONObject(File(dir.parentFile.parentFile, "tools/fixtures/top-pill.json").readText()) }
    private fun JSONArray.objs() = (0 until length()).map { getJSONObject(it) }
    private fun JSONObject.intOrNull(k: String): Int? = if (isNull(k)) null else getInt(k)

    @Test fun theConstantsAreTheSharedOnes() {
        assertEquals(f.getString("firstLift"), TopPillModel.FIRST_LIFT)
        assertEquals(f.getInt("eveningHour"), TopPillModel.EVENING_HOUR)
        assertEquals(f.getInt("freshSnowCm"), TopPillModel.FRESH_SNOW_CM)
        assertEquals(f.getInt("gustsKmh"), TopPillModel.GUSTS_KMH)
        assertEquals(f.getInt("longCaption"), TopPillModel.LONG_CAPTION)
        assertEquals(f.getDouble("bigTextFrom").toFloat(), BigText.FROM, 0f)
    }

    @Test fun theLiftsHalf() {
        for (c in f.getJSONArray("lifts").objs()) {
            val name = c.getString("name")
            val st = c.optJSONObject("status")?.let { s ->
                val total = s.getInt("total")
                if (s.getBoolean("fresh")) status(s.getInt("open"), s.getInt("wind"), 5, total) else status(s.getInt("open"), s.getInt("wind"), 40, total)
            }
            val op = c.optJSONObject("opening")?.let { o ->
                val kind = if (o.getString("kind") == "openingDay") Season.Kind.OPENING_DAY else Season.Kind.COUNTDOWN
                opening(kind, o.getInt("days"), o.getDouble("progress").toFloat(), o.getBoolean("postponed"))
            }
            val late = if (c.optBoolean("lateOpen", false)) LocalDate.of(2026, 12, 20) else null
            val got = TopPillModel.lifts(st, op, late, c.getInt("hour"))
            val e = c.getJSONObject("expect")
            assertEquals(name, LiftsKind.valueOf(e.getString("kind").replace(Regex("([A-Z])"), "_$1").uppercase()), got.kind)
            if (e.has("open")) assertEquals(name, e.getInt("open"), got.open)
            if (e.has("total")) assertEquals(name, e.getInt("total"), got.total)
            if (e.has("windStopped")) assertEquals(name, e.getInt("windStopped"), got.windStopped)
            if (e.has("days")) assertEquals(name, e.getInt("days"), got.days)
            if (e.has("progress")) assertEquals(name, e.getDouble("progress").toFloat(), got.progress, 1e-4f)
            if (e.has("postponed")) assertEquals(name, e.getBoolean("postponed"), got.postponed)
            if (e.has("tomorrowAt")) assertEquals(name, if (e.isNull("tomorrowAt")) null else e.getString("tomorrowAt"), got.tomorrowAt)
        }
    }

    @Test fun conditionCodes() {
        for (c in f.getJSONArray("cond").objs())
            assertEquals("$c", Cond.valueOf(c.getString("expect").uppercase()), TopPillModel.cond(c.intOrNull("code"), c.intOrNull("gust"), c.getBoolean("night")))
    }

    @Test fun theWeatherHalf() {
        for (c in f.getJSONArray("weather").objs()) {
            val name = c.getString("name")
            val n = c.optJSONObject("now")?.let { Forecast.Now(it.intOrNull("temp"), 10, it.intOrNull("gust"), 0, it.intOrNull("snow24")) }
            val at = LocalDateTime.of(2027, 1, 12, c.getInt("hour"), 0)
            val got = TopPillModel.weather(n, c.intOrNull("code"), at, c.getBoolean("preSeason"), c.intOrNull("snowAhead"))
            if (c.isNull("expect")) { assertNull(name, got); continue }
            val e = c.getJSONObject("expect")
            if (e.has("cond")) assertEquals(name, Cond.valueOf(e.getString("cond").uppercase()), got!!.cond)
            if (e.has("line")) assertEquals(name, Line.valueOf(e.getString("line").replace(Regex("([A-Z])"), "_$1").uppercase()), got!!.line)
            if (e.has("temp")) assertEquals(name, e.getInt("temp"), got!!.temp)
            if (e.has("n")) assertEquals(name, e.getInt("n"), got!!.n)
            if (e.has("night")) assertEquals(name, e.getBoolean("night"), got!!.night)
        }
    }

    @Test fun weatherWordDropsForLongCaptionsAndBigText() {
        for (c in f.getJSONArray("compact").objs()) {
            val kind = LiftsKind.valueOf(c.getString("liftsKind").replace(Regex("([A-Z])"), "_$1").uppercase())
            assertEquals("$c", c.getBoolean("expect"), TopPillModel.compactWeather(c.getDouble("fontScale").toFloat(), TopPillModel.liftsChars(TopPillModel.Lifts(kind))))
        }
    }
}
