# Handoff: useful places and live cameras, round 2 (signs on the mountain, cameras as a mode)

Canvas https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2 (version 14), page `svc`, boards `SC00` (summary, three questions), `SC7` (the language: signs and lenses, day and night), `SC1` to `SC6` (useful places), `SC10` to `SC13` (live cameras). The round 1 boards were replaced in place (`SC8`, `SC9` removed). Source: `design/redesign/tools/sc2_boards.py` (built on `ux_boards.py` and `peak.py`, the approved boards and the painted mountain; `sc_boards.py` of round 1 is deleted). Map pictures: `design/redesign/assets/sc2/` (three new painted views, day and night, uploaded to the canvas). Brief: `docs/handoff/2026-12-13-whats-new-design-2/BRIEF.md`, D2.

**Waiting for Pini (rule 7). Nothing is built.** Every place and position is from OpenStreetMap (`design/redesign/assets/sc/osm-services.json`, 73 places, 13.12.2026, ODbL). MTA's map gave no position (rule 2). The sample "me" point, the distances and the "live" states are examples. Judged by local renders of the board bodies next to the approved boards (`MN2`, `FD1`, `RK1`, `SP1`); not on a phone. Every phone board has a day and night switch; `SC4`, `SC6`, `SC13` open at night; `SC6` and `SC13` are English.

## Round 3 (13.12.2026, correction round D2b): the real app's parts, no snow — this section wins over sections 1 to 3 below

Pini on round 2: "where did they get the snow above the signs from? It looks bad and has nothing to do with the app's design." The sign plates on posts, the snow lips and the frosted lenses came from the OLD site language. Round 3 redraws every board from the shipped app only. Canvas version 15, page `svc`, boards `SC00`, `SC1` to `SC7`, `SC10` to `SC13`, replaced in place. Source `design/redesign/tools/sc3_boards.py` (`sc2_boards.py` renamed and rewritten); real screenshots in `design/redesign/assets/sc3/` (uploaded to the canvas).

**Where the look comes from (found, not taken from any README or older board):** the Android QA screenshots of 13.12.2026 (`android-qa` runs on `main` and `claude/launch-fix2-drag`: mountain, food map, lift panel, lifts list, station places list, menu at night, night mountain) and the code that draws each part (`redesign/LiveFood.kt` PinDot, NameTag, ClusterDot, QuietDot, FoodChipPill, FoodRow, PlaceHead; `LiveSheets.kt` SheetInk and LiveSheet; `LiveShelf.kt` Chip; `LiveMenu.kt` Tile; `LiveLifts.kt` state dots). The QA tester line (`KobiDiag`, test builds only) was painted out of the screenshots.

