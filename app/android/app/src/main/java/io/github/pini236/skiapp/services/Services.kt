package io.github.pini236.skiapp.services

import androidx.compose.runtime.compositionLocalOf
import io.github.pini236.skiapp.data.Geo
import org.json.JSONObject
import kotlin.math.hypot

/**
 * Useful places and MTA's live cameras (canvas page `svc`, round 3, approved 14.12.2026): `site/data/services.json`, built by
 * `tools/build-services.py` from OpenStreetMap (ODbL). Positions only from OSM; the cameras claim no position, each is tied to a
 * place of ours (a lift end or a cafe) and only ever said to be "near" it. A file with a higher `schema` is not used; a kind
 * this app does not know is left out.
 */
class Service(
    val id: String, val kind: String, val name: String?, val lat: Double, val lon: Double,
    /** the nearest station's lift and end ("top" / "bottom") within 600 m, and how far (m, rounded to 10) */
    val lift: String?, val end: String?, val nearM: Int?,
    /** only what OSM tags: opening_hours, fee, operator, and the object's own edit date */
    val hours: String?, val fee: Boolean?, val operator: String?, val date: String?,
) {
    val x get() = Geo.x(lon)
    val y get() = Geo.y(lat)
    val help get() = kind in Services.HELP
}

/**
 * One of MTA's cameras as the file has it: an anchor of ours, never a coordinate (architect, 14.12.2026): a lift's end ([lift],
 * [end]) of runs-and-lifts.json, or a place id ([placeId], named [place]) of places.json.
 */
class CamAnchor(val id: String, val name: String, val lift: String?, val end: String?, val placeId: String?, val place: String?,
    /** optional (Pini, 14.12.2026): a public YouTube live stream opened outside the app, and who runs it (a proper name); else [Services.camsUrl] */
    val url: String? = null, val source: String? = null) {
    /** the YouTube video id of [url], or null (then the camera is not shown at all: Pini, 14.12.2026) */
    val videoId: String? get() = Services.youtubeId(url)
}

/** A camera placed "about here" at its anchor (model metres, x east, y south): what the cameras mode draws. */
class Cam(val id: String, val name: String, val x: Float, val y: Float, val lift: String?, val end: String?, val place: String?,
    val url: String? = null, val source: String? = null)

/** What we know of the cameras' state. Only a server reading of MTA's page may say live; none exists yet (no `/api/status` field). */
sealed class CamsState {
    object NoReading : CamsState()
    object NoneLive : CamsState()
    class SomeLive(val live: Set<String>) : CamsState()
}

class Services private constructor(val items: List<Service>, val cams: List<CamAnchor>, val camsUrl: String, val attribution: String, val fetched: String) {
    companion object {
        val KINDS = listOf("wc", "atm", "parking", "fuel", "rental", "tickets", "kids", "view", "rescue", "pharmacy", "police")
        val HELP = setOf("rescue", "pharmacy", "police")
        const val CAMS_URL = "https://mta.ski/en/resorts/gudauri-kobi#webcams"
        /** architect (14.12.2026): a camera's own url only as https on these hosts; any other is dropped and the camera opens [camsUrl] */
        private val CAM_HOSTS = setOf("www.youtube.com", "youtube.com", "youtu.be", "mta.ski")
        fun camUrl(u: String?): String? = u?.takeIf { Regex("https://([^/?#:@]+)([/?#].*)?").matchEntire(it)?.groupValues?.get(1) in CAM_HOSTS }

        /**
         * Pini (14.12.2026): only cameras with a live stream are shown. The YouTube video id of a camera's url (`watch?v=<id>`,
         * `youtu.be/<id>`, `live/<id>`, 11 characters), or null for no url, a page that is not a video (MTA's) or a malformed id.
         */
        fun youtubeId(u: String?): String? {
            val url = camUrl(u) ?: return null
            val m = Regex("https://(?:www\\.)?youtube\\.com/watch\\?(?:[^#]*&)?v=([A-Za-z0-9_-]{11})(?:[&#].*)?").matchEntire(url)
                ?: Regex("https://youtu\\.be/([A-Za-z0-9_-]{11})(?:[?#].*)?").matchEntire(url)
                ?: Regex("https://(?:www\\.)?youtube\\.com/live/([A-Za-z0-9_-]{11})(?:[?#].*)?").matchEntire(url)
            return m?.groupValues?.get(1)
        }

        /** the cameras the app shows: only those with a YouTube video id; every count, chip, tile and mark reads this list */
        fun shown(anchors: List<CamAnchor>): List<CamAnchor> = anchors.filter { it.videoId != null }

        fun parse(json: String?): Services? = runCatching {
            val o = JSONObject(json ?: return null)
            if (o.optInt("schema", 1) > 1) return null
            val a = o.getJSONArray("items")
            val items = (0 until a.length()).map { a.getJSONObject(it) }.filter { it.optString("kind") in KINDS }.map { s ->
                val ll = s.getJSONArray("ll")
                Service(s.getString("id"), s.getString("kind"), s.optString("name").takeIf { s.has("name") && !s.isNull("name") && it.isNotBlank() },
                    ll.getDouble(0), ll.getDouble(1), s.optStringOrNull("lift"), s.optStringOrNull("end"), if (s.has("nearM")) s.getInt("nearM") else null,
                    s.optStringOrNull("hours"), if (s.has("fee")) s.getBoolean("fee") else null, s.optStringOrNull("operator"), s.optStringOrNull("date"))
            }
            val c = o.optJSONArray("cams")
            val cams = if (c == null) emptyList() else (0 until c.length()).map { c.getJSONObject(it) }.map { m ->
                CamAnchor(m.getString("id"), m.getString("name"), m.optStringOrNull("lift"), m.optStringOrNull("end"), m.optStringOrNull("placeId"), m.optStringOrNull("place"),
                    camUrl(m.optStringOrNull("url")), m.optStringOrNull("source"))
            }.filter { it.lift != null || it.placeId != null }.let(::shown)
            Services(items, cams, o.optString("camsUrl").ifBlank { CAMS_URL }, o.optString("attribution"), o.optString("fetched"))
        }.getOrNull()

        private fun JSONObject.optStringOrNull(k: String) = if (has(k) && !isNull(k)) optString(k).takeIf { it.isNotBlank() } else null
    }
}

