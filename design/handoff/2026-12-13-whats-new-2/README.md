# Handoff: "New this season", round 3 (D1b, 13.12.2026)

Design only, nothing built. Canvas https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2, page `new`, boards `WN00` to `WN19` (round 2 replaced in place; `WN18`, `WN19` are new). Generator: `design/redesign/tools/wn3_boards.py` (it reuses the geometry helpers of `wn2_boards.py`; `wn_boards.py` and the round 2 screens are superseded). Brief: `docs/handoff/2026-12-13-whats-new-design-2/BRIEF.md`. Waits for Pini on the canvas (rule 7).

## What round 3 did

1. **Approximate routes placed (decision 110)** from `research/new-runs/approx/approx-routes.json`: Tatra 3, Kobi 3, Kobi 2, New Goodaura 3 as beads on a soft band (never a solid line); the Tatra T-bar and the covered carpet as a dotted cable with two open station rings (a new, honest variant of the lift look). The Snow Park T-bar uses the old chair's line, so **no second line** is drawn: only a tag on the existing line (`WN4`). Our `Kobi` stays MTA's `Kobi`; Kobi 2 is its own approximate line (`WN11`).
2. **Run cards show only MTA's published length** (Tatra 3 and Kobi 3 3.0 km, Kobi 2 2.3 km; New Goodaura 3 has none, so "בפתיחה"). Descent and steepest say "בפתיחה"; the profile area says "הפרופיל יהיה זמין בפתיחת העונה" with one quiet line "תוואי משוער · לפי המפה של MTA". The fly-over button is the real button, dimmed, "· בפתיחת העונה". No number is computed from an approximate line anywhere (the round 2 drop and slope numbers are gone).
3. **New lifts get a card** (`WN18`): the station-sheet look, the lift's approximate shape in the 52 pt panel at the start (as a shelf card), 600 m per MTA, "זמן עלייה ותחנות · יהיו זמינים בפתיחת העונה", the approximate-route row with the MTA link. In the tour (`WN4`) the two T-bars are one card with both shapes, the carpet its own card.
4. **Gaps closed**: the Kobi picture layer is drawn and checked locally (`WN11`, the packaged Kobi picture); the menu tile's count numeral (`WN13`, a wide tile of the real tile kind with "6" at the end); the pre-season sheet tile (`WN19`); WN00 and this file no longer say the lines wait for Pini; ru and ka proposals below.
5. **No snow anywhere**: the flag lost the snow it stood in.

## Fidelity: what was compared, what was corrected

Sources of truth: the shipped code (iOS `Shell/TopPillView.swift`, `MeButton.swift`, `Dock.swift`, `StageControls.swift`, `MenuSheet.swift`, `Runs/RunsButton.swift`, `RunShelfView.swift`, `RunCardView.swift`, `GudiDomain/RedesignTokens.swift`; Android `redesign/TopPill.kt`, `GudiFont.kt`) and the CI screenshots of `ios.yml` run 49150724715 on `main` (`shell-he-day`, `shell-he-night`, `shell-shelf-he-day`, `shell-run-he-day`, `shell-menu-he-day`, `shell-menu-en-night`, `shell-season-he-day`, `shell-station-he-day`, `live-noon-kobi`) and the Android store scenes of `android-qa` (run 48185259981 artifact `android-qa-store`). Every board was rendered locally and put side by side with the real screenshot of the same screen.

