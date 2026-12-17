package io.github.pini236.skiapp.live

import io.github.pini236.skiapp.server.Groups
import io.github.pini236.skiapp.server.ServerError
import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import java.time.LocalDate

/**
 * The one consent card (round 3; architect 17.12, pre-checked rows): which groups it lists, against the shared fixture
 * (`cards`, `card_runs` in tools/fixtures/live-share.json), and the no-go lines on what it sends.
 */
class LiveCardTest {
    private val root = File(System.getProperty("site.data") ?: "../../../site/data").parentFile.parentFile
    private val fx by lazy { JSONObject(File(root, "tools/fixtures/live-share.json").readText()) }
    private var now = 1_795_000_000_000L

    private inner class Api : LiveApi {
        val calls = ArrayList<String>()
        val shares = HashMap<String, Share>()
        val fail = HashSet<String>()
        override fun consent(groupId: String): Long {
            calls += "consent $groupId"
            if (groupId in fail) throw ServerError("server_error", 500)
            shares[groupId] = Share("me", groupId, now, now + 86_400_000L, false); return 0
        }
        override fun pause(groupId: String?, paused: Boolean): Int { calls += "pause"; return 1 }
        override fun withdraw(groupId: String) { calls += "withdraw" }
        override fun block(userId: String) { calls += "block" }
        override fun unblock(userId: String) { calls += "unblock" }
        override fun write(p: LiveRules.Point) { calls += "write" }
        override fun positions(): List<Pos> { calls += "positions"; return emptyList() }
        override fun shares(groupId: String): List<Share> { calls += "shares"; return listOfNotNull(shares[groupId]) }
        override fun blocks(): Set<String> { calls += "blocks"; return emptySet() }
    }

    private class Store : LiveStore {
        val no = HashMap<String, Long>()
        override fun declinedAt(groupId: String) = no[groupId]
        override fun decline(groupId: String, atMs: Long) { no[groupId] = atMs }
        override fun known(groupId: String): Set<String>? = null
        override fun setKnown(groupId: String, ids: Set<String>) {}
    }

    private class Src : LocationSource {
        override val permitted = true
        override fun start(onFix: (lat: Double, lon: Double, acc: Double) -> Unit) {}
        override fun stop() {}
    }

    private fun group(o: JSONObject) = Groups.Group(o.getString("id"), o.getString("id"), null,
        if (o.optBoolean("trip_ended")) LocalDate.of(2020, 1, 1) else null)

    private fun ids(a: JSONArray) = List(a.length()) { a.getString(it) }

    private fun expect(name: String, live: LiveShare, s: LiveState, e: JSONObject) {
        val got = live.cardGroups(s, now).map { it.id }
        assertEquals("$name: groups", ids(e.getJSONArray("groups")), got)
        // every listed group opens checked (the card's first state is exactly the list)
        assertEquals("$name: checked", ids(e.getJSONArray("checked")), got)
        assertEquals("$name: also", e.getInt("also"), if (got.isEmpty()) 0 else live.alsoCount(s, now))
    }

    @Test fun cards() {
        val cs = fx.getJSONArray("cards")
        assertTrue(cs.length() >= 8)
        for (i in 0 until cs.length()) {
            val c = cs.getJSONObject(i)
            val gs = List(c.getJSONArray("groups").length()) { c.getJSONArray("groups").getJSONObject(it) }
            val store = Store()
            val marks = c.getJSONObject("marks")
            for (k in marks.keys()) store.decline(k, now - marks.getLong(k) * 1000)
            val sh = c.getJSONObject("shares")
            val shares = HashMap<String, List<Share>>()
            for (g in gs) if (g.optBoolean("read", true)) shares[g.getString("id")] = sh.optJSONObject(g.getString("id"))?.let {
                listOf(Share("me", g.getString("id"), now - 1000, now + it.getLong("ends_in_s") * 1000, it.getBoolean("paused")))
            } ?: emptyList()
            val live = LiveShare(Api(), { "me" }, { gs.map(::group) }, { emptyList() }, store, Src(), { it.run() }, { _, _ -> }, { now })
            expect(c.getString("name"), live, LiveState(shares = shares), c.getJSONObject("expect"))
        }
    }

    @Test fun cardRuns() {
        val rs = fx.getJSONArray("card_runs")
        for (i in 0 until rs.length()) {
            val r = rs.getJSONObject(i)
            val start = r.getJSONObject("start")
            val gs = ArrayList(List(start.getJSONArray("groups").length()) { group(start.getJSONArray("groups").getJSONObject(it)) })
            val api = Api(); val store = Store()
            val live = LiveShare(api, { "me" }, { gs.toList() }, { emptyList() }, store, Src(), { it.run() }, { _, _ -> }, { now })
            live.refresh()
            val steps = r.getJSONArray("steps")
            for (j in 0 until steps.length()) {
                val st = steps.getJSONObject(j); val d = st.getJSONObject("do")
                val shown = live.cardGroups(live.state.value, now).map { it.id }
                when {
                    d.has("press") -> { val chk = ids(d.getJSONArray("press")); live.press(shown.filter { it in chk }, shown.filter { it !in chk }) {} }
                    d.has("not_now") -> live.notNow(shown)
                    d.has("join") -> { gs += Groups.Group(d.getString("join"), d.getString("join"), null, null); live.refresh() }
                    d.has("time_s") -> { now += d.getLong("time_s") * 1000; live.refresh() }
                }
                expect("${r.getString("name")} step ${j + 1}", live, live.state.value, st.getJSONObject("expect"))
            }
        }
    }

    /** Condition 3 and 5: opening, unchecking, re-checking and "not now" make no network call; the press one consent per checked group. */
    @Test fun nothingSentBeforeThePress() {
        val gs = listOf(Groups.Group("a", "A", null, null), Groups.Group("b", "B", null, null), Groups.Group("c", "C", null, null))
        val api = Api(); val store = Store(); val events = ArrayList<String>()
        val live = LiveShare(api, { "me" }, { gs }, { emptyList() }, store, Src(), { it.run() }, { _, _ -> }, { now }, { n, p -> events += "$n $p" })
        live.refresh()
        api.calls.clear()
        // the card's own state (checked set) lives in the screen; reading the list is pure
        val listed = live.cardGroups(live.state.value, now).map { it.id }
        assertEquals(listOf("a", "b", "c"), listed)
        live.notNow(listed)
        assertEquals("not now: no network call", emptyList<String>(), api.calls)
        assertEquals("not now: no card again this trip", emptyList<String>(), live.cardGroups(live.state.value, now).map { it.id })
        assertTrue(events.isEmpty())

        // a fresh phone: press with one group left out and one failing
        val store2 = Store(); val api2 = Api().also { it.fail += "c" }; val ev2 = ArrayList<String>()
        val live2 = LiveShare(api2, { "me" }, { gs }, { emptyList() }, store2, Src(), { it.run() }, { _, _ -> }, { now }, { n, p -> ev2 += "$n $p" })
        live2.refresh(); api2.calls.clear()
        var res: Map<String, Boolean>? = null
        live2.press(listOf("a", "c"), listOf("b")) { res = it }
        assertEquals(listOf("consent a", "consent c"), api2.calls.filter { it.startsWith("consent") })
        assertEquals(mapOf("a" to true, "c" to false), res)
        assertEquals("one start event with the count that took", listOf("loc_share_start {groups_count=1}"), ev2)
        // the failed group is listed again for the retry; the left-out one never
        assertEquals(listOf("c"), live2.cardGroups(live2.state.value, now).map { it.id })
    }
}
