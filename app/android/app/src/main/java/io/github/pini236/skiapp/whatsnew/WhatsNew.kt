package io.github.pini236.skiapp.whatsnew

import org.json.JSONArray
import org.json.JSONObject

/**
 * "New this season" (WN, 14.12.2026): the reader of site/data/whats-new.json and site/data/new-routes.json.
 * Pure (org.json only), so the unit tests and the iPhone port read the same files with the same rules.
 *
 * Accuracy (decision 110): an [Route] is approximate: our own coarse line, never measured. Nothing may compute a
 * length, drop, slope or profile from [Route.g]; the only number shown is MTA's ([Route.mtaLenM]).
 * A route whose [Route.replacedBy] names a piste is not drawn (the real line in runs-and-lifts.json wins).
 */
object WhatsNew {
    const val SCHEMA = 1

    enum class Kind { RUN, LIFT, NIGHT, SNOW, INFO }

    class Item(
        val id: String,
        val kind: Kind,
        val sec: String,
        val announced: Boolean,
        /** piste key, route id or null */
        val ref: String?,
        val map: String,
        val routes: List<String>,
        val refs: List<String>,
        val mtaLenM: Int?,
        /** "kobi" when the item sits on the Kobi face */
        val side: String?,
        val count: Int?,
        val srcUrl: String,
        val title: Map<String, String>,
        val sub: Map<String, String>,
        /** extra numbers of the night, snow and before-you-go items, as published (never computed) */
        val extra: Map<String, Double>,
        val opening: String?,
    ) {
        fun title(lang: String) = title[lang] ?: title["en"] ?: id
        fun sub(lang: String) = sub[lang] ?: sub["en"]
    }

    /**
     * What an approximate route may be used for (architect 14.12.2026, condition 4; shared cases in
     * tools/fixtures/approx-routes-use.json). Every caller that would compute something from a line asks first.
     */
    private val ALLOWED = setOf("draw", "frame", "tap", "mark", "mta_length")
    fun allows(use: String) = use in ALLOWED

    class Route(
        val id: String,
        /** the missing[] run name for a run (architect), null for a lift */
        val key: String?,
        val name: String,
        val kind: String,
        val color: String?,
        val confidence: String,
        val mtaLenM: Int?,
        val replacedBy: String?,
        /** lat, lon pairs; empty for a tag on an existing lift ([onLift]) */
        val g: List<DoubleArray>,
        val onLift: Long?,
        val lit: Boolean,
        val snow: Boolean,
    ) {
        val isRun get() = kind == "run"
        /** drawn only while no real line replaced it, and only when it has a line of its own */
        val drawable get() = replacedBy == null && g.size >= 2
    }

    class Data(val rev: Int, val mtaUrl: String, val items: List<Item>, val routes: Map<String, Route>) {
        /** the number on the mark and the menu tile: only MTA-announced items (WN00) */
        val announcedCount get() = items.count { it.announced }
        val announced get() = items.filter { it.announced }
        fun route(id: String) = routes[id]
        fun drawableRoutes() = routes.values.filter { it.drawable }
        fun item(id: String) = items.firstOrNull { it.id == id }
        /** the item that owns a route (the tour card to open when its line is tapped) */
        fun itemForRoute(routeId: String) = items.firstOrNull { routeId in it.routes && (it.kind == Kind.RUN || it.kind == Kind.LIFT) }
        /** night lens: lit pistes (refs) and lit routes; snow lens likewise */
        fun nightRefs() = items.filter { it.kind == Kind.NIGHT }.flatMap { it.refs }
        fun snowRefs() = items.filter { it.kind == Kind.SNOW }.flatMap { it.refs }
        fun nightRoutes() = routes.values.filter { it.lit && it.drawable }
        fun snowRoutes() = routes.values.filter { it.snow && it.drawable }
    }

    private fun strs(a: JSONArray?) = if (a == null) emptyList() else List(a.length()) { a.getString(it) }

