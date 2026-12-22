package io.github.pini236.skiapp.redesign

import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/**
 * Part 7 of the redesign: the architect's conditions on the fonts (docs/ARCHITECTURE.md, 23.11.2026): the new fonts
 * together within 600 KB in the package, and every packed font with its licence beside it.
 */
class GudiFontTest {
    private val root = generateSequence(File("").absoluteFile) { it.parentFile }.first { File(it, "app/android/licenses").isDirectory }

    @Test fun theNewFontsAreWithinTheBudget() {
        val new = listOf("fredoka", "rubik").map { File(root, "app/android/app/src/main/res/font/$it.ttf") }
        val total = new.sumOf { it.length() }
        assertTrue("the new fonts are $total bytes, over 600 KB", total in 1..600_000L)
    }

    @Test fun theFontsCarryTheirLicences() {
        for (f in listOf("Fredoka", "Rubik")) {
            val ofl = File(root, "app/android/licenses/OFL-$f.txt")
            assertTrue(f, ofl.isFile && ofl.readText().contains("SIL Open Font License", ignoreCase = true))
            assertTrue(f, File(root, "app/android/licenses/NOTICE.txt").readText().contains(f))
        }
    }

    @Test fun everyWeightOfTheBoardIsMade() {
        assertTrue(GudiFont.WEIGHTS.toList() == listOf(300, 400, 500, 600, 700, 900))
    }
}
