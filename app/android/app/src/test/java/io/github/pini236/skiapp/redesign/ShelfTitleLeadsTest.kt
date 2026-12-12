package io.github.pini236.skiapp.redesign

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Test
import java.io.File

/** The strip head says the sun/open name once. Cases: tools/fixtures/shelf.json "titleLeads" (the iPhone suite has the same cases). */
class ShelfTitleLeadsTest {
    private val dir = File(System.getProperty("site.data") ?: "../../../site/data")
    private val f by lazy { JSONObject(File(dir.parentFile.parentFile, "tools/fixtures/shelf.json").readText()) }

    @Test fun groupTitleLeadsMatchesTheFixture() {
        val a = f.getJSONArray("titleLeads")
        assertEquals(6, a.length())
        for (i in 0 until a.length()) {
            val c = a.getJSONObject(i)
            val g = if (c.isNull("group")) null else c.getJSONObject("group").let { o ->
                ShelfGroup(listOf("a"), lift = o.optString("lift").ifEmpty { null },
                    sun = if (o.has("sun")) o.getBoolean("sun") else null, open = if (o.has("open")) o.getBoolean("open") else null)
            }
            assertEquals("case $i", c.getBoolean("leads"), Shelf.groupTitleLeads(g))
        }
    }
}
