package io.github.pini236.skiapp.redesign

import io.github.pini236.skiapp.group.Meetup
import io.github.pini236.skiapp.group.Me
import io.github.pini236.skiapp.group.Score
import org.junit.Assert.assertEquals
import org.junit.Test
import java.time.Instant
import java.time.LocalDate

/** The people rules against the shared cases in tools/fixtures/people-rules.json (the iPhone suite reads the same file). */
class PeopleRulesFixtureTest {
    private val fix = RuleFixture.load("people-rules")

    @Test fun theSharedCases() {
        val hex = fix.getJSONArray("colors").strings().map { it.drop(1).toLong(16) or 0xFF000000 }
        assertEquals(hex, PeopleRules.COLORS.toList())
        assertEquals(fix.getString("group_color").drop(1).toLong(16) or 0xFF000000, PeopleRules.GROUP_COLOR)
        for (c in fix.getJSONArray("color_index").objs()) assertEquals("$c", c.getInt("index"), PeopleRules.colorIndex(c.getString("id")))
        for (c in fix.getJSONArray("initial").objs()) assertEquals("$c", c.getString("expect"), PeopleRules.initial(c.str("name")))
        for (c in fix.getJSONArray("me_kind").objs()) {
            val me = if (c.getBoolean("has_me")) Me("u", c.getBoolean("registered"), null) else null
            assertEquals("$c", c.getString("expect"), PeopleRules.meKind(me, c.getInt("groups")).name.lowercase())
        }
        for (c in fix.getJSONArray("opening_tab").objs()) {
            val tab = PeopleRules.openingTab(c.str("start")?.let(LocalDate::parse), c.str("end")?.let(LocalDate::parse), LocalDate.parse(c.getString("today")))
            assertEquals("$c", c.getString("expect"), tab.name.lowercase())
        }
        assertEquals(fix.getInt("sheet_top_pt"), PeopleRules.sheetTop(io.github.pini236.skiapp.group.GroupTab.MEETUPS))
        val up = fix.getJSONObject("upcoming")
        val now = Instant.parse("2027-01-12T10:00:00Z")
        val offs = up.getJSONArray("offsets").ints()
        val kept = PeopleRules.upcoming(offs.mapIndexed { i, o -> Meetup("$i", "s", now.plusSeconds(o.toLong()), null, null) }, now)
        assertEquals(up.getJSONArray("expect_kept_sorted").ints(), kept.map { (it.at.epochSecond - now.epochSecond).toInt() })
        for (c in fix.getJSONArray("places").objs()) {
            val rows = c.getJSONArray("bests").ints().mapIndexed { i, b -> Score("u$i", "n$i", b, false) }
            assertEquals("$c", c.getJSONArray("expect").ints(), PeopleRules.places(rows))
        }
        for (c in fix.getJSONArray("circles").objs()) assertEquals("$c", c.getInt("shown") to c.getInt("more"), PeopleRules.circles(c.getInt("n")))
        for (c in fix.getJSONArray("code_from").objs()) assertEquals("$c", c.getString("expect"), PeopleRules.codeFrom(c.getString("text")))
    }
}
