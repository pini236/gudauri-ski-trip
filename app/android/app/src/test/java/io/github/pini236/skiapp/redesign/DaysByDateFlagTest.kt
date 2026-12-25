package io.github.pini236.skiapp.redesign

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Test
import java.io.File

/**
 * The dark launch of my days by date: while [DaysByDate.ENABLED] is false the list is today's, so three texts it shares keep
 * today's words; the commit that turns it on (with step B green on both phones) changes them, to the words of
 * design/handoff/2026-12-24-days-by-date/README.md. One without the other fails here.
 */
class DaysByDateFlagTest {
    private val strings = JSONObject(File((System.getProperty("site.data") ?: "../../../site/data").let { File(it).parentFile.parentFile }, "i18n/strings.json").readText()).getJSONObject("strings")
    private val today = mapOf(
        "app.day_records" to listOf("השיאים שלך", "Your records", "Ваши рекорды", "თქვენი რეკორდები"),
        "app.days_delete_sure" to listOf("למחוק את היום? לחצו שוב לאישור.", "Delete this day? Tap again to confirm.", "Удалить день? Нажмите ещё раз для подтверждения.", "წაიშალოს დღე? დასადასტურებლად კვლავ დააჭირეთ."),
        "app.days_delete_all_sure" to listOf("למחוק את כל הימים וההיסטוריה? לחצו שוב לאישור.", "Delete all days and history? Tap again to confirm.", "Удалить все дни и историю? Нажмите ещё раз для подтверждения.", "წაიშალოს ყველა დღე და ისტორია? დასადასტურებლად კვლავ დააჭირეთ."),
    )
    private val byDate = mapOf(
        "app.day_records" to listOf("השיאים", "Records", "Рекорды", "რეკორდები"),
        "app.days_delete_sure" to listOf("למחוק את ההקלטה? לחצו שוב לאישור.", "Delete this recording? Tap again to confirm.", "Удалить запись? Нажмите ещё раз для подтверждения.", "წაიშალოს ჩანაწერი? დასადასტურებლად კვლავ დააჭირეთ."),
        "app.days_delete_all_sure" to listOf("למחוק את כל ההקלטות, גם את האחרות, ואת ההיסטוריה? לחצו שוב לאישור.", "Delete all recordings, including Other recordings, and history? Tap again to confirm.",
            "Удалить все записи, включая другие, и историю? Нажмите ещё раз для подтверждения.", "წაიშალოს ყველა ჩანაწერი, სხვებიც, და ისტორია? დასადასტურებლად კვლავ დააჭირეთ."),
    )

    @Test fun theSharedTextsGoWithTheFlag() {
        for ((k, want) in if (DaysByDate.ENABLED) byDate else today)
            assertEquals(k, want, listOf("he", "en", "ru", "ka").map { strings.getJSONObject(k).getString(it) })
    }

    @Test fun nothingAsksForItByItself() {
        assertFalse(DaysByDate.qa)
        assertEquals(DaysByDate.ENABLED, DaysByDate.on())
    }
}
