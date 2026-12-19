package io.github.pini236.skiapp.live

import io.github.pini236.skiapp.server.Groups
import io.github.pini236.skiapp.server.ServerError
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.LocalDate
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit

/** The sender and the card's rules (M-15 no-go lines 1, 3, 4, 5, 7, 8). */
class LiveShareTest {
    private val day = 86_400_000L
    private var now = 1_795_000_000_000L // 18.11.2026, before the trip
    private val g = Groups.Group("g1", "Gudauri 2027", null, LocalDate.of(2027, 1, 14))
    private val members = listOf(Groups.Member("me", "Pini Z"), Groups.Member("b", "Noa Cohen"))

    private class FakeApi : LiveApi {
        val calls = ArrayList<String>()
        val writes = ArrayList<LiveRules.Point>()
        var shares = ArrayList<Share>()
        var writeError: String? = null
        override fun consent(groupId: String): Long { calls += "consent"; return 0 }
        override fun pause(groupId: String?, paused: Boolean): Int { calls += "pause"; shares = ArrayList(shares.map { it.copy(paused = paused) }); return 1 }
        override fun withdraw(groupId: String) { calls += "withdraw" }
        override fun block(userId: String) { calls += "block" }
        override fun unblock(userId: String) { calls += "unblock" }
        override fun write(p: LiveRules.Point) { calls += "write"; writeError?.let { throw ServerError(it, 400) }; writes += p }
        override fun positions(): List<Pos> { calls += "positions"; return emptyList() }
        override fun shares(groupId: String): List<Share> { calls += "shares"; return shares.filter { it.groupId == groupId } }
        override fun blocks(): Set<String> { calls += "blocks"; return emptySet() }
    }

    private class FakeSource : LocationSource {
        var on = false; var starts = 0; override var permitted = true
        var fix: ((Double, Double, Double) -> Unit)? = null
        override fun start(onFix: (lat: Double, lon: Double, acc: Double) -> Unit) { on = true; starts++; fix = onFix }
        override fun stop() { on = false; fix = null }
    }

    private class MemStore : LiveStore {
        val no = HashMap<String, Long>(); val k = HashMap<String, Set<String>>()
        override fun declinedAt(groupId: String) = no[groupId]
        override fun decline(groupId: String, atMs: Long) { no[groupId] = atMs }
        override fun known(groupId: String) = k[groupId]
        override fun setKnown(groupId: String, ids: Set<String>) { k[groupId] = ids }
    }

    private val api = FakeApi(); private val src = FakeSource(); private val store = MemStore()
    private val events = ArrayList<String>()
    private val live = LiveShare(api, { "me" }, { listOf(g) }, { members }, store, src, { it.run() }, { _, _ -> }, { now },
        { name, props -> events += "$name $props" })

    private fun share(user: String, paused: Boolean = false, until: Long = now + day) = Share(user, "g1", now - 1000, until, paused)

    @Test fun sharingOffSendsNothingAndReadsNoLocation() {
        api.shares = arrayListOf(share("b")) // others share; I said nothing
        live.refresh()
        live.setVisible(true)
        live.onFix(42.4578, 44.4800, 12.0)
        assertFalse("location read with sharing off", src.on)
        assertEquals(0, src.starts)
        assertFalse(api.calls.contains("write")); assertFalse(api.calls.contains("positions"))
    }

    @Test fun pausedSendsNothing() {
        api.shares = arrayListOf(share("me", paused = true), share("b"))
        live.refresh(); live.setVisible(true)
        assertFalse(src.on); assertTrue(live.paused(live.state.value))
        assertFalse(api.calls.contains("write"))
    }

    @Test fun sharingSendsOnlyTheRoundedPointWhileVisible() {
        api.shares = arrayListOf(share("me"), share("b"))
        live.refresh(); live.setVisible(true)
        assertTrue(src.on)
        src.fix!!(42.457849, 44.479951, 12.3)
        assertEquals(listOf(LiveRules.Point(424578, 444800, 20)), api.writes)
        now += 5_000; src.fix!!(42.457849, 44.479951, 12.3)
        assertEquals("not due after 5 s", 1, api.writes.size)
        now += 60_000; src.fix!!(42.457849, 44.479951, 12.3)
        assertEquals("due after 60 s still", 2, api.writes.size)
        live.setVisible(false)
        assertFalse("location kept after the map left the screen", src.on)
        now += 60_000; live.onFix(42.457849, 44.479951, 12.3)
        assertEquals("sent with the map off screen", 2, api.writes.size)
    }

