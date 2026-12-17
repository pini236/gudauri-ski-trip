package io.github.pini236.skiapp.push

/**
 * The device token's life on the server (M-16, server/CONTRACT.md "Push to group admins"): registered on every start
 * while it should be ([PushRules.register]), registered again when Firebase hands a new one, and taken off on sign-out
 * and when it should no longer be there (the person said "not now" later, or the phone's switch went off).
 *
 * Threads (qa/system-boundaries.md): [sync] runs on the IO dispatcher, [newToken] on Firebase's own thread
 * (FirebaseMessagingService.onNewToken), [signOut] on the IO dispatcher before the session is dropped. Each reads the
 * kept token and writes it back, so all three are @Synchronized on this object. The token itself is never logged.
 */
class PushTokens(private val client: Client, private val kept: Kept) {
    /** The two server actions; each may throw (no signal, no session): the kept token then stays as it was. */
    interface Client {
        fun register(token: String)
        fun unregister(token: String)
    }

    /** The token this phone last put on the server (null: none), kept on the phone. */
    interface Kept {
        var sent: String?
    }

    /** [want]: [PushRules.register] now; [token]: Firebase's token, null when there is no Firebase project in this build. */
    @Synchronized fun sync(want: Boolean, token: String?): Boolean {
        val old = kept.sent
        if (!want || token == null) {
            if (old != null && runCatching { client.unregister(old) }.isSuccess) kept.sent = null
            return false
        }
        if (old != null && old != token) runCatching { client.unregister(old) }
        return runCatching { client.register(token) }.isSuccess.also { if (it) kept.sent = token }
    }

    /** Firebase's new token (onNewToken): put on the server only if a token was already there, or it should be now. */
    @Synchronized fun newToken(token: String, want: Boolean): Boolean = if (kept.sent != null || want) sync(true, token) else false

    /** Before the session is dropped: the token comes off while the server still knows who I am. */
    @Synchronized fun signOut() {
        val old = kept.sent ?: return
        runCatching { client.unregister(old) }
        kept.sent = null // off the phone either way: the next session registers afresh, and the server drops stale ones
    }
}
