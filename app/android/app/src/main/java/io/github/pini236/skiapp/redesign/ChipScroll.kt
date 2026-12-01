package io.github.pini236.skiapp.redesign

/**
 * Where the shelf's chip row scrolls so the lit chip is fully in view. The scroll value counts from the row's START edge
 * (the right edge in Hebrew), while a chip's position is measured from the content's left edge: in a right-to-left row the
 * chip's start-side offset is contentWidth - (left + width). Returns null when the chip is already in view.
 */
internal object ChipScroll {
    fun target(scroll: Int, viewport: Int, content: Int, left: Int, width: Int, rtl: Boolean, margin: Int): Int? {
        val start = if (rtl) content - (left + width) else left
        return when {
            start < scroll -> (start - margin).coerceAtLeast(0)
            start + width > scroll + viewport -> start + width - viewport + margin
            else -> null
        }
    }
}
