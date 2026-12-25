package io.github.pini236.skiapp.dayrec

import org.junit.Assert.assertEquals
import org.junit.Test
import java.io.File

/**
 * The app never deletes a recording (Pini, 24.12.2026): the only deletes of the days store are behind the user's own tap.
 * A guard over the sources: a new call of [DayStore.delete] or [DayStore.deleteAll] fails here until it is added to the list
 * with the user's action that reaches it.
 */
class KeepRecordingsTest {
    /** File -> number of delete calls on the days store. */
    private val userOnly = mapOf(
        "redesign/DayList.kt" to 2, // swipe + second tap on delete; "delete everything", two taps
        "dayrec/ui/DaysScreen.kt" to 2, // the old screen: a day's delete and "delete everything", two taps
        "redesign/DayMountain.kt" to 1, // the empty day's "delete" button, two taps
        "redesign/DateDayUi.kt" to 1, // by date: "Delete" of one recording at the end of its day or its page, two taps within 3 seconds (DD60, DD23)
        "redesign/OtherRecordings.kt" to 1, // the end screen of a recording outside Gudauri or with no location: "delete", two taps
        "MainActivity.kt" to 1, // qa.dayrec wipe: debuggable builds only
    )

    @Test fun nothingButTheUserDeletesARecording() {
        val call = Regex("""(\bstore(\([^()]*\))?|DayStore\([^()]*\))\s*\.\s*delete(All)?\s*\(""")
        val found = listOf("src/main/java", "src/preview/java").flatMap { root ->
            val dir = File(root)
            dir.walkTopDown().filter { it.extension == "kt" }.flatMap { f ->
                val code = f.readLines().filterNot { it.trim().startsWith("//") || it.trim().startsWith("*") }.joinToString("\n")
                call.findAll(code).map { f.relativeTo(dir).invariantSeparatorsPath.removePrefix("io/github/pini236/skiapp/") }
            }.toList()
        }.groupingBy { it }.eachCount()
        assertEquals(userOnly, found)
    }
}
