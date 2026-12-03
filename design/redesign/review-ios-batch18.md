# Design review: iPhone batch 18 (feedback batch 1, `claude/ios-batch1` head `8c31665`)

Reviewer: design reviewer session. Shots: `ios.yml` run 47113573216 (about-trip, trip, group, shell, dayrec), 168 files. Ledger: `docs/handoff/2026-12-03-ios-feedback/LEDGER.md`.

## Verdict per item

| Item | Verdict | What I saw |
|---|---|---|
| I-13 season sheet | GO | `shell-season-he-day`, `-en-night`, `-trip-he-day`: ring with days, title and MTA line, two tiles (flight, pass) with big numbers; no empty area. The standalone `season-*` shots show ghost frames above the sheet: QA harness only. |
| I-12 weather (NowSheet) | GO on the sheet, entry not shot | `weather-he-day`, `weather-en-night`: lifts/weather tabs, three heights with wind and new snow, closure estimate chips, footnote. The icon specimen above it is the harness. No shot of the sheet opened from the top pill; code (`onWeather` sets `.weather`) is right. |
| I-9 about | GO | `about-*`: new sheet style, version, data sources, privacy. Licences fine. |
| I-9 settings pane | not shot | `SettingsPane.swift` is new but no shot shows it. Needed: `shell:settings` he day, en night, AX2. |
| I-15 ski pass over the mountain | NO-GO on S1 | Structure matches the Android reference (pass and lanyard over the live mountain, sheet with buyer chips, day chips, rows). **S1:** in `shell-skipass-he-day` the top pill stays on screen: the pass title "כרטיס סקי" and its back chevron are drawn on top of the pill's "ימים לפתיחה" text, and the lanyard crosses the pill. Android hides the pill while the pass is open; do the same. |
| I-28 trip form | cannot judge | The new `liveContent` (glass cards, pills) shows only when `embedded`; every form shot (`form-*`, `trip-form-empty-*`) uses the non-embedded old layout, and `trip-form-filled-he`, `-en-night`, `-ru` are blank screens. Needed: shots of the shell form (`shell:tripform` or similar) he day empty and filled, en night, AX2; and fix or drop the three blank shots. |
| I-20 new group | not shot | `LiveNewGroup.swift` added; `group-new-he` still shows the old form (harness route). Needed: the shell route to the new form, he day and en night. |
| I-32 record start | not shot | `SearchPulse.swift` and the start windows (L01, X02, X01, far) were added; `shell-rec-*` show only the recording pill. Needed: searching, found, far from mountain, L01, X02, X01, he day plus one en night. |
| I-24 one top bar | not shot | The `dayrec:*` shots host the pages without the navigation bar, so the bar is not visible. Needed: ridge, story and records opened through the shell (he day, en night, AX2). |
| I-23 location sheet | not shot | Needed: the where-am-I ask sheet in the shell, he day and en night. |
| I-27 picture fill with the shelf open | GO | `shell-shelf-he-day`: the mountain runs to the bottom under the cards; no flat band. |
| I-26 runs button at night | GO | `shell-dock-en-night`, `shell-rec-en-night`: dark plate, light text, matches the night bar. |
| I-8 shelf motion | code GO, motion not seen | Sort change wrapped in `withAnimation` (0.4 s ease in-out, off with reduced motion); strip ticks keyed by run key and animated on the key order, so pieces move to their new places instead of being replaced. To judge it I need two to three mid-motion frames (for example at 100 ms and 250 ms after the chip tap) or a short screen recording; Pini can see it in the simulator. |

## Other finding

- **A1 (old screen still reachable):** `account-he`, `account-en`, `account-guest-he` are the old account design (square logo, blue rule, square buttons). If "כניסה" in the new Me sheet opens this page, it is the same family as I-9 and I-20 and should go to the ledger.

## Summary

GO: I-13, I-12 (sheet), I-9 (about), I-27, I-26, I-8 (code). NO-GO: I-15 on S1. Not shot, cannot be judged: I-9 settings, I-28, I-20, I-32, I-24, I-23. No code changed.
