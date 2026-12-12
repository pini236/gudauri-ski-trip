# Part 5: Dynamic Type (board IP5)

**Adapts:** `2026-11-23-redesign-everyone` section 1 (text to 200 percent, huge numbers to 130 percent, layout changes, never cut). iOS today fixes sizes (`Theme.swift`, "TEMPORARILY fixed size"): remove that.

- **Ceiling:** the app follows Dynamic Type up to **AX2** (body 17 → 33, about 200 percent, Android's ceiling): `.dynamicTypeSize(...DynamicTypeSize.accessibility2)` at the root. AX3 to AX5 show the AX2 layout.
- **Text styles:** map each Android sp size to the nearest text style (`.caption`, `.footnote`, `.subheadline`, `.body`, `.headline`, `.title3`, `.title2`) with the project fonts via `Font.custom(_:size:relativeTo:)`, so they scale with the style's curve.
- **Huge numbers (40 and up):** the speed, the pass price, the meetup time, the opening count, the shelf card number, the run card's three numbers: at most 130 percent: `min(UIFontMetrics(forTextStyle: .largeTitle).scaledValue(for: base), base * 1.3)`.
- **Mountain labels** (peaks, stations): up to 130 percent; a label that collides is not drawn.
- **Touch targets:** never under 44; they grow with the text (`@ScaledMetric`).
- **Layout at large sizes** (from `isAccessibilitySize`): the top pill takes two lines (three if needed); the bar keeps "תפריט" as its icon (60 round) and the runs button as its picture + count (the word goes to VoiceOver); the menu tiles go to one column; the pass day chips become two rows of three; two side-by-side buttons stack; a list row grows, its end value drops under the text; every sheet scrolls inside while the grabber and title stay.
- **Drawn at AX2** on IP5: the mountain, the run card, the menu (English), the ski pass. Not drawn: AX1, and the remaining screens (they follow the same table).
