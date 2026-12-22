package io.github.pini236.skiapp.push

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateMapOf
import androidx.compose.runtime.setValue
import io.github.pini236.skiapp.MainActivity
import io.github.pini236.skiapp.R
import io.github.pini236.skiapp.group.GroupApi
import io.github.pini236.skiapp.i18n.Lang
import io.github.pini236.skiapp.meet.Reminders
import io.github.pini236.skiapp.qa.Qa
import io.github.pini236.skiapp.server.Server
import io.github.pini236.skiapp.telemetry.Telemetry
import org.json.JSONObject
import java.util.concurrent.TimeUnit

/**
 * Push to a group admin on a join request, on Android (docs/ARCHITECTURE.md M-16; design PU1 to PU15): the channel,
 * the notification built from the app's own words (the message carries only the group id), the device token through
 * [PushTokens], what the admin answered our ask, and the count of requests waiting in the groups I run.
 *
 * Firebase is set up only when the build had google-services.json (a CI secret; app/build.gradle.kts turns it into the
 * resources Firebase reads at start). Without it there is no Firebase app, [token] is null, nothing registers, and the
 * counts in the app work all the same.
 */
object Push {
    const val CHANNEL = "group_requests"
    private const val PREFS = "push"
    private const val NOTIFY_ID = 7301

    // --- The count (PU11 to PU15): per group I run, how many requests wait. Main thread only (Compose state). ---------

    private val perGroup = mutableStateMapOf<String, Int>()

    /** Bumped when a push arrives (from Firebase's thread, posted to main): the screens read the counts again. */
    var dirty by mutableIntStateOf(0)
        private set

    val total: Int get() = PushRules.pendingForAdmin(perGroup.map { PushRules.AdminGroup(it.key, true, it.value) })

    fun pendingIn(groupId: String): Int = perGroup[groupId] ?: 0

    /** All my groups' counts at once ([GroupApi.adminPending]); the groups I no longer run drop out. */
    fun setAll(counts: Map<String, Int>) {
        perGroup.keys.retainAll(counts.keys)
        for ((g, n) in counts) if (perGroup[g] != n) perGroup[g] = n
    }

    /** One group as its page has just read it: decided the last request, or another admin did (PU14). */
    fun setGroup(groupId: String, admin: Boolean, pending: Int) {
        val n = if (admin) pending else 0
        if (n == 0) perGroup.remove(groupId) else if (perGroup[groupId] != n) perGroup[groupId] = n
    }

    fun clear() = perGroup.clear()

    /** Reads the counts again from the server (or the pretend one); keeps the last ones when there is no answer. */
    suspend fun load(api: GroupApi?) {
        val m = api ?: return
        if (m.me() == null) { clear(); return }
        val counts = runCatching { m.adminPending() }.getOrNull() ?: return
        setAll(counts)
        if (Qa.enabled) Qa.log("push pending $total")
    }

    // --- What the admin answered (PU1 to PU3), kept on the phone ------------------------------------------------------

    private fun prefs(c: Context) = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun asked(c: Context): PushRules.Asked = PushRules.Asked.of(prefs(c).getString("asked", null))
    fun setAsked(c: Context, a: PushRules.Asked) = prefs(c).edit().putString("asked", a.name.lowercase()).apply()
    fun systemAsked(c: Context) = prefs(c).getBoolean("system_asked", false)
    fun markSystemAsked(c: Context) = prefs(c).edit().putBoolean("system_asked", true).apply()

    /** The phone lets this app's request alerts through: the permission, the app's switch, and our channel's. */
    fun phoneAllows(c: Context): Boolean {
        if (!Reminders.allowed(c)) return false
        val nm = c.getSystemService(NotificationManager::class.java) ?: return false
        if (!nm.areNotificationsEnabled()) return false
        val ch = nm.getNotificationChannel(CHANNEL)
        return ch == null || ch.importance != NotificationManager.IMPORTANCE_NONE
    }

    /** One `notif_permission` per decision (docs/GROWTH.md): granted, denied, already, skipped. No ids. */
    fun measure(state: String) {
        Telemetry.event("notif_permission", mapOf("state" to state))
        Qa.log("push permission $state")
    }

    // --- The channel and the notification (PU4) ---------------------------------------------------------------------

    fun channel(ctx: Context) {
        val c = Lang.wrap(ctx)
        val nm = c.getSystemService(NotificationManager::class.java) ?: return
        nm.createNotificationChannel(NotificationChannel(CHANNEL, c.getString(R.string.app_push_channel), NotificationManager.IMPORTANCE_HIGH)
            .apply { description = c.getString(R.string.app_push_channel_sub) })
    }

