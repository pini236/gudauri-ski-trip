package io.github.pini236.skiapp.redesign

import org.junit.Assert.assertEquals
import org.junit.Test

class MountainPickTest {
    @Test fun aTapPicksARunOnlyWhenNoModalSheetIsOpen() {
        assertEquals(true, MountainPick.allowed(foodOpen = false, shelfOpen = false))
        assertEquals(false, MountainPick.allowed(foodOpen = true, shelfOpen = false))
        assertEquals(false, MountainPick.allowed(foodOpen = false, shelfOpen = true))
        assertEquals(false, MountainPick.allowed(foodOpen = true, shelfOpen = true))
    }
}
