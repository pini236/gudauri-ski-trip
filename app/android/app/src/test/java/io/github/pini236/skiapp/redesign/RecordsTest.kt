package io.github.pini236.skiapp.redesign

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** The completion round, part 1 (P05): the records against yourself, matched to the saved days. Cases: tools/fixtures/records.json (the iPhone suite reads the same file). */
class RecordsTest {
    private val fix = RuleFixture.load("records")

    private fun day(j: JSONObject) = Records.SavedDay(j.getString("id"), j.getLong("start"), j.getJSONObject("result"), if (j.isNull("moments")) null else j.getJSONObject("moments"))

    @Test fun theSharedCases() {
        assertEquals(fix.getJSONArray("order").strings(), Records.ORDER)
        for (c in fix.getJSONArray("cases").objs()) {
            val name = c.getString("name")
            val best = c.getJSONObject("best")
            val rows = Records.rows(best, c.getJSONArray("days").objs().map(::day))
            assertEquals(name, Records.ORDER, rows.map { it.what })
            val want = c.getJSONObject("expect")
            for (r in rows) {
                val e = want.optJSONObject(r.what); val tag = "$name / ${r.what}"
                if (e == null || e.isNull("value")) assertNull(tag, r.value) else assertEquals(tag, e.getDouble("value"), r.value!!, 1e-9)
                assertEquals(tag, e?.str("day"), r.day?.id)
                assertEquals(tag, e?.optJSONArray("runs")?.strings().orEmpty(), r.runs)
                assertEquals(tag, e?.optBoolean("fresh", false) ?: false, r.fresh)
                assertEquals(tag, e?.let { if (it.isNull("at_t")) null else it.getLong("at_t") }, r.atT)
                val at = e?.optJSONArray("at")
                if (at == null) assertNull(tag, r.at) else { assertEquals(tag, at.getDouble(0), r.at!![0], 1e-9); assertEquals(tag, at.getDouble(1), r.at!![1], 1e-9) }
            }
        }
    }

    @Test fun nothingYetIsSixDashes() {
        val rows = Records.rows(JSONObject(), emptyList())
        assertTrue(rows.all { it.value == null && it.day == null })
    }
}