    /**
     * "A new request in your group" / "Someone is waiting for your OK.", in the app's language; no name, no group name
     * and no count. The tag is the group id, so a later one replaces the earlier (M-16 e). A tap opens that group's
     * Members tab with the requests box on top (PU5).
     */
    fun show(ctx: Context, groupId: String) {
        val c = Lang.wrap(ctx)
        val nm = c.getSystemService(NotificationManager::class.java) ?: return
        channel(c)
        if (!phoneAllows(c)) { Qa.log("push not allowed"); return }
        val open = PendingIntent.getActivity(c, 0, Intent(c, MainActivity::class.java)
            .setData(Uri.parse("gudi-push://group/$groupId")) // its own intent per group, whatever the request code
            .putExtra(MainActivity.OPEN, "group/$groupId/members")
            .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val n = Notification.Builder(c, CHANNEL)
            .setSmallIcon(R.drawable.ic_notify).setColor(0xFF0B7F77.toInt())
            .setContentTitle(c.getString(R.string.app_push_title))
            .setContentText(c.getString(R.string.app_push_body))
            .setCategory(Notification.CATEGORY_SOCIAL)
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setContentIntent(open).setAutoCancel(true).build()
        nm.notify(groupId, NOTIFY_ID, n)
        Qa.log("push shown")
    }

    /** The opened group's alert is no longer needed once its box is on screen. */
    fun cancel(ctx: Context, groupId: String) {
        ctx.getSystemService(NotificationManager::class.java)?.cancel(groupId, NOTIFY_ID)
    }

    /** A data message arrived (Firebase's thread): the alert, then the counts are read again on the main thread. */
    fun onMessage(ctx: Context, data: Map<String, String>) {
        val g = PushRules.groupOf(data) ?: return
        show(ctx, g)
        Handler(Looper.getMainLooper()).post { dirty++ }
    }

    // --- The token (M-16 c) -----------------------------------------------------------------------------------------

    @Volatile private var tokens: PushTokens? = null

    fun tokens(ctx: Context): PushTokens = tokens ?: synchronized(this) {
        tokens ?: run {
            val c = ctx.applicationContext
            val server = Server.of(c)
            PushTokens(object : PushTokens.Client {
                override fun register(token: String) {
                    server.call("register_push_token", JSONObject().put("token", token).put("platform", "android").put("env", "prod"))
                }
                override fun unregister(token: String) { server.call("unregister_push_token", JSONObject().put("token", token)) }
            }, object : PushTokens.Kept {
                override var sent: String?
                    get() = prefs(c).getString("sent", null)
                    set(v) { prefs(c).edit().apply { if (v == null) remove("sent") else putString("sent", v) }.apply() }
            }).also { tokens = it }
        }
    }

    /** Firebase's token, or null when this build has no Firebase project (or it does not answer in 10 s). Blocking. */
    fun token(ctx: Context): String? = runCatching {
        if (com.google.firebase.FirebaseApp.getApps(ctx).isEmpty()) return null
        com.google.android.gms.tasks.Tasks.await(com.google.firebase.messaging.FirebaseMessaging.getInstance().token, 10, TimeUnit.SECONDS)
    }.getOrNull()

    /**
     * On every start and after an answer (IO thread): the token on the server if it should be ([PushRules.register]),
     * off it if not. [registered]: a signed-in account (a guest never); [adminAny]: I run at least one group.
     */
    fun refresh(ctx: Context, registered: Boolean, adminAny: Boolean) {
        val want = PushRules.register(registered, phoneAllows(ctx), asked(ctx), adminAny)
        prefs(ctx).edit().putBoolean("want", want).apply()
        val t = tokens(ctx)
        if (want) channel(ctx)
        val ok = t.sync(want, if (want) token(ctx) else null)
        if (Qa.enabled) Qa.log("push token ${if (want) (if (ok) "on" else "none") else "off"}")
    }

    /** Firebase's new token (its own thread). */
    fun onNewToken(ctx: Context, token: String) {
        tokens(ctx).newToken(token, prefs(ctx).getBoolean("want", false))
    }

    /** Before signing out or deleting the account (IO thread, the session still there). */
    fun signOut(ctx: Context) {
        tokens(ctx).signOut()
        prefs(ctx).edit().putBoolean("want", false).apply()
    }
}