/** The places screen's chips (round 3: `הכל` first, then help in red, then the kinds); fuel rides with parking, help is rescue, pharmacy, police. */
enum class UsefulChip(val key: String, val kinds: Set<String>) {
    ALL("all", emptySet()), HELP("help", Services.HELP), WC("wc", setOf("wc")), ATM("atm", setOf("atm")), PARKING("parking", setOf("parking", "fuel")),
    RENTAL("rental", setOf("rental")), TICKETS("tickets", setOf("tickets")), KIDS("kids", setOf("kids")), VIEW("view", setOf("view"));

    fun has(kind: String) = this == ALL || kind in kinds
}

/** Pure rules of the places screen (unit tested; the iPhone port follows the same). */
object UsefulRules {
    /** the chips shown: All and Help always (help even when OSM has none would be a lie, so only with places), then kinds with places */
    fun chips(items: List<Service>): List<UsefulChip> = UsefulChip.values().filter { c -> c == UsefulChip.ALL || items.any { c.has(it.kind) } }

    /** a chip's count; help has no count on its chip (round 1: a number there reads as a score), the caller does not show it */
    fun count(items: List<Service>, chip: UsefulChip) = items.count { chip.has(it.kind) }

    /** metres on the ground between a place and a model point */
    fun dist(s: Service, x: Float, y: Float) = hypot(s.x - x, s.y - y)

    /** the chip's places, nearest first with a location; without, help first then by kind order, then by id */
    fun list(items: List<Service>, chip: UsefulChip, x: Float?, y: Float?): List<Service> {
        val f = items.filter { chip.has(it.kind) }
        return if (x != null && y != null) f.sortedWith(compareBy<Service> { dist(it, x, y) }.thenBy { it.id })
        else f.sortedWith(compareBy<Service>({ if (it.help) 0 else 1 }, { Services.KINDS.indexOf(it.kind) }, { it.id }))
    }

    /** the nearest place of [kind] to a model point, or null */
    fun nearest(items: List<Service>, kind: String, x: Float, y: Float): Service? = items.filter { it.kind == kind }.minByOrNull { dist(it, x, y) }

    /** "one more of the kind nearby" in the card: the nearest other place of the same kind, within 1.5 km */
    fun another(items: List<Service>, s: Service): Service? =
        items.filter { it.kind == s.kind && it.id != s.id }.minByOrNull { dist(it, s.x, s.y) }?.takeIf { dist(it, s.x, s.y) <= 1500f }

    /** a distance as the app writes it: metres to the next 10 under 1 km, else km with one decimal */
    fun distText(m: Float): Pair<String, Boolean> = if (m < 995f) (((m + 5f) / 10f).toInt() * 10).toString() to false
        else "%.1f".format(java.util.Locale.ROOT, m / 1000f) to true

    /** OSM opening_hours: "24/7" is always open; anything else is shown as OSM writes it */
    fun alwaysOpen(hours: String?) = hours?.trim() == "24/7"

    /**
     * The cameras at their anchors: a lift's bottom or top end ([lifts] by name, its first or last point) or a place of places.json.
     * A camera whose anchor is not found is left out (never guessed).
     */
    fun cams(anchors: List<CamAnchor>, lifts: List<io.github.pini236.skiapp.data.Lift>, places: io.github.pini236.skiapp.places.Places?): List<Cam> = anchors.mapNotNull { a ->
        if (a.lift != null) {
            val p = lifts.firstOrNull { it.name == a.lift }?.pts?.takeIf { it.size >= 4 } ?: return@mapNotNull null
            val i = if (a.end == "top") p.size - 2 else 0
            Cam(a.id, a.name, p[i], p[i + 1], a.lift, a.end, null, a.url, a.source)
        } else {
            val pl = places?.places?.firstOrNull { it.id == a.placeId } ?: return@mapNotNull null
            Cam(a.id, a.name, Geo.x(pl.lon), Geo.y(pl.lat), null, null, pl.name ?: a.place, a.url, a.source)
        }
    }

    /**
     * The places screen's list: services.json and, from places.json, the station sheet's toilets and rescue posts (architect: no place
     * sits in both files; those kinds stay there). An id already in [items] is not added twice.
     */
    fun withStationPlaces(items: List<Service>, places: io.github.pini236.skiapp.places.Places?): List<Service> {
        places ?: return items
        val have = items.mapTo(HashSet()) { it.id }
        val more = places.places.filter { (it.kind == "wc" || it.kind == "aid") && it.id !in have }.map { p ->
            Service(p.id, if (p.kind == "aid") "rescue" else "wc", p.name, p.lat, p.lon, null, null, null, null, null, null, null)
        }
        return items + more
    }

    /** the cameras' line and button (boards SC11 to SC13): no reading, none live, some live */
    fun camsLive(state: CamsState): Int = (state as? CamsState.SomeLive)?.live?.size ?: 0
}

/** The useful places and cameras, for every screen that shows them (MainActivity provides it): null when the file is missing or unreadable. */
val LocalServices = compositionLocalOf<Services?> { null }
