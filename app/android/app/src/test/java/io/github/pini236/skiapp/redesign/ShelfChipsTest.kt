package io.github.pini236.skiapp.redesign

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Test
import java.io.File

/** Decision 92: the chips and the opening chip. Cases: tools/fixtures/shelf.json "chips" and "initial" (the iPhone suite reads the same). */
class ShelfChipsTest {
    private val dir = File(System.getProperty("site.data") ?: "../../../site/data")
    private val f by lazy { JSONObject(File(dir.parentFile.parentFile, "tools/fixtures/shelf.json").readText()) }

    @Test fun chipsAndInitialMatchTheFixture() {
        val c = f.getJSONArray("chips")
        assertEquals((0 until c.length()).map { c.getString(it) }, ShelfSort.chips.map { it.id })
        val a = f.getJSONArray("initial")
        for (i in 0 until a.length()) {
            val o = a.getJSONObject(i)
            val id = if (o.isNull("id")) null else o.getString("id")
            assertEquals("case $i", o.getString("expect"), ShelfSort.initial(id).id)
        }
    }
}