    private fun kindOf(s: String) = when (s) {
        "run" -> Kind.RUN; "lift" -> Kind.LIFT; "night" -> Kind.NIGHT; "snow" -> Kind.SNOW
        "service-info" -> Kind.INFO; else -> null
    }

    private fun intOrNull(o: JSONObject, k: String) = if (o.has(k) && !o.isNull(k)) o.getInt(k) else null

    /** Routes from new-routes.json; null when the file is not readable by this version (higher schema, bad shape). */
    fun parseRoutes(json: String): Map<String, Route>? = runCatching {
        val o = JSONObject(json)
        if (o.optInt("schema", 0) != SCHEMA) return null
        val a = o.getJSONArray("routes")
        val out = LinkedHashMap<String, Route>()
        for (i in 0 until a.length()) {
            val r = a.getJSONObject(i)
            if (!r.optBoolean("approximate", false)) return null // never draw an unmarked line in the approximate look
            val gA = r.optJSONArray("g")
            val g = if (gA == null) emptyList() else List(gA.length()) { val p = gA.getJSONArray(it); doubleArrayOf(p.getDouble(0), p.getDouble(1)) }
            val id = r.getString("id")
            out[id] = Route(
                id, r.optString("key").ifEmpty { null }, r.getString("name"), r.getString("kind"), r.optString("color").takeIf { r.has("color") && !r.isNull("color") },
                r.getString("confidence"), intOrNull(r, "mtaLenM"),
                r.optString("replacedBy").takeIf { r.has("replacedBy") && !r.isNull("replacedBy") },
                g, if (r.has("onLift") && !r.isNull("onLift")) r.getLong("onLift") else null,
                r.optBoolean("lit", false), r.optBoolean("snow", false),
            )
        }
        out
    }.getOrNull()

    /** The list from whats-new.json joined with the routes; null when this version cannot read it. */
    fun parse(whatsNew: String, newRoutes: String?): Data? = runCatching {
        val o = JSONObject(whatsNew)
        if (o.optInt("schema", 0) != SCHEMA) return null
        val routes = newRoutes?.let { parseRoutes(it) } ?: emptyMap()
        val a = o.getJSONArray("items")
        val items = ArrayList<Item>()
        for (i in 0 until a.length()) {
            val it = a.getJSONObject(i)
            val kind = kindOf(it.getString("kind")) ?: continue // a kind this version does not know is skipped
            val text = it.getJSONObject("text")
            val title = HashMap<String, String>(); val sub = HashMap<String, String>()
            for (l in text.keys()) {
                val t = text.getJSONObject(l)
                title[l] = t.getString("title")
                if (t.has("sub")) sub[l] = t.getString("sub")
            }
            val extra = HashMap<String, Double>()
            for (k in listOf("snowKm", "snowNewKm", "guns", "runs", "insuranceGel", "cams")) if (it.has(k)) extra[k] = it.getDouble(k)
            items += Item(
                it.getString("id"), kind, it.optString("sec", "more"), it.getBoolean("announced"),
                it.optString("ref").takeIf { r -> it.has("ref") && !it.isNull("ref") && r.isNotEmpty() },
                it.optString("map", "none"), strs(it.optJSONArray("routes")), strs(it.optJSONArray("refs")),
                intOrNull(it, "mtaLenM"), it.optString("side").ifEmpty { null }, intOrNull(it, "count"),
                it.optJSONObject("src")?.optString("url").orEmpty(), title, sub, extra,
                it.optString("opening").ifEmpty { null },
            )
        }
        Data(o.optInt("rev", 0), o.optJSONObject("mta")?.optString("url").orEmpty(), items, routes)
    }.getOrNull()

    /** MTA's length as the card shows it: "3.0" km for a run, metres for a lift; null when MTA published none. */
    fun mtaKm(m: Int?): String? = m?.let { String.format(java.util.Locale.US, "%.1f", it / 1000.0) }
}
