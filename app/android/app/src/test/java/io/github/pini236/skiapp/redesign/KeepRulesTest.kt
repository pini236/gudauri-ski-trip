package io.github.pini236.skiapp.redesign

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Test

/** P.23: a recording with no real descent (drop under 20 m, or outside the resort) is not kept. Cases: tools/fixtures/keep-rules.json. */
class KeepRulesTest {
    private val fix = RuleFixture.load("keep-rules")

    @Test fun theSharedCases() {
        assertEquals(fix.getDouble("min_drop_m"), KeepRules.MIN_DROP_M, 0.0)
        assertEquals(fix.getLong("fresh_ms"), KeepRules.FRESH_MS)
        // one threshold for the analyzer and the keep rule
        assertEquals(RuleFixture.load("dayrec-params").getJSONObject("segments").getDouble("min_descent_drop_m"), KeepRules.MIN_DROP_M, 0.0)
        val box = fix.getJSONArray("box").floats().toFloatArray()
        val t = fix.getJSONArray("t").longs().toLongArray()
        val cases = fix.getJSONArray("cases").objs()
        assertEquals(true, cases.size >= 7)
        for (c in cases) {
            val segs = c.getJSONArray("segs").objs().map { s -> JSONObject().put("type", s.getString("type")).put("t0", s.getLong("t0")).put("t1", s.getLong("t1")).put("drop_m", s.getDouble("drop_m")) }
            val got = KeepRules.hasRealDescent(segs, t, c.getJSONArray("x").floats().toFloatArray(), c.getJSONArray("y").floats().toFloatArray(), if (c.getBoolean("box")) box else null)
            assertEquals(c.getString("name"), c.getBoolean("expect"), got)
        }
        for (c in fix.getJSONArray("fresh").objs()) assertEquals("$c", c.getBoolean("expect"), KeepRules.fresh(c.getLong("end"), c.getLong("now")))
    }
}
