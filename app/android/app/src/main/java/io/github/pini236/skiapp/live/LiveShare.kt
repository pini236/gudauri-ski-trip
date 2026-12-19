package io.github.pini236.skiapp.live

import io.github.pini236.skiapp.server.Groups
import io.github.pini236.skiapp.server.Offline
import io.github.pini236.skiapp.server.ServerError
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.update
import java.time.LocalDate
import java.time.ZoneOffset
import java.util.concurrent.Executor

/** Where the sender gets the phone's location: only while started, never in the background (no-go 3). */
interface LocationSource {
    /** The existing when-in-use permission; no new one is ever asked for here. */
    val permitted: Boolean
    fun start(onFix: (lat: Double, lon: Double, acc: Double) -> Unit)
    fun stop()
}

/** What the phone keeps about live location: "not now" per group, and the members it has already told about. */
interface LiveStore {
    fun declinedAt(groupId: String): Long?
    fun decline(groupId: String, atMs: Long)
    fun known(groupId: String): Set<String>?
    fun setKnown(groupId: String, ids: Set<String>)
}

/** The state the screens draw. Everything here came from the server or the phone's own rules; nothing is guessed. */
data class LiveState(
    /** Group id to the shares the server lets me read there (mine and the members'). */
    val shares: Map<String, List<Share>> = emptyMap(),
    val positions: List<Pos> = emptyList(),
    val blocked: Set<String> = emptySet(),
    val readAtMs: Long? = null,
    val send: Send = Send.IDLE,
    val notice: Notice? = null,
    /** The code of the last action the server refused (shown once by the screen, then [LiveShare.clearError]). */
    val error: String? = null,
    /** Bumped by a change only the phone knows ("not now"), so the screens read again. */
    val rev: Int = 0,
) {
    enum class Send { IDLE, SENDING, OUTSIDE, POOR, OFFLINE, NO_PERMISSION }

    sealed interface Notice {
        data class Joined(val groupId: String, val name: String) : Notice
        data object TripOver : Notice
        data class Left(val groupName: String) : Notice
    }
}

/**
 * Group live location on the phone (M-15): the card's yes, the pill's pause, the sender and the reader.
 *
 * - The sender runs only while [setVisible] says the map with the pill is on screen and the app is in the
 *   foreground, and only with an active share: with sharing off no location is read and no network call is made
 *   for it (no-go 3 and 8; LiveShareTest pins it).
 * - What is sent: the rounded point and accuracy only ([LiveRules.point]); nothing outside the box.
 * - Who is drawn is the server's answer ([LiveState.positions]); the phone only ages it (stale 60 s, gone 10 min).
 *
 * Threads: every server call runs on [worker] (one thread); the state is a StateFlow changed with `update`;
 * [onFix] comes from the location source on the main thread and only hands over to [worker].
 */
