package io.github.pini236.skiapp.whatsnew

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue

/** The run shelf lenses of WN (`WN3` to `WN7`): new this season (the six announced items), night runs, snow guns. */
enum class WnLens { NEW, NIGHT, SNOW }

/**
 * The one hand-off between the chrome (menu tile, pre-season tile, discovery moment) and the mountain screen
 * (shelf lens, approximate-route card). The chrome sets [requestedLens] or [requestedItem]; the mountain screen
 * opens it and clears the request. Main thread only (Compose state).
 */
object WhatsNewState {
    var requestedLens by mutableStateOf<WnLens?>(null)
    /** a whats-new item id to open its card directly (for example from the list or the before-you-go card) */
    var requestedItem by mutableStateOf<String?>(null)
}