| Element | Round 2 board (old kit) | Real app | Now |
|---|---|---|---|
| Top pill | one-line "פתיחה מתוכננת · לפי MTA" text, a purple letter avatar | me button (person icon, 52 glass circle) + pill: ring with days, "ימים לפתיחה" 15/700, "הרכבלים עולים ב-20 בדצמ׳" 12, divider, wind icon and temperature 17/700 | redrawn to the code |
| Runs button | word, count and a tick strip, grey chevron disc | the mountain thumb at the end edge fading toward the word, "מסלולים" 17/700, count 13.5 ink2, a bare chevron | redrawn, the real packaged thumbs (`tools/assets/runs-thumbs/`) uploaded to the canvas |
| Record and menu | record with a dark ring | record: red dot in a white disc with a hairline; menu: ink capsule 48, grid icon, "תפריט" 16/700 | redrawn |
| Picture/live switch, locate | missing | at the left, a glass capsule with the picture (on, ink) and cube, locate below | added on the rest boards |
| Peak names, Kobi side pill, New Gudauri | missing | on the picture stage at rest | added at the real positions; the Kobi pill carries a small flag |
| Glass and tokens | `rgba(255,255,255,.86)` + blur | `surf` `rgba(247,250,253,.92)`, cards on `paper` `#FFFDF7`, `line` 14 %, no blur | real tokens, day and night |
| Shelf head | glass, text tick strip | paper panel radius 22, head 15.5/700, "1 מתוך N" 13, capsule ticks (unselected 60 %, selected 4 taller) | redrawn |
| Chips | icons, the selected one purple | text chips 36 high, radius 18, paper; selected ink with background-colour text; "פתוחים" dimmed before the season | redrawn; the three new chips follow the real ones, "חדש העונה" first during the season start, night and snowmaking after "בשמש עכשיו" |
| Shelf card | glass card, flag plate | paper 232 x 172, shape panel 52 at the start (12 % tint), colour bar 6 x 20 + name 17/700, number 42/300 + unit, caption acc 12.5/700, foot 12 | redrawn |
| Run card | invented "התנאים במסלול" box, flag plate, numbers from the ends | paper radius 28, a plate (or a 14 pt colour square when the run has no number), name 23/700, colour chip, "from ↓ to", share circle 44, profile 104, three stats 26/300, ride button 50, videos and conditions row | redrawn; a new run uses the real no-number square plus the "חדש" chip |
| Menu | "no trip" state, tiles in another order, footer row | trip tile (boarding pass), tiles 128 high in the code order ski pass, group, games, my days, lifts, food | redrawn; "חדש העונה" is a wide tile of the same kind above the grid |
| Pre-season sheet | not drawn | ring 84 with days, title and source line, two tiles (ski pass, flight) | drawn, the new tile as a third row (`WN19`) |
| Map tags | glass tags | the selected run's tag is a run-colour plate with a white edge | run-colour plate; lifts an ink plate (the lift-flag family) |
| Veil under shelf and card | `rgba(40,62,110,.24)` | `veil` `rgba(92,114,148,.44)`, night `rgba(6,11,22,.58)` | real veil; the picture moves to frame the chosen run (showRun) and never shows an empty band |

**Found in the real app (not a design question, for the manager):** on iPhone the Hebrew menu sheet is laid out left to right (ski pass tile on the left, the trip text on the left and the plane on the right, tile text left aligned), the same as the English one (`shell-menu-he-day` vs `shell-menu-en-night`). The boards follow the code order in RTL.

## Strings (new keys; he and en from the boards; ru and ka are proposals for the content check)

| he | en | ru (proposal) | ka (proposal) |
|---|---|---|---|
| חדש העונה | New this season | Новое в сезоне | ახალი ამ სეზონში |
| 6 חידושים | 6 new | 6 новинок | 6 სიახლე |
| סיור על ההר | Tour the mountain | Обзор горы | მთის დათვალიერება |
| אחר כך | Later | Позже | მოგვიანებით |
| תוואי משוער | approximate route | примерный маршрут | სავარაუდო მარშრუტი |
| מסלול כחול חדש | New blue run | Новая синяя трасса | ახალი ლურჯი ტრასა |
| הפרופיל יהיה זמין בפתיחת העונה | The profile comes with the opening | Профиль появится к открытию | პროფილი გახსნისას გამოჩნდება |
| בפתיחה | at opening | к открытию | გახსნისას |
| בפתיחת העונה | at the opening | к открытию сезона | სეზონის გახსნისას |
| ק״מ, לפי MTA | km, per MTA | км, по данным MTA | კმ, MTA-ს მიხედვით |
| לפי המפה של MTA | Based on the map of MTA | По карте MTA | MTA-ს რუკის მიხედვით |
| גלישת לילה | Night skiing | Ночное катание | ღამის სრიალი |
| מואר בלילה | lit at night | освещена ночью | ღამით განათებულია |
| השעות יפורסמו | Hours to be published | Часы объявят позже | საათები გამოქვეყნდება |
| שלג מלאכותי | Snowmaking | Искусственный снег | ხელოვნური თოვლი |
| תותחי שלג חדשים העונה | New snow guns this season | Новые снежные пушки | ახალი თოვლის ქვემეხები |
| גם במפה עכשיו | Now on the map | Теперь на карте | ახლა რუკაზეა |
| לפני שנוסעים | Before you travel | Перед поездкой | მგზავრობამდე |
| ביטוח בכניסה לגאורגיה | Entry insurance for Georgia | Страховка для въезда в Грузию | დაზღვევა საქართველოში შესასვლელად |
| מצלמות חיות | Live cameras | Веб-камеры | ვებკამერები |
| המסלול חדש, עוד אין ממנו סרטונים | The run is new, no videos from it yet | Трасса новая, видео пока нет | ტრასა ახალია, ვიდეო ჯერ არ არის |
| מעלית גרירה | T-bar | Бугельный подъёмник | ბუგელი |
| מסוע מקורה | Covered carpet | Крытый траволатор | დახურული ტრავოლატორი |
| זמן עלייה ותחנות · יהיו זמינים בפתיחת העונה | Ride time and stations · come with the opening | Время подъёма и станции · к открытию | აწევის დრო და სადგურები · გახსნისას |