    @Test fun outsideTheBoxAndPoorAccuracyAreNotSent() {
        api.shares = arrayListOf(share("me"))
        live.refresh(); live.setVisible(true)
        src.fix!!(41.7151, 44.8271, 15.0)
        assertEquals(LiveState.Send.OUTSIDE, live.state.value.send)
        src.fix!!(42.5, 44.5, 250.0)
        assertEquals(LiveState.Send.POOR, live.state.value.send)
        assertTrue(api.writes.isEmpty())
    }

    @Test fun noPermissionNeverStartsTheSource() {
        src.permitted = false
        api.shares = arrayListOf(share("me"))
        live.refresh(); live.setVisible(true)
        assertEquals(0, src.starts)
        assertEquals(LiveState.Send.NO_PERMISSION, live.state.value.send)
    }

    @Test fun theCard() {
        assertNull("not read yet: no card", live.cardGroups(live.state.value).firstOrNull())
        api.shares = arrayListOf(share("b"))
        live.refresh()
        assertEquals("no share: the card", "g1", live.cardGroups(live.state.value).firstOrNull()?.id)
        live.decline("g1")
        assertNull("not now: no card", live.cardGroups(live.state.value).firstOrNull())
        // a consent that ended after "not now" asks again (no-go 7)
        api.shares = arrayListOf(share("me", until = now + 1000))
        live.refresh()
        assertNull(live.cardGroups(live.state.value).firstOrNull())
        now += 2000
        assertEquals("consent ended: the card again", "g1", live.cardGroups(live.state.value).firstOrNull()?.id)
        // the trip is over: no card at all
        now = java.time.LocalDate.of(2027, 1, 15).atStartOfDay(java.time.ZoneOffset.UTC).toInstant().toEpochMilli()
        assertNull(live.cardGroups(live.state.value).firstOrNull())
    }

    @Test fun consentSendsTheStartEventWithoutIds() {
        api.shares = arrayListOf(share("b"))
        live.refresh()
        api.shares = arrayListOf(share("me"), share("b"))
        live.consent("g1")
        assertTrue(api.calls.contains("consent"))
        assertEquals(listOf("loc_share_start {groups_count=1}"), events)
        live.pauseAll(true)
        assertEquals("loc_share_stop {reason=paused}", events.last())
        assertTrue(events.none { it.contains("g1") || it.contains("lat") })
    }

    @Test fun newMemberNoticeOnce() {
        api.shares = arrayListOf(share("me"))
        val ms = ArrayList(members.take(1))
        val l = LiveShare(api, { "me" }, { listOf(g) }, { ms }, store, src, { it.run() }, { _, _ -> }, { now })
        l.refresh(); assertNull(l.state.value.notice)
        ms += Groups.Member("c", "Tamar Avraham")
        l.refresh()
        assertEquals(LiveState.Notice.Joined("g1", "Tamar Avraham"), l.state.value.notice)
        l.clearNotice(); l.refresh(); assertNull(l.state.value.notice)
    }

    @Test fun rejectedWriteStopsOnNotSharing() {
        api.shares = arrayListOf(share("me"))
        live.refresh(); live.setVisible(true)
        api.writeError = "not_sharing"; api.shares = arrayListOf()
        src.fix!!(42.5, 44.5, 10.0)
        assertFalse("still listening after not_sharing", src.on)
    }

    /** qa/system-boundaries.md: the location callback may come from any thread; it only hands over to the worker. */
    @Test fun fixesFromSideThreads() {
        val worker = Executors.newSingleThreadExecutor()
        val l = LiveShare(api, { "me" }, { listOf(g) }, { members }, store, src, worker, { _, _ -> }, { now })
        api.shares = arrayListOf(share("me"))
        l.refresh(); l.setVisible(true)
        val pool = Executors.newFixedThreadPool(4); val done = CountDownLatch(200)
        repeat(200) { i -> pool.execute { now += 1; l.onFix(42.45 + i * 1e-4, 44.48, 10.0); done.countDown() } }
        assertTrue(done.await(10, TimeUnit.SECONDS))
        val drained = CountDownLatch(1); worker.execute { drained.countDown() }
        assertTrue(drained.await(10, TimeUnit.SECONDS))
        assertTrue(api.writes.isNotEmpty())
        pool.shutdown(); worker.shutdown()
    }
}
