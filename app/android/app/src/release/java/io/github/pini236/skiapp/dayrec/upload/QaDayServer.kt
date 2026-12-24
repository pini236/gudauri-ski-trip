package io.github.pini236.skiapp.dayrec.upload

import android.content.Context

/** Release builds have no stand-in for the day summaries' server. */
object QaDayServer {
    fun api(c: Context): Uploader.Api? = null
    fun everyMs(c: Context): Long? = null
    fun use(c: Context, seconds: Int) = Unit
}