class LiveShare(
    private val api: LiveApi,
    private val me: () -> String?,
    private val groups: () -> List<Groups.Group>,
    private val members: (String) -> List<Groups.Member>,
    private val store: LiveStore,
    private val source: LocationSource,
    private val worker: Executor,
    private val later: (Long, Runnable) -> Unit,
    private val clock: () -> Long = System::currentTimeMillis,
    private val events: (String, Map<String, Any>) -> Unit = { _, _ -> },
    /** Asks the group copy on the phone to read its members again (names for the circles). */
    private val refreshGroup: (String) -> Unit = {},
) {
    private val flow = MutableStateFlow(LiveState())
    val state: StateFlow<LiveState> get() = flow

    @Volatile private var visible = false
    @Volatile private var listening = false
    @Volatile private var polling = false
    // the last point sent (worker thread only)
    private var lastSent: LiveRules.Point? = null
    private var lastSentAt = 0L
    // the groups I was active in at the last read, and their names (worker thread only): "trip over" and "left" once
    private var wasActive: Map<String, String> = emptyMap()

    // ---- reading what the state means (pure on the state; the screens and the tests call these) ----

    fun myShare(s: LiveState, groupId: String): Share? = me()?.let { id -> s.shares[groupId]?.firstOrNull { it.userId == id } }

    fun myState(s: LiveState, groupId: String, now: Long = clock()): LiveRules.ShareState? =
        myShare(s, groupId)?.let { LiveRules.shareState(it.paused, it.consentUntilMs, now) }

    fun activeGroups(s: LiveState, now: Long = clock()): List<Groups.Group> =
        groups().filter { myState(s, it.id, now) == LiveRules.ShareState.ACTIVE }

    fun sharing(s: LiveState, now: Long = clock()) = activeGroups(s, now).isNotEmpty()

    /** I have a share somewhere, none active, and at least one only paused: the pill shows "paused" with "resume". */
    fun paused(s: LiveState, now: Long = clock()): Boolean =
        !sharing(s, now) && groups().any { myState(s, it.id, now) == LiveRules.ShareState.PAUSED }

    /**
     * The groups the one consent card lists now (round 3, GL22 to GL26; `cards` and `card_runs` in
     * tools/fixtures/live-share.json): my share there was read (never guess), is missing or its consent ended, the
     * group's trip has not ended, and no mark from this phone stands. A mark ("not now", or left unchecked at the press)
     * stands until a consent of mine there ends after it (the next trip), so a group left out is never shown checked on
     * a later card. Every listed group opens checked.
     */
    fun cardGroups(s: LiveState, now: Long = clock()): List<Groups.Group> = groups().filter { g ->
        if (s.shares[g.id] == null) return@filter false
        if (tripEnded(g, now)) return@filter false
        val mine = myShare(s, g.id)
        val ended = mine != null && mine.consentUntilMs <= now
        if (mine != null && !ended) return@filter false
        val declined = store.declinedAt(g.id) ?: return@filter true
        ended && mine!!.consentUntilMs > declined
    }

    /** The later card's line (GL26): how many of my groups already share. */
    fun alsoCount(s: LiveState, now: Long = clock()): Int = activeGroups(s, now).size

    /** Members of a group (not me) with an active share there and not hidden from me: "3 on the mountain now". */
    fun onMap(s: LiveState, groupId: String, now: Long = clock()): List<Groups.Member> {
        val ids = s.shares[groupId].orEmpty().filter { it.userId != me() && LiveRules.shareState(it.paused, it.consentUntilMs, now) == LiveRules.ShareState.ACTIVE }
            .map { it.userId }.toSet() - s.blocked
        return members(groupId).filter { it.userId in ids }
    }

    /** Members of the group not on the map (one quiet line, no names). */
    fun notOnMap(s: LiveState, groupId: String, now: Long = clock()): Int =
        members(groupId).count { it.userId != me() } - onMap(s, groupId, now).size

    /** The points to draw: the server's answer minus mine, minus the gone, with a name from a shared group. */
    fun people(s: LiveState, now: Long = clock(), groupId: String? = null): List<Person> {
        val my = me()
        val names = HashMap<String, Pair<String, String>>()
        for (g in groups()) if (groupId == null || g.id == groupId) for (m in members(g.id)) names.putIfAbsent(m.userId, m.name to g.id)
        return s.positions.mapNotNull { p ->
            if (p.userId == my || p.userId in s.blocked) return@mapNotNull null
            val ageS = ((now - p.updatedAtMs) / 1000).coerceAtLeast(0)
            if (LiveRules.gone(ageS)) return@mapNotNull null
            val (name, gid) = names[p.userId] ?: return@mapNotNull null
            Person(p.userId, name, gid, p, ageS)
        }
    }

    /** My own member row in a group (the card's preview shows my circle and first name). */
    fun myMember(groupId: String): Groups.Member? = me()?.let { id -> members(groupId).firstOrNull { it.userId == id } }

    fun group(id: String): Groups.Group? = groups().firstOrNull { it.id == id }

    /** My groups and a group's members, as the group copy on the phone has them (the card's rows, the sheet). */
    fun myGroups(): List<Groups.Group> = groups()
    /** My user id (the emulator's scenes build a share for it). */
    fun meId(): String? = me()
    fun groupMembers(groupId: String): List<Groups.Member> = members(groupId)

    fun myPos(s: LiveState): Pos? = me()?.let { id -> s.positions.firstOrNull { it.userId == id } }

    data class Person(val userId: String, val name: String, val groupId: String, val pos: Pos, val ageS: Long) {
        val firstName: String get() = name.trim().substringBefore(' ').ifBlank { name }
        val age: LiveRules.Age get() = LiveRules.age(ageS)
    }

    // ---- the screens' calls ----

    /** The map with the pill is on screen and the app in the foreground (true), or not (false). */
    fun setVisible(v: Boolean) {
        visible = v
        worker.execute { adjust() }
    }

    /** Read my groups' shares and my blocks (the card, the box in the group sheet); positions only while sharing. */
    fun refresh() = worker.execute { read(withPositions = visible && sharing(flow.value)) }

    /** One group's yes (the `שיתוף מיקום` sheet's switch for a paused group never comes here: that is [pause]). */
    fun consent(groupId: String) = act {
        api.consent(groupId)
        read(withPositions = false)
        events("loc_share_start", mapOf("groups_count" to 1))
        adjust()
    }

    /**
     * The card's press (architect 17.12, conditions 1 and 3): nothing was sent before it. One `live_share_consent` per
     * still-checked group, each its own call and result; a phone mark for each unchecked group (there is no server
     * decline). [done] gets each checked group's result (true: saved) on the worker thread; one `loc_share_start` with
     * the count that took.
     */
    fun press(checked: List<String>, out: List<String>, done: (Map<String, Boolean>) -> Unit) {
        val at = clock()
        for (id in out) store.decline(id, at)
        if (out.isNotEmpty()) flow.update { it.copy(rev = it.rev + 1) }
        worker.execute {
            val res = LinkedHashMap<String, Boolean>()
            for (id in checked) res[id] = try { api.consent(id); true } catch (_: ServerError) { false } catch (_: Offline) { false }
            runCatching { read(withPositions = false) }
            val ok = res.values.count { it }
            if (ok > 0) events("loc_share_start", mapOf("groups_count" to ok))
            adjust()
            done(res)
        }
    }

    /** The card's "not now" (condition 5): a phone mark per listed group so the card does not come back this trip; nothing to the server. */
    fun notNow(groupIds: List<String>) { val at = clock(); for (id in groupIds) store.decline(id, at); flow.update { it.copy(rev = it.rev + 1) } }

    /** A single group's "not now" (kept for callers that close one group's card). */
    fun decline(groupId: String) = notNow(listOf(groupId))

    /** The pill's pause and resume: every group at once. */
    fun pauseAll(paused: Boolean) = act {
        api.pause(null, paused)
        if (paused) { events("loc_share_stop", mapOf("reason" to "paused")); lastSent = null }
        read(withPositions = false)
        adjust()
    }

    /** The group page's "stop" for one group (GL12). */
    fun pause(groupId: String, paused: Boolean) = act {
        api.pause(groupId, paused)
        if (paused) events("loc_share_stop", mapOf("reason" to "paused"))
        read(withPositions = false); adjust()
    }

    fun withdraw(groupId: String) = act {
        api.withdraw(groupId)
        events("loc_share_stop", mapOf("reason" to "withdrawn"))
        read(withPositions = false); adjust()
    }

    /** Hide from each other, both ways, in every group (server-enforced). */
    fun block(userId: String) = act {
        api.block(userId)
        flow.update { s -> s.copy(blocked = s.blocked + userId, positions = s.positions.filter { it.userId != userId }) }
    }

    /** The emulator's scenes (qa/run.sh, `live:*`): a state as the server would have answered; never in a store build path. */
    fun qaState(s: LiveState?) { frozen = s != null; if (s != null) flow.update { s } else flow.update { LiveState() } }
    @Volatile private var frozen = false

    fun clearNotice() = flow.update { it.copy(notice = null) }
    fun clearError() = flow.update { it.copy(error = null) }

    /** The location source's reading (main thread): handed to the worker. */
    fun onFix(lat: Double, lon: Double, acc: Double) {
        val at = clock()
        worker.execute { send(lat, lon, acc, at) }
    }

    // ---- inside (worker thread) ----

    private fun act(block: () -> Unit) = worker.execute {
        try { block() } catch (e: ServerError) {
            flow.update { it.copy(error = e.code) }
            if (e.code == "consent_ended" || e.code == "not_sharing") runCatching { read(withPositions = false) }
        } catch (e: Offline) { flow.update { it.copy(error = "offline") } }
    }

    // start or stop the location source and the reader to match "visible and sharing"
    private fun adjust() {
        val on = visible && sharing(flow.value)
        if (on && !source.permitted) {
            stopListening(); flow.update { it.copy(send = LiveState.Send.NO_PERMISSION) }; return
        }
        if (on && !listening) { listening = true; source.start { la, lo, ac -> onFix(la, lo, ac) } }
        if (!on) stopListening()
        if (on && flow.value.send == LiveState.Send.NO_PERMISSION) flow.update { it.copy(send = LiveState.Send.IDLE) }
        if (on && !polling) { polling = true; poll() }
    }

    private fun adjustQuiet() { if (listening) stopListening() }

    private fun stopListening() {
        if (listening) { listening = false; source.stop() }
        lastSent = null
        if (flow.value.send != LiveState.Send.IDLE) flow.update { it.copy(send = LiveState.Send.IDLE) }
    }

    private fun poll() {
        if (!(visible && sharing(flow.value))) { polling = false; return }
        runCatching { read(withPositions = true) }
        later(LiveRules.POLL_MS) { worker.execute { poll() } }
    }

    private fun send(lat: Double, lon: Double, acc: Double, at: Long) {
        if (frozen || !(visible && listening && sharing(flow.value))) return // stopped meanwhile: nothing goes out
        when (val r = LiveRules.point(lat, lon, acc)) {
            is LiveRules.Send.No -> flow.update { it.copy(send = if (r.reason == "outside_area") LiveState.Send.OUTSIDE else LiveState.Send.POOR) }
            is LiveRules.Send.Yes -> {
                if (!LiveRules.due(lastSent, lastSentAt, r.p, at)) return
                try {
                    api.write(r.p)
                    lastSent = r.p; lastSentAt = at
                    flow.update { it.copy(send = LiveState.Send.SENDING) }
                } catch (e: ServerError) {
                    when (e.code) {
                        "outside_area" -> flow.update { it.copy(send = LiveState.Send.OUTSIDE) }
                        "rate_limited" -> {}
                        "not_sharing" -> { read(withPositions = false); adjust() }
                        else -> flow.update { it.copy(send = LiveState.Send.OFFLINE) }
                    }
                } catch (_: Offline) {
                    // nothing is sent late: the next reading tries again
                    flow.update { it.copy(send = LiveState.Send.OFFLINE) }
                }
            }
        }
    }

    private fun read(withPositions: Boolean) {
        if (frozen) return
        val now = clock()
        val gs = groups()
        // no group or no session: nothing to ask the server
        if (gs.isEmpty() || me() == null) { flow.update { it.copy(shares = emptyMap(), positions = emptyList()) }; adjustQuiet(); return }
        try {
            val shares = gs.associate { it.id to api.shares(it.id) }
            val blocked = api.blocks()
            val pos = if (withPositions) api.positions() else null
            flow.update { s ->
                val next = s.copy(shares = shares, blocked = blocked, positions = pos ?: s.positions,
                    readAtMs = if (pos != null) now else s.readAtMs,
                    send = if (s.send == LiveState.Send.OFFLINE) LiveState.Send.IDLE else s.send)
                // not sharing (paused, ended, left): nobody else stays on my map (reciprocity)
                if (sharing(next, now)) next else next.copy(positions = emptyList())
            }
        } catch (_: Offline) {
            flow.update { it.copy(send = if (sharing(it)) LiveState.Send.OFFLINE else it.send) }
            return
        } catch (_: ServerError) {
            // no session, or a server without live location yet: keep what is drawn, try again at the next read
            return
        }
        notices(gs, now)
    }

    // the one-time lines: a new member in a group where I share, the trip over, I left
    private fun notices(gs: List<Groups.Group>, now: Long) {
        val s = flow.value
        val active = activeGroups(s, now).associate { it.id to it.name }
        var notice: LiveState.Notice? = null
        for ((gid, name) in wasActive) {
            val g = gs.firstOrNull { it.id == gid }
            if (g == null) { notice = LiveState.Notice.Left(name); events("loc_share_stop", mapOf("reason" to "left_group")) }
            else if (gid !in active && myState(s, gid, now) == LiveRules.ShareState.CONSENT_ENDED) {
                notice = LiveState.Notice.TripOver; events("loc_share_stop", mapOf("reason" to "trip_ended"))
            }
        }
        for (gid in active.keys) {
            val ids = members(gid).map { it.userId }.toSet()
            if (ids.isEmpty()) { refreshGroup(gid); continue }
            val known = store.known(gid)
            if (known != null) (ids - known - setOfNotNull(me())).firstOrNull()?.let { nid ->
                members(gid).firstOrNull { it.userId == nid }?.let { notice = LiveState.Notice.Joined(gid, it.name) }
            }
            store.setKnown(gid, ids)
        }
        wasActive = active
        if (notice != null) flow.update { it.copy(notice = notice) }
    }

    companion object {
        /** The day after the trip, 00:00 UTC, has passed: no card, the consent cannot start. */
        fun tripEnded(g: Groups.Group, now: Long): Boolean =
            g.endsOn?.let { now >= it.plusDays(1).atStartOfDay().toInstant(ZoneOffset.UTC).toEpochMilli() } ?: false

        /** The date the card says: the day after the trip, else 30 days from now (M-15); the server is the truth. */
        fun until(g: Groups.Group, now: Long): LocalDate =
            g.endsOn?.plusDays(1) ?: java.time.Instant.ofEpochMilli(now).atZone(ZoneOffset.UTC).toLocalDate().plusDays(30)
    }
}
