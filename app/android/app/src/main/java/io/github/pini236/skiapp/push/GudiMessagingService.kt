package io.github.pini236.skiapp.push

import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage

/**
 * Firebase's door into the app (M-16): a data-only message with the group id, and a new device token. Firebase calls
 * both on its own background thread (qa/system-boundaries.md); [Push] keeps what they touch thread-safe. Without a
 * Firebase project in the build (no google-services.json) neither is ever called.
 */
class GudiMessagingService : FirebaseMessagingService() {
    override fun onMessageReceived(message: RemoteMessage) {
        Push.onMessage(applicationContext, message.data)
    }

    override fun onNewToken(token: String) {
        Push.onNewToken(applicationContext, token)
    }
}
