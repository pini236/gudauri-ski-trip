package io.github.pini236.skiapp.redesign

import org.json.JSONArray
import org.json.JSONObject
import java.io.File

/** The shared rule fixtures (tools/fixtures/<rule>.json), which the iPhone suite reads too. */
internal object RuleFixture {
    private val dir = File(System.getProperty("site.data") ?: "../../../site/data")
    fun load(name: String) = JSONObject(File(dir.parentFile.parentFile, "tools/fixtures/$name.json").readText())
}

internal fun JSONArray.objs(): List<JSONObject> = (0 until length()).map { getJSONObject(it) }
internal fun JSONArray.ints(): List<Int> = (0 until length()).map { getInt(it) }
internal fun JSONArray.longs(): List<Long> = (0 until length()).map { getLong(it) }
internal fun JSONArray.floats(): List<Float> = (0 until length()).map { getDouble(it).toFloat() }
internal fun JSONArray.strings(): List<String> = (0 until length()).map { getString(it) }
internal fun JSONObject.str(k: String): String? = if (isNull(k)) null else getString(k)
internal fun JSONObject.intOrNull(k: String): Int? = if (isNull(k)) null else getInt(k)
