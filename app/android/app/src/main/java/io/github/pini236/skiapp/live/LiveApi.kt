package io.github.pini236.skiapp.live

import io.github.pini236.skiapp.server.Server
import org.json.JSONArray
import org.json.JSONObject
import java.time.Instant

/** One member's share in a group (`live_shares`). */
data class Share(val userId: String, val groupId: String, val consentedAtMs: Long, val consentUntilMs: Long, val paused: Boolean)

/** A point the server returned (`live_positions`): mine always, another member's only when the rules allow it. */
data class Pos(val userId: String, val latE4: Int, val lonE4: Int, val accM: Int, val updatedAtMs: Long)

/** The server's side of live location (server/CONTRACT.md, "Live location"). The unit tests pass a fake. */
interface LiveApi {
    fun consent(groupId: String): Long
    /** No group = every group (the pill). */
    fun pause(groupId: String?, paused: Boolean): Int
    fun withdraw(groupId: String)
    fun block(userId: String)
    fun unblock(userId: String)
    fun write(p: LiveRules.Point)
    fun positions(): List<Pos>
    fun shares(groupId: String): List<Share>
    fun blocks(): Set<String>
}

class ServerLiveApi(private val server: Server) : LiveApi {
    override fun consent(groupId: String): Long =
        ms(server.call("live_share_consent", JSONObject().put("group_id", groupId)).optString("consent_until"))

    override fun pause(groupId: String?, paused: Boolean): Int =
        server.call("live_share_pause", JSONObject().put("paused", paused).also { if (groupId != null) it.put("group_id", groupId) }).optInt("groups")

    override fun withdraw(groupId: String) { server.call("live_share_withdraw", JSONObject().put("group_id", groupId)) }
    override fun block(userId: String) { server.call("live_block", JSONObject().put("user_id", userId)) }
    override fun unblock(userId: String) { server.call("live_unblock", JSONObject().put("user_id", userId)) }

    override fun write(p: LiveRules.Point) {
        server.upsertMine("live_positions", "on_conflict=user_id", JSONObject().put("lat_e4", p.latE4).put("lon_e4", p.lonE4).put("acc_m", p.accM))
    }

    override fun positions(): List<Pos> = rows(server.select("live_positions", "select=user_id,lat_e4,lon_e4,acc_m,updated_at")).map {
        Pos(it.getString("user_id"), it.getInt("lat_e4"), it.getInt("lon_e4"), it.optInt("acc_m", 10), ms(it.optString("updated_at")))
    }

    override fun shares(groupId: String): List<Share> =
        rows(server.select("live_shares", "group_id=eq.${Server.enc(groupId)}&select=user_id,consented_at,consent_until,paused")).map {
            Share(it.getString("user_id"), groupId, ms(it.optString("consented_at")), ms(it.optString("consent_until")), it.optBoolean("paused"))
        }

    override fun blocks(): Set<String> = rows(server.select("live_blocks", "select=blocked")).map { it.getString("blocked") }.toSet()

    private fun rows(a: JSONArray) = (0 until a.length()).map { a.getJSONObject(it) }

    companion object {
        /** Postgres timestamps ("2027-01-15 00:00:00+00" or ISO); 0 when missing or unreadable. */
        fun ms(s: String?): Long {
            if (s.isNullOrBlank()) return 0L
            val iso = s.trim().replace(' ', 'T').let { if (Regex("[+-]\\d{2}$").containsMatchIn(it)) "$it:00" else it }
            return runCatching { java.time.OffsetDateTime.parse(iso).toInstant().toEpochMilli() }.getOrElse { runCatching { Instant.parse(iso).toEpochMilli() }.getOrDefault(0L) }
        }
    }
}
