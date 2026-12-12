# iPhone I1b (foundations): design review

Design reviewer, 30.11.2026. Branch `claude/ios-i1b` @ `87f1b60f`, run 46448859733 (green), artifact `ios-screenshots`, the six kit sheets (he day, en night, ru day, ka night, he day AX2, en night AX2). Read only.

**GO.**

- **Fonts per script:** Hebrew in Heebo, Latin and Cyrillic in the same family, Georgian in its own face; all four render, no tofu, mixed lines ("Tatra 2 · מסלול") keep their order in RTL and LTR.
- **Tokens:** `RedesignTokens` day and night are the Android `SheetInk` values, and `RedesignTokensTests` reads the Kotlin file, so a drift fails CI. Night accent and "on accent" read as on Android.
- **Kit:** primary, secondary, pill, glass surface and skeleton match the Android look in day and night; buttons are at least 44 pt high.
- **Dynamic Type to AX2:** titles, subtitles and the speed line grow and stay on their lines.
- **Known, not a design change:** the 120 pt number wraps at AX2 ("11,0" / "90"); the builder's `lineLimit(1)` with `minimumScaleFactor` is the right fix (as Android X3). A re-shot of that sheet is enough, not a hold.
- **Not checked:** real screens (none use the kit yet), a device.
