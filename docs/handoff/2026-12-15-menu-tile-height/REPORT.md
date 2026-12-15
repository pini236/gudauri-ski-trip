# Report: menu tile height (15.12.2026)

Branch `claude/menu-tile-height`. Not on a phone, not built locally (the Android SDK host is blocked in the cloud; CI is the compiler).

## Android
- Cause as in the brief: `MeetPill` had `heightIn(min = 44.dp)` inside a 36 dp icon row, so the group tile (and its grid row) grew 8 dp.
- Fix (`redesign/LiveMenu.kt`): the pill box is 36 dp high. Compose widens the hit area of a clickable to its minimum touch target by itself, so the touch area stays at least 44 dp without taking layout space. No other visual change.
- QA by numbers: each `Tile` logs `redesign menu tile h=<px> <title>` (QA builds only); `run.sh` function `menu_tiles_equal` asserts one height after the menu opens in the `redesign` part (`redesign-wn-menu` shot).
- Measured before (Pini's screenshot, 720 px wide): 206 px for the pass and group row against 193 px for the others. After: to be read from the `android-qa` log line `menu tile heights (px)`; expected one value.
- Not checked: big text, ru, ka, no-pill group, night theme (no emulator here). The fix removes a minimum, so none can grow; the check covers whatever the scene shows.

## iPhone
Already equal: `MenuSheet.swift` gives every tile `.frame(height: tileHeight)` and draws the pill as an overlay, so its 44 pt target cannot change the tile. Nothing changed there; no iPhone QA line added.
