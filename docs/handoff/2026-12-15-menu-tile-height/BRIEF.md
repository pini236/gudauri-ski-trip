# Brief: menu tiles of unequal height (15.12.2026)

Owner: the manager. Builder: one Sonnet session (effort medium). Branch `claude/menu-tile-height` (both apps, branch only; the manager merges). Do not push to `main`.

## The report

Pini (15.12.2026, screenshot of the Android preview `0.1.1425`, menu sheet): "in the menu, the ski pass and my group are not the same size". Measured from his screenshot (720 x 1544): the row with the ski pass tile and the my-group tile is **206 px** tall, every other row **193 px**. The two tiles of that row are equal to each other, but taller than all the others. The difference, 13 px, is about 8 dp.

## Cause (Android, read from code)

`app/android/app/src/main/java/io/github/pini236/skiapp/redesign/LiveMenu.kt`: the my-group tile puts the `MeetPill` ("+ מפגש") in its end slot. `MeetPill` has `heightIn(min = 44.dp)` (the touch area), the icon circle of every tile is 36 dp, so the top row of that tile becomes 44 dp, the tile grows by 8 dp and the row stretches the ski pass tile with it.

## Task

1. Make every tile in the menu grid the same height, with no visual change otherwise (same pill, same icon, same text, same padding). Keep the 44 dp touch area of the pill without it taking layout space (for example let the touch area overflow its 36 dp row, or enlarge the hit area only).
2. Check the one-column big text mode (font scale 1.3 and up), Russian and Georgian (longer lines), a group with no meetup pill, and the night theme.
3. iPhone: read `app/ios/Gudi/Shell/MenuSheet.swift` and the group tile for the same cause (a 44 pt hit area inside a 36 pt row) and fix it the same way if present; if the iPhone tiles are already equal, say so and change nothing there.
4. A QA check by numbers: in the menu QA scene print the height of every tile to the QA log and assert they are equal (Android `qa/run.sh`; iPhone the existing menu shot scene), so it cannot come back.
5. Checks: Android unit tests and `assemblePreviewRelease`, push the branch, `android` green, the menu scene of `android-qa` (`auto` on the branch) and look at the shot; iPhone Linux tests and the `iOS` push run green. No `shots=all`.

## Report

`docs/handoff/2026-12-15-menu-tile-height/REPORT.md` on the branch with the measured heights before and after, then a message to the manager session (`session_01SJ69hvPgsv988fpVSzFq8z`), ten lines at most.
