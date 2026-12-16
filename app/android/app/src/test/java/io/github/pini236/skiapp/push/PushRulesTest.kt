package io.github.pini236.skiapp.push

import io.github.pini236.skiapp.redesign.RuleFixture
import io.github.pini236.skiapp.redesign.objs
import io.github.pini236.skiapp.redesign.str
import org.junit.Assert.assertEquals
import org.junit.Test
import java.time.LocalDate

/** The push rules against the shared fixture (tools/fixtures/push-rules.json), which the iPhone suite reads too. */
class PushRulesTest {
    private val fix = RuleFixture.load("push-rules")

    @Test fun theCountIsOnlyOverTheGroupsIRun() {
        for (c in fix.getJSONArray("pending_for_admin").objs()) {
            val groups = c.getJSONArray("groups").objs().map { PushRules.AdminGroup(it.getString("id"), it.getBoolean("admin"), it.getInt("pending")) }
            assertEquals("$c", c.getInt("expect"), PushRules.pendingForAdmin(groups))
        }
    }

    @Test fun theCountShowsNinePlusFromTen() {
        for (c in fix.getJSONArray("dot_text").objs()) assertEquals("$c", c.str("expect"), PushRules.dotText(c.getInt("n")))
    }

    @Test fun aMeetupNowComesBeforeTheRequestsOnTheGroupTile() {
        for (c in fix.getJSONArray("tile_line").objs())
            assertEquals("$c", c.getString("expect"), PushRules.tileLine(c.getBoolean("meet_now"), c.getInt("requests")).name.lowercase())
    }

    @Test fun anAdminWithRequestsWaitingOpensTheGroupOnMembers() {
        for (c in fix.getJSONArray("opening_tab_admin").objs()) {
            val tab = PushRules.openingTab(c.str("start")?.let(LocalDate::parse), c.str("end")?.let(LocalDate::parse), LocalDate.parse(c.getString("today")), c.getInt("admin_pending"))
            assertEquals("$c", c.getString("expect"), tab.name.lowercase())
        }
    }

    @Test fun onlyAJoinRequestWithAUuidMakesAnAlert() {
        for (c in fix.getJSONArray("payload").objs()) {
            val d = c.getJSONObject("data")
            val data = d.keys().asSequence().associateWith { d.getString(it) }
            assertEquals("$c", c.str("expect_group"), PushRules.groupOf(data))
        }
    }

    @Test fun theSheetIsOfferedOnceOnlyToAnAdmin() {
        for (c in fix.getJSONArray("ask").objs())
            assertEquals("$c", c.getString("expect"), PushRules.ask(c.getBoolean("admin"), PushRules.Asked.of(c.getString("asked")), c.getBoolean("phone_allows")).name.lowercase())
    }

    @Test fun theRowUnderTheBoxIsQuietAfterNotNowAndBlockedWhenThePhoneSaysNo() {
        for (c in fix.getJSONArray("row").objs())
            assertEquals("$c", c.getString("expect"), PushRules.row(c.getBoolean("admin"), PushRules.Asked.of(c.getString("asked")),
                c.getBoolean("phone_allows"), c.getBoolean("system_asked")).name.lowercase())
    }

    @Test fun theTokenIsRegisteredOnlyWhenItShouldBe() {
        for (c in fix.getJSONArray("register").objs())
            assertEquals("$c", c.getBoolean("expect"), PushRules.register(c.getBoolean("registered"), c.getBoolean("phone_allows"),
                PushRules.Asked.of(c.getString("asked")), c.getBoolean("admin_any")))
    }
}
