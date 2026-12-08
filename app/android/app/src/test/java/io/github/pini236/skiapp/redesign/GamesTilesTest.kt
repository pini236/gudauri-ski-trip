package io.github.pini236.skiapp.redesign

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Test
import java.io.File

/** The games page rule against the shared fixture (tools/fixtures/games-page-tiles.json), every case. */
class GamesTilesTest {
    private val root = File(System.getProperty("site.data") ?: "../../../site/data").parentFile.parentFile
    private val fx by lazy { JSONObject(File(root, "tools/fixtures/games-page-tiles.json").readText()) }
    private fun strs(a: JSONArray) = List(a.length()) { a.getString(it) }

    @Test fun defaultOrderMatches() { assertEquals(strs(fx.getJSONArray("defaultOrder")), GamesTiles.DEFAULT_ORDER) }

    @Test fun everyCase() {
        val cases = fx.getJSONArray("cases")
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i); val e = c.getJSONObject("expect")
            val l = GamesTiles.layout(c.getString("lang"), if (c.isNull("last")) null else c.getString("last"), strs(c.getJSONArray("played")).toSet(), c.getDouble("fontScale").toFloat())
            assertEquals("case $i count", e.getInt("count"), l.count)
            assertEquals("case $i card", e.getString("card"), l.card)
            assertEquals("case $i grid", strs(e.getJSONArray("grid")), l.grid)
            assertEquals("case $i columns", e.getInt("columns"), l.columns)
            assertEquals("case $i wideTail", if (e.isNull("wideTail")) null else e.getString("wideTail"), l.wideTail)
            assertEquals("case $i newStamp", strs(e.getJSONArray("newStamp")), l.newStamp)
        }
    }
}