## For the architect and the builders

- Data: the routes need the approximate flag the approved shape does not have (proposal from round 2 stands: `route: "approx"` on the run or lift, `research.conf` low or medium, the source, `uncertaintyM`). The builders must not show any length, drop, slope or profile derived from such a line; only `mtaLenM`.
- Cost on the live model: beads are one dashed stroke per run (two passes), the band one wide stroke; the approximate lift a dotted stroke and two rings; flags are shell-layer views like the lift name flag. No per-frame work beyond the existing marks.
- Accessibility: every flag has the word next to it or in its label; approximate routes are announced as such; touch targets 44; reduced motion honoured (the flags simply are there).
- Risks: Kobi 3 is 22 % shorter than MTA's 3.0 km and both Kobi lines are low confidence (+-150 m); the insurance text needs Pini; night hours unknown; the Snow Park T-bar shares the old chair line until Pini removes the chair.

## Not done, honestly

Checked by local render of every board body against the real screenshots (not inside the canvas viewer, not on a phone). Android screenshots of the menu and the shelf were not available in a recent artifact, so those were matched to the iPhone screens and the shared code tokens. The tick strip of the new lens has 9 wide capsules (that is what the real strip does with 9 items).

## Round 4 (D3, 13.12.2026): the approximate line, the approximate lift, the "new" mark

