package io.github.pini236.skiapp.redesign

/** The shelf and the food sheet are modal: a tap on the mountain behind them does not pick a run (a run card under the shelf, 1.12.2026). */
internal object MountainPick {
    fun allowed(foodOpen: Boolean, shelfOpen: Boolean): Boolean = !foodOpen && !shelfOpen
}
