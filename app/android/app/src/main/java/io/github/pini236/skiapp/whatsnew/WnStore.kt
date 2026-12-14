package io.github.pini236.skiapp.whatsnew

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue

/**
 * The read "new this season" files for the mountain screen: set once the site data is read (MainActivity's loader, a
 * background thread, so it is posted to the main thread there), null when this version cannot read them.
 */
object WnStore {
    var data by mutableStateOf<WhatsNew.Data?>(null)
}
