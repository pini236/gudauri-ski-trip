package io.github.pini236.skiapp.push

import io.github.pini236.skiapp.group.GroupTab
import io.github.pini236.skiapp.redesign.PeopleRules
import java.time.LocalDate

/**
 * Push to a group admin on a join request (docs/ARCHITECTURE.md M-16; design/handoff/2026-12-16-join-request-push,
 * boards PU1 to PU15): the rules apart from Android, so PushRulesTest reads them against the shared fixture
 * tools/fixtures/push-rules.json, which the iPhone suite reads too.
 */
object PushRules {
    /** One of my groups, as the count sees it: am I its admin, and how many requests wait in it. */
    data class AdminGroup(val id: String, val admin: Boolean, val pending: Int)

    /** The count on the dock's menu button, the group tile and the Members tab (PU11 to PU13): only groups I run. */
    fun pendingForAdmin(groups: List<AdminGroup>): Int = groups.filter { it.admin }.sumOf { it.pending.coerceAtLeast(0) }

    /** The count's text: none at 0, "9+" from 10 (PU11). */
    fun dotText(n: Int): String? = when {
        n <= 0 -> null
        n >= 10 -> "9+"
        else -> n.toString()
    }

    /** The group tile's line (PU6, PU13): a meetup now first, then requests, then today's lines. */
    enum class TileLine { MEETUP, REQUESTS, REST }

    fun tileLine(meetNow: Boolean, requests: Int): TileLine = when {
        meetNow -> TileLine.MEETUP
        requests > 0 -> TileLine.REQUESTS
        else -> TileLine.REST
    }

    /** The tab a group opens on: an admin with requests waiting sees Members, where the box is (PU5, question 2). */
    fun openingTab(start: LocalDate?, end: LocalDate?, today: LocalDate, adminPending: Int): GroupTab =
        if (adminPending > 0) GroupTab.MEMBERS else PeopleRules.openingTab(start, end, today)

    private val UUID = Regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$")

    /**
     * The group a data message is about (server/CONTRACT.md, "Push to group admins"): only {"type": "join_request",
     * "group_id": <uuid>}; anything else is not shown. The id is also the notification's tag, so a later one replaces it.
     */
    fun groupOf(data: Map<String, String>): String? =
        data["group_id"]?.takeIf { data["type"] == "join_request" && UUID.matches(it) }?.lowercase()

    /** What the admin answered our ask (PU1): never asked, "not now", or yes (or the phone already allowed). */
    enum class Asked { NEVER, SKIPPED, YES;
        companion object { fun of(s: String?) = entries.firstOrNull { it.name.equals(s, ignoreCase = true) } ?: NEVER }
    }

    /** At the admin's first approve or decline: our sheet, nothing (already allowed: register quietly), or nothing at all. */
    enum class Ask { NONE, SHEET, ALREADY }

    fun ask(admin: Boolean, asked: Asked, phoneAllows: Boolean): Ask = when {
        !admin || asked != Asked.NEVER -> Ask.NONE
        phoneAllows -> Ask.ALREADY
        else -> Ask.SHEET
    }

    /** The row under the requests box: none, quiet "off · requests wait here" (PU2), or blocked in the phone (PU3). */
    enum class Row { NONE, QUIET, BLOCKED }

    /** [systemAsked]: the phone's own question was shown once, so a "no" there is the phone's switch, not ours. */
    fun row(admin: Boolean, asked: Asked, phoneAllows: Boolean, systemAsked: Boolean): Row = when {
        !admin || asked == Asked.NEVER -> Row.NONE
        asked == Asked.YES -> if (phoneAllows) Row.NONE else Row.BLOCKED
        !phoneAllows && systemAsked -> Row.BLOCKED
        else -> Row.QUIET
    }

    /**
     * Whether this phone's token should be on the server now (M-16: on every start while allowed). Only a registered
     * person (a guest never); never after "not now"; before any answer only for someone who already runs a group (a phone
     * that already allows notifications gets no sheet, PU9).
     */
    fun register(registered: Boolean, phoneAllows: Boolean, asked: Asked, adminAny: Boolean): Boolean =
        registered && phoneAllows && when (asked) {
            Asked.YES -> true
            Asked.SKIPPED -> false
            Asked.NEVER -> adminAny
        }
}