Pini approved the page except three things: beads for an approximate run, dotted cable for a new lift, the flag. This round replaces all three. Evidence crops: `r4/line-candidates.png` (Tatra 3 and the Tatra T-bar on the shipped hero picture, day and night, whole run at 1x and a part at 3x, beside the real Tatra 1 and 2 drawn with the app's widths).

**Runs: a hollow line.** The run is drawn three times on the same path: casing, the difficulty colour, then a thin core in the casing colour, so it reads as a blue line with a light (day) or dark (night) core.
- Picture stage (picture points times `zfRuns`, as `PeakScreen.layer`): casing 6.2, blue 4.8, core 2.0. Measured runs stay casing 4.6, colour 2.7.
- Live model (dp times `zw`, as `LiveRenderer`): casing 5.2, blue 4.0, core 1.6. Measured stay casing 3.6, colour 2.2.
- Colours: the palette's own: day blue `#1B6FDB`, casing and core `#FFFFFF`; night blue `#6CB4FF`, casing and core `#081020`. Casing alpha as the measured run (picture .92; live .95 day, .70 night); colour and core 1.0. Round caps and joins, no fade, no dash, no glow.
- Chosen (shelf or card): casing 8.0, blue 6.4, core 2.6 (close up times 1.35); never the slope colours, never the 500 m beads or arrows (both imply measurement).
- Why: the dash is the app's closed-run look (live lens K08, 6/5) and the 1-on-5 dot is the app's unnamed run and ski-way look (`PeakScreen.dots`), so beads said "ski way"; a faint body with a thin core reads as the app's quiet ghost runs (alpha .35 to .55) and at 1x looked measured. Hollow is unused in the map family, stays blue, and is clearly different at both zooms, day and night.

**Lifts: a hollow cable.** Cable in the wire colour with a core in the casing colour; stations exactly as real lifts.
- Picture: wire 2.8, core 1.1 (times `zfLifts`); the tower ticks of the family (1.15 wide, 5 tall, crossbar 3.2) evenly every sixth of the length (5 on the 600 m T-bar), none on the carpet (a carpet has no towers); stations the real rounded rect 6.8 x 5, radius 1.4, `st` fill, wire 1.2.
- Live: wire 3.0 dp, core 1.2 dp (times `zw`), alpha .85 like the real wire; no ticks (the live model draws none).
- Colours: day wire `#22303F`, core `#FFFFFF`; night wire `#C9D5E2`, core `#081020`. The Snow Park T-bar is not drawn: it is the old chair's line plus the mark.
- Why: the same rule as runs ("approximate = hollow") so one look means one thing; ticks and stations keep it a lift.

**The "new" mark: a four-point star on the line, no stem.**
- Far view (picture at rest and pinch below 1.6, live camera farther than the hero framing): a 16 dp disc in the casing colour holding a 10 dp four-point star in the accent (`acc` day `#6B3FD4`, night `#B79CFF`), with a 1 dp `line` hairline. Near view and the selected item: a capsule 22 dp high, radius 11, accent fill, the star 10 dp and "חדש" 11.5/700 in `onacc` (`#FFFFFF` / `#0F1828`), a 2 dp casing ring.
- Anchor: centred exactly on the line. A run: the point at half its length. A lift: the middle of its cable (the Snow Park T-bar: the middle of the old chair line). Blocked when hidden by the terrain, off the free screen (under the top pill, the dock, a sheet or the shelf), within 14 dp of a lift station's centre, or touching (6 dp margin) the box of a peak name, the Kobi side pill, a lift name flag, a pin or a name tag. Then it slides along the same line in steps of 5 percent of the length, alternating down and up, up to 25 percent; if no free visible point, the mark is not drawn. (Corrected after the first spec message, which said 36 dp from stations: the old Snow Park chair line runs within 15 to 23 dp of other lifts' stations over its whole length, so 36 dp hid its mark everywhere; a station is only 7 dp wide.)
- Selected: the selected item's mark becomes the capsule on its line and slides out of its name tag's box by the same rule; every other mark hides. At rest marks are quiet only by size.
- Merge: in the far view a mark closer than 44 dp (about a capsule's width) to one already placed merges into it (the first in shelf order keeps its place); the shelf and the list carry the rest. At rest on the front picture that gives four marks: Tatra 3, the Tatra T-bar, the carpet (the Snow Park T-bar merges into it, 40 dp apart), New Goodaura 3. (Corrected from 28 dp, which left three marks crowding the hub.)
- Why: a flag needs a stem and a foot, so its pennant always sits beside the thing; a mark centred on the line cannot drift, and the star shape is unused on the map (stations, beads and food dots are circles).

**Cost:** the hollow line and cable reuse the same path or ribbon buffer three times (no new geometry, no blur, no per-frame work); the mark is one disc and one path, a shell-layer view like the lift name flag.

**Boards (canvas version 17):** every board of page `new` regenerated by `design/redesign/tools/wn3_boards.py` (helpers `hollow()`, `alift()`, `flag()` now the star, `mflag()` the on-line mark, `anchor()`, `place_marks()`); `WN1` rewritten (the mark, two levels of line); `WN20` new: real against new. The star replaces the flag glyph everywhere it appeared (shelf chip, card chip, menu tile, tags no longer carry it: in the selected state the capsule on the line says "new"). The shelf cards' mini shapes follow (hollow run, hollow cable with station rects).

**What was checked, against what:**
- Picture stage: the iPhone store screenshots in `design/round41/src/p-shell-he-day.jpg` and `p-shell-he-night.jpg` (real picture stage, Hebrew, day and night) beside the board render of the same crop (`WN20`, row 1). Measured runs, casings, lift wires with cabins and stations match; the new elements sit in the same family. The real shots also show the app drawing cabins as dots along a cable, a second reason the dotted cable read wrong.
- Live model: the Android QA live shots `design/redesign/assets/sc3/mtn-day.jpg`, `mtn-night.jpg` (same scene as `android-qa` run 49150702303 `core-01`) with the live widths drawn at the screenshot's own scale (`WN20`, row 2).
- Widths and colours read from the code: `PeakScreen.layer` (picture: casing 4.6, run 2.7, `dots` 1 on 5 for unnamed runs and ski ways, wire 1.0, towers 1.15), `LiveRenderer` (live: casing 3.6, run 2.2, wire 1.3 at .85, closed runs dashed 6/5 in the lens), `StageLift` (chosen lift), `peak-poc.json` palette.
- Every mark on its line: computed from `approx-routes.json` and checked (`WN20`, row 3): distance from the mark's centre to its line 0.0 for Tatra 3 (50 %), Tatra T-bar (50 %), carpet (60 %), New Goodaura 3 (50 %); Snow Park T-bar merged into the carpet.

**Not verified:** nothing ran in the app or on a phone; the live-model treatment was drawn flat on a live screenshot, not rendered through the ribbon shader (so `zw` and depth are assumed 1 and on top); the iPhone shot and the board picture are aligned by eye (393 against 390 pt); the Kobi side picture is not in the local preview, so `WN11` was checked only for geometry; the night lamp dots on lit runs (`WN5`, approved in round 3) were left as they were.
