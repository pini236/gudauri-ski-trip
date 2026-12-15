# Android: the "new this season" cover shows too much (context, not instructions)

**What.** Android app, the "new this season" tour. On the cover (stop 0, before the first stop) the app draws Tatra 3, the Tatra T-bar and the carpet,
and also Kobi 3's line and star from the front. The approved canvas (`design/handoff/2026-12-14-new-this-season-tour/README.md`, "Cover (stop 0)")
says the cover shows only those three. iPhone matches the canvas since 15.12.2026 (`docs/handoff/2026-12-15-ios-tour-parity-2/REPORT.md`, item 4).
**For whom.** Pini, who tests on his phone and compares the two apps. He saw four stars by Bidara on the Android cover.

**Facts found (read the code, do not trust this blindly).** `LiveShelf.kt`, the cover `LaunchedEffect`, resets only `COVER_LINES` to draw in;
every other item's draw and star default to 1 (`WnTour.drawOf`). So Kobi 3 shows fully on the cover.
Other open differences from the iPhone report: the `Baby` pill in the "new" lens (iPhone removed it, check Android), the star position of Kobi 3.

**Hard limits.** Branch `claude/android-cover-parity` only, the manager merges after a green branch run (`android`, `android-qa` redesign part).
Strings, data files and iPhone files are not touched. Nothing implies a new lift or run is open. Not on a phone: say so.
Show the cover shot (qa) before and after. At most 10 lines of report to `@parent`; stop near 200K tokens.
