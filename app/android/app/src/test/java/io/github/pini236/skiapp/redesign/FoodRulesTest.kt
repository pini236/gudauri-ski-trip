package io.github.pini236.skiapp.redesign

import io.github.pini236.skiapp.data.Lift
import io.github.pini236.skiapp.places.Places
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class FoodRulesTest {
    private val json = """{"schema":1,"stations":[
      {"id":"gb","ll":[42.47,44.49],"ends":[{"liftId":1,"end":"bottom"}],"info":"some","places":[{"p":"a","d":58},{"p":"b","d":77}]},
      {"id":"gt","ll":[42.48,44.5],"ends":[{"liftId":1,"end":"top"}],"info":"some","places":[{"p":"c","d":40}]}],
     "places":[
      {"id":"a","kind":"food","name":"Dunkin","ll":[42.47,44.49]},
      {"id":"a2","kind":"food","name":"Dunkin","ll":[42.47,44.49]},
      {"id":"b","kind":"cafe","name":"Cafe","ll":[42.47,44.49]},
      {"id":"c","kind":"food","name":"Top","ll":[42.48,44.5],"seasonal":true},
      {"id":"d","kind":"cafe","name":"Run","ll":[42.48,44.5],"slope":true,"liftId":1},
      {"id":"w","kind":"wc","name":"WC","ll":[42.48,44.5]}]}"""
    private fun lift() = Lift("Goodaura", "gondola", FloatArray(0), "1")

    @Test fun listAndOrder() {
        val p = Places.parse(json)!!
        val r = FoodRules.items(p, listOf(lift()), { it.id == "a" || it.id == "b" }, { if (it.id == "c") 2500f else 2000f })
        assertEquals(4, r.size)
        assertEquals("a", r[0].place.id); assertEquals("b", r[1].place.id)
        assertEquals(60, (r[0].where as FoodWhere.FromLift).metres)
        assertTrue(r[2].where is FoodWhere.NearTop || r[2].where is FoodWhere.OnRun)
        assertEquals("c", r[2].place.id)
        assertTrue(r[3].where is FoodWhere.OnRun)
    }

    /** 30.11.2026 (Pini's phone): a station that lists an unnamed magic carpet first said "ליד התחנה התחתונה של " with no name. */
    @Test fun anUnnamedLiftIsNeverTheName() {
        val two = """{"schema":1,"stations":[
          {"id":"gb","ll":[42.47,44.49],"ends":[{"liftId":2,"end":"bottom"},{"liftId":1,"end":"bottom"}],"info":"some","places":[{"p":"a","d":58}]},
          {"id":"cb","ll":[42.48,44.5],"ends":[{"liftId":2,"end":"bottom"}],"info":"some","places":[{"p":"b","d":40}]}],
         "places":[
          {"id":"a","kind":"food","name":"Dunkin","ll":[42.47,44.49]},
          {"id":"b","kind":"cafe","name":"Cafe","ll":[42.48,44.5]}]}"""
        val p = Places.parse(two)!!
        val carpet = Lift("", "magic_carpet", FloatArray(0), "2")
        val r = FoodRules.items(p, listOf(carpet, lift()), { false }, { 0f }).associateBy { it.place.id }
        // the real lift names the place; a station with only the carpet names no lift, so the screen says "near the bottom station" alone
        assertEquals("Goodaura", (r.getValue("a").where as FoodWhere.NearBottom).lift)
        assertTrue((r.getValue("b").where as FoodWhere.NearBottom).lift.isEmpty())
        // a village place at a station with no named lift has no honest "metres from the lift" sentence
        val vil = FoodRules.items(p, listOf(carpet, lift()), { it.id == "b" }, { 0f }).associateBy { it.place.id }
        assertTrue(vil.getValue("b").where is FoodWhere.None)
    }

    // ---- the village split over the real files (30.11.2026: the app said "בכפר · 0": the village view was made with no geo)
    private val root = generateSequence(java.io.File("").absoluteFile) { it.parentFile }.first { java.io.File(it, "app/android/app/src/main/assets/redesign").isDirectory }

    @Test fun theRealFilesSplitTheVillageAndTheMountain() {
        val assets = java.io.File(root, "app/android/app/src/main/assets/redesign")
        val geo = org.json.JSONObject(java.io.File(assets, "peak-poc.json").readText()).getJSONObject("geo")
            .let { doubleArrayOf(it.getDouble("lat0"), it.getDouble("lon0"), it.getDouble("kx"), it.getDouble("ky")) }
        val view = PeakData.village(java.io.File(assets, "village/village.json").readText(), geo)
        val places = Places.parse(java.io.File(root, "site/data/places.json").readText())!!
        val r = FoodRules.items(places, emptyList(), { FoodMap.inPicture(view, it) }, { 0f })
        assertEquals(25, r.size)
        assertEquals(16, r.count { it.inVillage })
        assertEquals(9, r.count { !it.inVillage })
        // without the mountain's geo the picture holds nothing (the bug)
        val blind = PeakData.village(java.io.File(assets, "village/village.json").readText())
        assertEquals(0, r.count { FoodMap.inPicture(blind, it.place) })
    }

    @Test fun sheetSettlesOnTheNearestStopAndAFlingJumpsOne() {
        assertEquals(FoodMap.PEEK_DP, FoodMap.settle(300f, 0f), 0f)
        assertEquals(FoodMap.HALF_DP, FoodMap.settle(400f, 0f), 0f)
        assertEquals(FoodMap.HALF_DP, FoodMap.settle(230f, 1500f), 0f)
        assertEquals(FoodMap.PEEK_DP, FoodMap.settle(440f, -1500f), 0f)
    }

    @Test fun pinsHideBelowTheSheetAndAboveTheTop() {
        assertTrue(FoodMap.pinShown(100f, 500f, 1000f, 150f, 1200f, 40f))
        assertTrue(!FoodMap.pinShown(100f, 1180f, 1000f, 150f, 1200f, 40f))   // within the gap of the sheet's edge
        assertTrue(!FoodMap.pinShown(100f, 100f, 1000f, 150f, 1200f, 40f))    // under the buttons
        assertTrue(!FoodMap.pinShown(1100f, 500f, 1000f, 150f, 1200f, 40f))   // off the side
    }

    @Test fun aPinIsDrawnOnlyWhenItsWholeCircleIsInside() {
        assertTrue(FoodMap.pinShown(100f, 500f, 1000f, 150f, 1200f, 40f, 30f))
        assertTrue(!FoodMap.pinShown(990f, 500f, 1000f, 150f, 1200f, 40f, 30f))   // cut by the right edge
        assertTrue(!FoodMap.pinShown(10f, 500f, 1000f, 150f, 1200f, 40f, 30f))    // cut by the left edge
        assertTrue(!FoodMap.pinShown(100f, 170f, 1000f, 150f, 1200f, 40f, 30f))   // cut by the top bar's limit
        assertTrue(!FoodMap.pinShown(100f, 1150f, 1000f, 150f, 1200f, 40f, 30f))  // cut by the sheet
    }

    @Test fun theMeetPillNeedsAGroupAndAFlow() {
        assertTrue(FoodMap.meetPillShown(1, true))
        assertTrue(FoodMap.meetPillShown(3, true))
        assertTrue(!FoodMap.meetPillShown(0, true))    // a guest, or no group
        assertTrue(!FoodMap.meetPillShown(2, false))   // no meetup flow to open
    }

    @Test fun byDistanceSortsNearestFirst() {
        val p = Places.parse(json)!!
        val r = FoodRules.items(p, listOf(lift()), { false }, { 0f })
        val g = io.github.pini236.skiapp.data.Geo
        val s = FoodMap.byDistance(r, g.x(44.5), g.y(42.48))
        assertEquals(s.minByOrNull { (g.x(it.place.lon) - g.x(44.5)).let { d -> d * d } + (g.y(it.place.lat) - g.y(42.48)).let { d -> d * d } }!!.place.id, s[0].place.id)
    }
}