- **`SC10` and `SC1` are real screenshots.** `SC10`: the real mountain screen (day: pre-season pill, picture and 3D switch, where-am-I, the real dock with the record button, `מסלולים 28` and `תפריט`; night: the night mountain), plus one new thing: the cameras chip. `SC1`: the real night menu, opened by one tile row, with the two new tiles `מקומות שימושיים` and `מצלמות חיות` drawn as `LiveMenu.Tile` (radius 22, 1 dp line, 36 tint circle with the accent icon, the menu's sampled colours).
- **A place is the food map's pin:** a 26 circle, 2 dp white border, 14 glyph. Ordinary services in the ink colour (as the real ticket office pin), help kinds (rescue, pharmacy, police) in the record red `#E5352B`. Chosen: 40 with the 3 dp accent ring and the ink name tag 38 above. Three or more within 30 px: the real counted cluster (accent 40, surface ring, halo). Outside the chosen kind: the real quiet dot. Names under single pins by the food map's collision rule.
- **The places screen is the food screen** (`SC2` to `SC6`): back at the start corner, compass at the end, where-am-I riding the sheet, the opaque sheet (28 corners, grabber), title 21, a scrolling row of `FoodChipPill` chips (`הכל · 73` first, then `עזרה` in red, then the kinds with counts), rows as `FoodRow` with the distance at the end as in the station's places list. Help (`SC4`): a `112` row with a red 36 circle and a red 46 `חיוג` pill (opens the dialler, never calls), then the help places. The place card (`SC5`, `SC6`): `PlaceHead` (44 circle, 21 bold, X), `ניווט` (accent 46) and `שיתוף` (outlined 46), the lift panel's number row (distance, `24/7`, fee, only what OSM tags), one more of the kind, `© OpenStreetMap · עודכן {date}`. "All" (`SC2`) opens framed on the village and me, as the food map does.
- **Cameras** (`SC10` to `SC13`): the chip is the shelf's `Chip` (36, surface and 1 dp line; ink when on), under the top pill on the start side, with a red dot when one is live. The mode is the food screen pattern on the app's own picture (hero-morning/night): the chip turned ink at the top, four camera pins (the same pin family, camera glyph) each inside a dashed accent ring "about here", the chosen one 40 with its name tag. The sheet: title and count line, four thumbnails like the run card's videos (80 x 60, radius 12) showing our own mountain picture near each camera, chosen with the 3 dp accent ring; the state as in the lifts list: **live** = the record red dot and `משדרת עכשיו`, **not live** = an empty ring, grey `לא משדרת כרגע`, the thumbnail grey at 38 percent in a dashed frame (no snow, no frost), **no reading** = no state shown. One button: `צפייה באתר MTA` (accent 52), or the outlined `לעמוד המצלמות של MTA` when none is live.
- **`SC7` is the check:** six pairs, a real screenshot next to the new board (food map vs `SC3` and `SC2`, lift panel vs `SC5`, real menu vs `SC1`, real mountain vs `SC10`, food map vs `SC11`).

Strings: unchanged from round 2 except `app.useful_kind_a11y` is no longer needed for cards (chips carry `{kind} · {n}`) and the help chip has no count. Data proposal, grouping fixture (now the food map's 30 px rule, `tools/fixtures/food-clusters.json` can be reused with a services fixture), cost and accessibility notes from rounds 1 and 2 still hold; the snow-lip and lens-crop notes are void.

Questions for Pini (on `SC00`): 1. cameras on the mountain as the chip that opens a mode, not four pins at rest (recommended); 2. our mountain picture in each camera thumbnail, not only a glyph (recommended); 3. every ordinary service in the ink colour and help in red, not a colour per kind (recommended).

Not done, honestly: no iPhone screenshot was compared (the iOS shot artifact of 13.12 is 676 MB; the Android shots were used, the iPhone app follows the same design); the places and cameras maps are the app's painted picture, not the live model; not held on a phone.

What is kept from round 1 (its handoff `design/handoff/2026-12-13-services-layer/README.md` stays valid for these): the food map pattern (decision 109), a menu entry, filtering by kind, the help kind in red with a 112 row that only opens the dialler, quiet dots outside the choice, the data proposal (`services.json`), the kind mapping from OSM tags, the cost notes, the accessibility notes. What is new is below; where the two differ, this file wins.

## 1. The language (`SC7`)

- **A place is a sign plate, not a dot:** the piste sign family (`.sgn`: a colour plate with a casing border), ink fill (day `#0E2233`, night `#EAF1F8`), 28 x 26 on the map with a 7 radius, a 2.5 x 9 post, a soft ground shadow, and a lip of snow on its top edge (white, 5 px tall, drawn once per size as a vector). Help kinds (rescue, pharmacy, police): red plate (day `#C4261D`, night `#FF6B61` with a dark glyph). One glyph per kind everywhere.
- **Chosen:** the plate grows to 46 x 40, a 3 px accent ring and a soft halo; the others of its kind dim to 38 percent.
- **Several in one spot:** one post that carries two plates (help first, then the most common kind) and a count badge. Rule: fixed footprint 38 x 50, merge the two closest posts while any two touch; recomputed when the camera rests. A tap fits the camera to its places. This replaces round 1's glass "spot pill".
- **Outside the choice:** the quiet dot of the food map (8 px, ink at 50 percent, casing ring), tappable (44 hit area).
- **A camera is a lens:** in the sheet, a 64 px lens that shows the piece of our own painted mountain near the camera (the app's picture and run lines, never MTA's image) under glass. Not live: frosted glass and snow on the rim. Live: a red tally dot. No reading from MTA: plain glass, no dot. On the mountain: a 30 px dark lens with the camera glyph, placed beside a dashed "about here" disc (30 px) on the real place it is near; never a pin with a point.

## 2. Useful places (`SC1` to `SC6`)

- **Entry (`SC1`):** a fourth row in the menu: `מקומות שימושיים` (its icon is a snow-capped WC plate, a small rack of three plates in the end slot, live line `שירותים · {dist} ממך`, without a location `שירותים, כספומט, חניה ועזרה`) and `מצלמות חיות` (a lens, three small lenses in the end slot, line `4 מצלמות על ההר`, or the live state when known). The main mountain gets nothing new at rest.
- **The rail of kinds (`SC2`, replaces the text chips):** one row of cards 68 x 86 (plate, name, count), scrolling sideways inside the sheet: All, Help, Toilets, ATM, Parking, Rental, Tickets, Kids, Views. It is the legend of the map and the filter at once. Chosen card: ink fill. Help: red name, red fill when chosen, no count.
- **"All" (`SC2`):** the map shows grouped posts only; the list answers "the nearest of each kind": the nearest toilets as the hero row (tinted, plate 46, distance in the large light numerals of the run card), then one row per kind, nearest first.
- **A kind (`SC3`):** its plates on the map, the rest quiet dots; the hero row is the nearest, then rows by distance. A place with no name is titled by where it is (`ליד {lift}`), the line gives the station end and, from 100 m, the distance from it.
- **Help (`SC4`):** the 112 panel first (red outline, red phone disc, `חירום, בכל גאורגיה`, `112` in light numerals, a red `חיוג` button that opens the dialler and never calls), then the help places by distance.
- **The place card (`SC5`, `SC6`):** the chosen plate, large (68 x 60), planted on a post at the head of the sheet, half above its edge; kind, title, where, the operator if OSM has one; a facts strip in light numerals with the distance and only what OSM really tags (`opening_hours` 24/7 or the hours, `fee`); `ניווט` (primary) and `שיתוף`; one more of the same kind nearby; one quiet line `© OpenStreetMap · עודכן {date}` (the object's own edit date).
- Attribution on the map: the small glass chip `© OpenStreetMap` above the sheet, this screen only.

## 3. Live cameras (`SC10` to `SC13`)

- **Seen without searching (`SC10`):** a glass chip `מצלמות חיות` with the camera glyph, fixed under the status pill on the start side (36 high, 44 hit area); a red dot on it when at least one camera is live. D1's layer chips (night, snowmaking) can sit in the same row; the "new this season" list has a slot for the cameras (`WN7`).
- **Cameras mode (`SC11`):** the chip turns ink; the view rises so the four cameras sit above the sheet; four lens marks, each beside its dashed "about here" disc; the chosen one grows and gets its name tag. The sheet shows all four lenses in one row (name under each), the chosen camera's name, its "near" line, its state, and one button: `צפייה באתר MTA` (opens MTA's page in the in-app browser; no stream in the app). The X or the chip leaves the mode.
- **States:** no reading from MTA (`SC11`): `4 מצלמות של MTA`, plain lenses, primary button. None live (`SC12`): `כרגע לא משדרות`, frosted lenses with snow, pill `לא משדרת כרגע`, the button becomes the quiet `לעמוד המצלמות של MTA`. Some live (`SC13`): `{n} משדרות עכשיו`, red tally on the live lenses and marks, pill `משדרת עכשיו`. "Live" is shown only from a server reading of MTA's page (round 1 data proposal, optional `/api/status` field `cams`; architect first).
- **Positions:** unknown. Each camera is tied to a real place of ours (Soliko: the Soliko bottom station; Vitamin Gudauri: Vitamin Cafe, OSM `n4685037390`; Goodaura and MTA Kudebi: their top stations), a placement choice to check against the first live picture. Words only ever say "near".
- Also: the row in the weather tab stays as in round 1 (same lens, same states).

## Motion, cost, accessibility (changes from round 1 only)

- Rail choice: plates of the kind rise 6 px and fade in over 160 ms, staggered 20 ms by distance from the camera centre (at most 12); quiet dots crossfade. Chosen plate: grows 120 ms. Card: the planted plate rises with the sheet. Cameras mode: view move 450 ms, marks fade in 160 ms, chosen lens grows 120 ms; the live tally does not pulse. Reduced motion: cuts with a 150 ms fade, no stagger, no grow.
- Cost: plates are vector overlays like the food pins (at most about 15 on screen after grouping); the snow lip is one path per size; quiet dots in one pass. A lens is one clipped crop of the picture already in memory plus the nearby run paths: four in the sheet, built once when the mode opens, no per-frame work, no blur at runtime if the frosted state is pre-rendered (Android below 12: a flat veil instead of blur). No new textures.
- Accessibility: rail cards are toggle buttons with `{kind}, {n} מקומות`; a post with several plates reads `app.useful_spot_a11y`; lenses are buttons `מצלמה {name}, {near}, {state}`; the cameras chip is a toggle. Red is never the only signal: help has its own glyphs and its own place in the rail; live has the word next to the dot.

## Strings (new or changed against round 1; ru and ka for the content check)

| Key | he | en | ru | ka |
|---|---|---|---|---|
| `app.useful_near_lift` | ליד {lift} | By {lift} | У {lift} | {lift}-თან |
| `app.useful_station_top` / `_bottom` | התחנה העליונה / התחנה התחתונה | The top station / The bottom station | Верхняя станция / Нижняя станция | ზედა სადგური / ქვედა სადგური |
| `app.useful_from_station` | {dist} ממנה | {dist} away | {dist} от неё | {dist} მისგან |
| `app.useful_from_you` | ממך | from you | от вас | თქვენგან |
| `app.useful_always_open` | פתוח תמיד | Always open | Открыто всегда | ყოველთვის ღიაა |
| `app.useful_hours` | שעות | Hours | Часы работы | საათები |
| `app.useful_entry` / `_paid` / `_free` | כניסה / בתשלום / חינם | Entry / Paid / Free | Вход / Платно / Бесплатно | შესვლა / ფასიანი / უფასო |
| `app.useful_more_kind` | עוד {kind} קרוב | Another {kind} nearby | Ещё рядом: {kind} | კიდევ ახლოს: {kind} |
| `app.useful_updated` | עודכן {date} | updated {date} | обновлено {date} | განახლდა {date} |
| `app.useful_112_sub` | חירום, בכל גאורגיה | Emergency, all of Georgia | Экстренная помощь, вся Грузия | გადაუდებელი დახმარება, მთელ საქართველოში |
| `app.useful_kind_a11y` | {kind}, {n} מקומות | {kind}, {n} places | {kind}, мест: {n} | {kind}, {n} ადგილი |
| `app.menu_useful_near` (changed) | {kind} · {dist} ממך | {kind} · {dist} from you | {kind} · {dist} от вас | {kind} · {dist} თქვენგან |
| `app.menu_cams_sub` | {n} מצלמות על ההר | {n} cameras on the mountain | Камер на горе: {n} | {n} კამერა მთაზე |
| `app.cams_live_n` | {n} משדרות עכשיו | {n} live now | В эфире: {n} | ეთერშია: {n} |
| `app.cams_page` | לעמוד המצלמות של MTA | MTA's cameras page | Страница камер MTA | MTA-ს კამერების გვერდი |

Unchanged from round 1 and still used: `app.menu_useful`, `app.menu_useful_none`, the kind names (`places.kind_*`), `app.useful_nearest`, `app.useful_in_village`, `app.useful_on_mountain`, `app.useful_call`, `app.useful_112_a11y`, `app.useful_spot_a11y`, `app.cams_title`, `app.cams_sheet_sub`, `app.cams_off`, `app.cam_live`, `app.cam_off`, `app.cam_watch`, `app.cam_near_lift`, `app.cam_near_place`, `app.cam_mark_a11y`. Dropped: the `app.useful_chip_*` keys with counts (the rail shows the kind name and the count as two texts), `app.useful_112` (the number stands alone).

## Questions for Pini (also on `SC00`)

1. Cameras on the mountain: the chip that opens a mode (`SC10`, `SC11`), or also four lenses on the mountain at rest? **Recommended: the chip.**
2. Inside a lens: the piece of our painted mountain near the camera, or only a camera glyph? **Recommended: our mountain** (if it reads as a broadcast, fall back to the glyph).
3. The places screen: the rail of sign cards (`SC2`), or text chips as in the food map? **Recommended: the rail.**

## For the architect (additions to round 1's list)

1. The grouping rule changed (posts with two plates and a count, fixed footprint 38 x 50, closest pair first): the shared fixture `tools/fixtures/services-groups.json` must be written for this rule, not round 1's.
2. `services.json` items should keep the OSM tags the card shows (`opening_hours`, `fee`, `operator`) and the object's edit date; nothing else is displayed.
3. The cameras chip is a new fixed control on the mountain's top row, on both stages and both platforms; it shares the row with D1's layer chips: one owner for that row's layout.
4. The lens crops the app's own mountain picture around a fixed anchor: on the live model use the picture stage's image, not a live render (no second 3D pass).
5. MTA link out: `https://mta.ski/en/resorts/gudauri-kobi#webcams`, Custom Tab or `SFSafariViewController`.

## Not done, honestly

- The station sheet's "chosen from a list" pin on the main mountain (round 1 `SC6`) and the weather tab row are not redrawn; they take the new plate and lens as they are.
- The menu board (`SC1`) shows the games tile without its three thumbnails (those pictures are not in the new canvas' asset store); the real menu keeps them.
- Not held on a phone; frame cost not measured; ru and ka unread by a speaker.
