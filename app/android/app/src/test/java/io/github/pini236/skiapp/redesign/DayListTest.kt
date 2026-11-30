package io.github.pini236.skiapp.redesign

import io.github.pini236.skiapp.dayrec.ui.DayModel
import org.junit.Assert.assertEquals
import org.junit.Test
import java.io.File
import java.time.LocalDate

/** Round 4, board L12: the trip's colours, one a day, and which recorded days are the trip. Cases: tools/fixtures/trip-colours.json. */
class DayListTest {
    private val fix = RuleFixture.load("trip-colours")

    @Test fun theColoursAreTheBoardsAnchorsSpread() {
        val anchors = fix.getJSONArray("day_anchors").ints()
        assertEquals(listOf(0x2F7BFF, 0x8A4FE0, 0xE0246E), anchors)
        assertEquals(listOf(0x6CB4FF, 0xB99CFF, 0xFFF2FA), fix.getJSONArray("night_anchors").ints())
        val cs = fix.getJSONArray("colours").objs()
        assertEquals(true, cs.size >= 10)
        for (c in cs) assertEquals("$c", c.getJSONArray("expect").ints(), tripRgb(c.getInt("n"), c.getJSONArray("anchors").ints().toIntArray()))
    }

    private fun listed(date: String, cut: Boolean) = ListedDay(File("day-$date.jsonl"), date, LocalDate.parse(date),
        if (cut) null else DayModel.Summary(0, 0, 3, 2, 400.0, 3000.0, null, null, null, null), setOf("Tatra 2"), null, emptyList())

    @Test fun theTripIsTheDaysInItsSkiDaysAndACutDayIsNot() {
        val t = fix.getJSONObject("trip_days")
        val days = t.getJSONArray("days").objs().map { listed(it.getString("date"), it.getBoolean("cut")) }
        val tr = t.getJSONArray("trip").strings()
        val trip = LocalDate.parse(tr[0])..LocalDate.parse(tr[1])
        assertEquals(t.getJSONArray("expect").strings(), tripDays(days, trip).map { it.first.toString() })
        assertEquals(t.getJSONArray("no_trip_expect").strings(), tripDays(days, null).map { it.first.toString() })
    }
}
