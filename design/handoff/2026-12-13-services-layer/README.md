# Handoff: useful places on the map (toilets, ATMs, parking, help) and MTA's live cameras

Canvas https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2 (version 12), page "מקומות שימושיים ומצלמות חיות (13.12)" (`svc`), boards `SC00` (summary, three questions), `SC1` to `SC9` (useful places) and `SC10` to `SC13` with `SC7` (live cameras, round 2). Source: `design/redesign/tools/sc_boards.py` (built on `sf_boards.py`; reliefs in `design/redesign/assets/sc/`, canvas urls in `assets/sc/urls.json`). Brief: `docs/handoff/2026-12-13-services-layer-design/BRIEF.md`.

**Waiting for Pini (rule 7). Nothing is built.** Drawn on real data: every position is from OpenStreetMap (`design/redesign/assets/sc/osm-services.json`, the OSM API map call of 13.12.2026, bbox 44.44,42.455,44.53,42.56, (c) OpenStreetMap contributors, ODbL). MTA's map gave no position (accuracy rule 2). Top view on the site's hillshade; in the app the same rules apply to the live 3D model and, as the fallback, the picture stage. Distances on the boards are from a sample "me" point. Not tried on a phone. Both apps get the same design.

## What OSM has (13.12.2026, after merging duplicates)

73 places: toilets 10, ATMs 8 (11 nodes, three pairs drawn twice), parking 13 and fuel 2, ski rental and ski shops 17, help 7 (rescue posts 3: `amenity=rescue_station`, one also `emergency=mountain_rescue`; pharmacies 2; police 2), playgrounds 5, viewpoints 9 (23 nodes: 14 of them are the vertices of the Friendship Monument balcony, tagged one by one, merged within 120 m), ticket offices 2. Most have no name. MTA lists more of some kinds (rescue six, toilets eight) on its protected illustration; we show only what OSM has and never borrow MTA's positions.

## 1. Where it lives — `SC1` (recommended), `SC9` (alternatives)

- **A tile in the menu, in a new last row beside the cameras tile (section 5):** title `מקומות שימושיים` (not `שירותים`: in Hebrew that word reads as "toilets") and a live line. Live line: with a location, `הכי קרוב: {kind} · {dist}` for the kind last chosen (first time: toilets); without, `שירותים, כספומט, חניה ועזרה`. The tile opens the services screen.
- **Why it does not clutter:** the main mountain does not change; the food screen keeps its three chips; the new things live behind one tile that names them.
- **Alternative B (`SC9`, not recommended):** a second chip row in the food screen (what next to where). Two filters on one map, and the food screen loses its simple shape.
- **Alternative C (`SC9`, rejected):** a layers button on the main mountain that turns everything on. The mountain fills with symbols: what Pini asked not to do.
- Kept as today: the station sheet's "near this station" list (toilets and rescue posts from `places.json`); a tap there now lands on the mountain as in section 4.

## 2. The services screen — `SC2` all, `SC3` toilets on the mountain, `SC4` help (night), `SC5` a place with no name (night), `SC8` English

The food map pattern, unchanged where it can be (decision 109): one movable map on the live model, low sheet (peek with the chips and two rows, half, card), back and compass at the top, where-am-I riding the sheet, a place card with `ניווט` and `שיתוף`.

- **Chips, one row, 44 high, scrolling sideways inside the sheet** (the page never scrolls sideways; the last chip is cut by a 36 px fade to show there is more): `הכל · {n}`, `עזרה`, `שירותים · {n}`, `כספומט · {n}`, `חניה · {n}`, `השכרה · {n}`, `קופות · {n}`, `לילדים · {n}`, `תצפיות · {n}`. "Help" has no count (a number there reads as a score). Parking includes the two fuel stations (own glyph). Pharmacy, first aid and rescue are one chip, `עזרה`: one place to look in a hurry.
- **A chip:** frames the camera on its places (`framePoints` with the sheet inset), the map stays free (pan, pinch, turn). Its places are pins; every other place is a quiet dot (10 px, ink at 42 percent, 1.5 px casing ring, no name, never grouped, still tappable with a 44 px hit area; a pin wins a tie). The list shows only the chip's places, nearest first; the first row carries the small label `הכי קרוב אליך` when there is a location.
- **Pins:** 30 round, ink fill (day `#0E2233`, night `#EAF1F8`), glyph 16 in the casing colour, 2 px casing ring. Help kinds: red fill (day `#C4261D`, night `#FF6B61` with a dark glyph `#2A0603`). Glyphs: `WC` letters, a banknote, `P`, a fuel pump, a pair of skis, a ticket, a child, binoculars, a heavy cross (rescue), a capsule (pharmacy), a shield (police). One glyph per kind everywhere (pin, list row, card, menu tile).
- **Names on the map:** only in a kind chip, only for a place that has a name in OSM, only when its 78 x 30 box is free (the food rule). A place with no name is titled by its kind in the list and the card, and its line says where: `ליד התחנה העליונה של {lift}` / `ליד התחנה התחתונה של {lift}` (existing `app.food_near_top` and `app.food_near_bottom`, the nearest station of `places.json` within 600 m), else `בכפר` or `על ההר`.
- **"All" without clutter (`SC2`):** glyphs only, no names. Pins whose drawn boxes would touch (4 px margin) merge, repeatedly, until none touch: one kind → one pin with a count badge (20 round, casing fill, ink number, ring in the pin's colour); mixed kinds → a **spot pill** (glass, 34 high, up to three kind glyphs, help first then the most common, and `+n` for the rest). A tap on a stack or a spot fits the camera to its places. In a kind chip, places of that kind closer than 30 px to the seed stack the same way, at any zoom. The existing counted cluster (any kind, only when far, under 0.12 px a metre) applies unchanged when the camera is pulled far out.
- **Chosen place (`SC5`):** the pin grows to 38 with a halo and its title, the others dim to 40 percent, the sheet becomes the card (title, where, distance, `ניווט`, `שיתוף`). As the food card.
- **Opening:** with a location, chip "All" framing you and your nearest places; without, the village (old village and New Gudauri). From the menu tile's live line, the screen opens on that kind's chip.
- **Attribution (`SC2`):** one quiet line `© OpenStreetMap` on a small glass chip, 11.5 px, bottom start corner of the map, 30 above the sheet; this screen only. It rides the sheet like where-am-I.

## 3. Help: serious and quick — `SC4`

- `עזרה` is the second chip, right after "All", always visible without a scroll; red outline, a heavy cross, red fill when on.
- At the head of its list, before any place: the row `חירום · 112` (56 high, red 2 px outline, a red phone disc, a red `חיוג` button). One tap opens the phone's dialler with 112 (Georgia's emergency number); it never calls by itself.
- Then the help places, nearest first: rescue posts (`עמדת הצלה`, existing `places.kind_aid`), pharmacies (OSM names `36.6`, `GPC`), police. Red pins, no decoration, no animation beyond the camera move.
- Night is drawn (`SC4`): red stays readable on the dark map (`#FF6B61`, glyph `#2A0603`, 7:1).

## 4. The main mountain — `SC6`

- **At rest: none of these.** No toilets, ATMs, parking or rescue posts on the main mountain, as today.
- **Chosen from a list** (the station sheet's "near this station", or a future search): one pin with a **flag of the lift flag family** (decision 109): the 32 high ink pill with the kind glyph at its start and the kind or the name, 2 px casing ring, 10 px stem to the pin; same placement rule (`map-flags.json`). The camera uses the existing call (`framePoints` for the pin and its station, the `free .54` space above the sheet). Closing the sheet takes the pin and flag away (200 ms fade). Help kinds keep the red pin; the flag stays ink.

## 5. Live cameras: first-class (round 2, Pini 13.12.2026) — `SC10` (recommended), `SC11` (alternative), `SC12` the sheet, `SC13` the new-this-season row, `SC7` the weather tab

Pini: the cameras are an important discovery and must be seen without searching. MTA shows four on `https://mta.ski/en/resorts/gudauri-kobi#webcams` (Soliko, Goodaura, Vitamin Gudauri, MTA Kudebi; all four "offline" on 13.12.2026). We link out; no stream, picture or embedding in the app without MTA's permission.

- **On the home mountain, at rest (`SC10`, recommended A):** four small camera marks: 32 glass disc, ink camera glyph, 2 px accent ring, a state dot at the top end (grey: not live; red with a soft ring: live; none: no status from us). Each mark sits **beside** a real place of ours (16 px off the anchor, never on it), because MTA gives no position: Soliko by the Soliko lift's bottom station (its top is Vitamin's), Vitamin Gudauri by Vitamin Cafe (OSM `n4685037390`, certainty A), Goodaura by the Goodaura top station, MTA Kudebi by the Kudebi top station. The words only ever say "near the lift" or "near Vitamin Cafe". The ends chosen are a placement choice, to be checked against the first live picture of each camera. No labels at rest; four marks, no clutter. They show on the live model and the picture stage (fixed anchors); on the Kobi face none.
- **Alternative B (`SC11`):** no marks at rest; one glass chip under the top pill, `מצלמות חיות · 4` with the state dot. Less on the mountain, but you do not see where they are until you tap.
- **In the menu (`SC1`):** a tile `מצלמות חיות` with the live line `4 מצלמות · כרגע לא משדרות` (or `{on} מתוך {n} משדרות`), in a new last row beside `מקומות שימושיים`.
- **The cameras sheet (`SC12`):** from the tile or the new-this-season row: the camera fits all four marks above the sheet; the sheet lists the four (name as MTA writes it, the "near" line, the state). A tap on a mark or a row: that mark grows with its name, the sheet shows the kicker `מצלמה חיה`, the name, the near line, the state (`כרגע לא משדרת` / `משדרת עכשיו`) and one button `צפייה באתר MTA` with the external-link glyph (Custom Tab / `SFSafariViewController`). The X closes back to the mountain.
- **In "new this season" (`SC13`):** section "more" (`app.new_sec_more`) gains the row `מצלמות חיות`, line `4 מצלמות של MTA על ההר`, status `לא משדרות` / `{on} משדרות`; the count in the circle goes from 9 to 10. A tap opens the cameras sheet. This keeps `design/handoff/2026-12-13-whats-new/README.md` and this design in agreement (that handoff needs the row and the count added when it is built).
- **Also in the weather tab (`SC7`):** the same row, `מצלמות חיות`, opening the cameras sheet; three honest states drawn.
- **Status:** live or not comes only from MTA, read by our server from the same page (data proposal); until then no dot and the line `4 מצלמות`. Never "live" without that reading.
- Motion: the marks never move or pulse at rest (the live dot's ring is static); opening the sheet frames the marks (450 ms); reduced motion: a cut with a 150 ms fade.

## Motion and reduced motion

- Chip change: camera fit 450 ms ease-out; in-focus pins and quiet dots crossfade 160 ms; the list crossfades 120 ms. Grouping (stacks, spots) recomputed when the camera rests, crossfade 120 ms; pins follow every frame on the pose the stage draws with (the fix 1 rule).
- Stack or spot tap: camera fit 450 ms. Chosen pin: grows 120 ms, the halo fades in.
- Help chip and the 112 row: no motion of their own.
- Reduced motion: every camera move a cut with a 150 ms fade; no grow, the chosen pin appears at its size.

## Cost (both platforms)

- At most 73 places: projection per frame is 73 points (the food map already projects 26); grouping at rest is O(n²) on 73 boxes of fixed size (no text measuring), under 1 ms.
- Quiet dots drawn in one pass (Android: one `Canvas` draw; iPhone: one `Canvas` or one layer), not one view each. Pins and pills as overlays like the food pins: at most about 15 on screen after merging.
- Glyphs are vector (11 small paths), no new textures, no new pictures; no shader, no blur on the map (the spot pill's glass is the same material as the existing pills; on weak phones the solid fallback of the sheet).
- **Picture stage fallback:** the same pins and pills projected on the picture through its existing transform (as the food fallback). Places outside the picture are left out, and the list says nothing about them (they still show in the list, with distance).
- Data: about 12 KB of JSON (gzip about 3 KB).

## Strings (proposed; ru and ka for the content check)

| Key | he | en | ru | ka |
|---|---|---|---|---|
| `app.menu_useful` | מקומות שימושיים | Useful places | Полезные места | სასარგებლო ადგილები |
| `app.menu_useful_near` | הכי קרוב: {kind} · {dist} | Nearest: {kind} · {dist} | Ближайшее: {kind} · {dist} | უახლოესი: {kind} · {dist} |
| `app.menu_useful_none` | שירותים, כספומט, חניה ועזרה | Toilets, ATMs, parking and help | Туалеты, банкоматы, парковка и помощь | ტუალეტები, ბანკომატები, პარკინგი და დახმარება |
| `app.useful_chip_help` | עזרה | Help | Помощь | დახმარება |
| `app.useful_chip_wc` | שירותים · {n} | Toilets · {n} | Туалеты · {n} | ტუალეტები · {n} |
| `app.useful_chip_atm` | כספומט · {n} | ATM · {n} | Банкоматы · {n} | ბანკომატები · {n} |
| `app.useful_chip_parking` | חניה · {n} | Parking · {n} | Парковка · {n} | პარკინგი · {n} |
| `app.useful_chip_rental` | השכרה · {n} | Rental · {n} | Прокат · {n} | გაქირავება · {n} |
| `app.useful_chip_tickets` | קופות · {n} | Tickets · {n} | Кассы · {n} | სალაროები · {n} |
| `app.useful_chip_kids` | לילדים · {n} | Kids · {n} | Детям · {n} | ბავშვებისთვის · {n} |
| `app.useful_chip_view` | תצפיות · {n} | Views · {n} | Виды · {n} | ხედები · {n} |
| `places.kind_atm` | כספומט | ATM | Банкомат | ბანკომატი |
| `places.kind_parking` | חניה | Parking | Парковка | პარკინგი |
| `places.kind_fuel` | תחנת דלק | Fuel station | АЗС | ბენზინგასამართი |
| `places.kind_rental` | השכרת ציוד | Ski rental | Прокат снаряжения | აღჭურვილობის გაქირავება |
| `places.kind_kids` | גן משחקים | Playground | Детская площадка | საბავშვო მოედანი |
| `places.kind_view` | תצפית | Viewpoint | Смотровая площадка | ხედის წერტილი |
| `places.kind_pharmacy` | בית מרקחת | Pharmacy | Аптека | აფთიაქი |
| `places.kind_police` | משטרה | Police | Полиция | პოლიცია |
| `app.useful_nearest` | הכי קרוב אליך | Nearest to you | Ближе всего | ყველაზე ახლოს |
| `app.useful_in_village` / `app.useful_on_mountain` | בכפר / על ההר | In the village / On the mountain | В деревне / На горе | სოფელში / მთაზე |
| `app.useful_112` | חירום · 112 | Emergency · 112 | Экстренная помощь · 112 | გადაუდებელი · 112 |
| `app.useful_call` | חיוג | Call | Позвонить | დარეკვა |
| `app.useful_112_a11y` | חיוג לחירום, 112 | Call emergency, 112 | Позвонить в экстренную службу, 112 | გადაუდებელ სამსახურში დარეკვა, 112 |
| `app.useful_spot_a11y` | {n} מקומות: {kinds} | {n} places: {kinds} | {n} мест: {kinds} (plural forms) | {n} ადგილი: {kinds} |
| `app.cams_title` | מצלמות חיות | Live cameras | Веб-камеры | ვებკამერები |
| `app.cams_n` | {n} מצלמות | {n} cameras | {n} камеры (plural forms) | {n} კამერა |
| `app.cams_off` | כרגע לא משדרות | Not live right now | Сейчас не транслируют | ახლა არ მაუწყებლობს |
| `app.cams_some` | {on} מתוך {n} משדרות | {on} of {n} live | {on} из {n} в эфире | {on} / {n} ეთერშია |
| `app.cams_at_mta` | באתר של MTA | On MTA's site | На сайте MTA | MTA-ს საიტზე |
| `app.cam_kicker` | מצלמה חיה | Live camera | Веб-камера | ვებკამერა |
| `app.cam_live` | משדרת עכשיו | Live now | В эфире | ახლა ეთერშია |
| `app.cam_off` | כרגע לא משדרת | Not live right now | Сейчас не транслирует | ახლა არ მაუწყებლობს |
| `app.cam_watch` | צפייה באתר MTA | Watch on MTA | Смотреть на сайте MTA | ნახვა MTA-ს საიტზე |
| `app.cam_near_lift` | ליד הרכבל {lift} | Near the {lift} lift | Рядом с подъёмником {lift} | {lift} საბაგიროსთან |
| `app.cam_near_place` | ליד {place} | Near {place} | Рядом с {place} | {place}-თან |
| `app.cams_sheet_sub` | {n} מצלמות של MTA | {n} MTA cameras | {n} камеры MTA (plural forms) | MTA-ს {n} კამერა |
| `app.new_cams_sub` | {n} מצלמות של MTA על ההר | {n} MTA cameras on the mountain | {n} камеры MTA на горе | MTA-ს {n} კამერა მთაზე |
| `app.cams_off_all` | לא משדרות | Not live | Не в эфире | არ მაუწყებლობს |
| `app.cam_mark_a11y` | מצלמה {name}, {state} | Camera {name}, {state} | Камера {name}, {state} | კამერა {name}, {state} |

Existing, reused: `app.food_all` (`הכל · {n}`), `places.kind_wc`, `places.kind_aid`, `app.vill_pin_tickets`, `app.food_near_top`, `app.food_near_bottom`, `app.food_navigate`, `app.food_share`, `app.food_cluster_a11y`, `app.map_north_a11y`. `© OpenStreetMap` is not translated.

## Accessibility

- Chips are toggle buttons (`aria-pressed` / selected trait); the help chip's label reads `עזרה: עמדות הצלה, בתי מרקחת ומשטרה`.
- Pins: `{title}, {where}, {dist}`; a stack: `{kind}, {n}` (`app.food_cluster_a11y`); a spot: `app.useful_spot_a11y`. The screen reader goes through the list, nearest first, not through the map.
- The 112 row is one control with `app.useful_112_a11y`.
- Large text: the chip row keeps scrolling, list rows wrap to two lines, the menu tile line wraps. Every target 44 or more. Colours: ink pins 12:1 on the day map, red pins checked at 4.6:1 (day) and 7:1 (night) for the glyph.

## Data proposal for the architect (not a decision)

- **File** `site/data/services.json`, built by a new `tools/build-services.py` from OSM (the same fetch as `tools/build-places.py`), refreshed with the other site data and reaching the apps through the existing site-data refresh (a manual site deploy, decision 93):

```json
{"schema": 1, "fetched": "2026-12-13", "attribution": "(c) OpenStreetMap contributors, ODbL 1.0, https://www.openstreetmap.org/copyright",
 "bbox": [44.44, 42.455, 44.53, 42.56], "kinds": ["wc","atm","parking","fuel","rental","tickets","kids","view","rescue","pharmacy","police"],
 "items": [{"id": "n2155270206", "kind": "wc", "name": null, "ll": [42.47052, 44.491196], "near": "goodaura-bottom", "nearM": 145,
            "also": [], "v": 7, "date": "2025-02-24", "fee": true}]}
```

- **Kinds from tags:** `amenity=toilets` wc; `amenity=atm`, `amenity=bank` with `atm=yes` atm; `amenity=parking` parking; `amenity=fuel` fuel; `shop=ski|sports|rental`, `amenity=ski_rental` rental; `shop=ticket` tickets; `leisure=playground` kids; `tourism=viewpoint` view (skip nodes with `noexit=yes`, merge within 120 m); `amenity=rescue_station`, `emergency=mountain_rescue` rescue; `amenity=pharmacy` pharmacy; `amenity=police` police. Same kind within 15 m merges (the extra ids in `also`). A way gives its centroid. `near` from the stations of `places.json`.
- **One source:** today `places.json` also carries `wc` and `aid` for the station sheet. Proposal: `services.json` becomes the only source of non-food kinds, `places.json` keeps food and cafe, and the station sheet reads both (the architect decides).
- **How often:** weekly in the season (December to April), monthly otherwise, and on demand after a field check.
- **A pin OSM removes:** the next build drops it; the build prints a reviewed diff (added, removed, moved more than 25 m). A removed **rescue post** is never dropped silently: the build fails until a person confirms it in the diff. Nothing is kept by us beyond OSM, and no position is ever added by hand (accuracy rule 1).
- **Cameras status (optional):** the server parser already fetches `mta.ski/en/resorts/gudauri-kobi`; if the webcams block is on the same page, `/api/status` could gain `cams: {n, live}`. A contract change: architect first. Without it the row ships with `4 מצלמות` only.
- **Grouping fixture:** the "All" merge (boxes of fixed size, merge while touching) and the same-kind stack are an extension of the shared food rule: a new shared fixture (`tools/fixtures/services-groups.json`) and a reference in `tools/maplabels/rules.js`, so both apps group the same way.

## Open questions for Pini (also on `SC00`)

1. **Where it lives:** the tile `מקומות שימושיים` in the menu, or a second chip row in the food screen? **Recommended: the tile.** The food screen stays simple and the mountain does not change. The name avoids `שירותים`, which reads as toilets.
2. **Help:** a red chip second in the row, with `חירום · 112` to dial at its head? **Recommended: yes.** Only the 3 rescue posts in OSM are shown; MTA lists more, but its positions come from a protected illustration.
3. **Live cameras:** four small marks on the home mountain at rest, near their places (`SC10`), or only one chip in the top area (`SC11`)? **Recommended: the marks.** They are only four and show at once where each camera is. Either way also a menu tile, a row in "new this season" and in the weather tab. A "live" dot only once the server reads the state from MTA.

## Risks for the architect (rule 11: new data, a shared rule, both platforms)

1. A new site data file and tool; overlap with `places.json` (`wc`, `aid`) and the station sheet.
2. The grouping extension (spot pill, stack) changes a shared rule: fixture first, both platforms, deterministic (fixed box sizes, no text measuring).
3. The 112 row: Android `ACTION_DIAL` (no permission), iPhone `tel:` (the system confirms); never a direct call.
4. The cameras status is an optional `/api/status` contract change. The four camera marks are a new small layer on the home mountain (both stages); anchors are static data (a `cams` list in `services.json` or in the app), with the MTA name, the anchor place id and the near wording.
5. ODbL: the one attribution line on this screen; the About screen's credits already name OSM for the map (check that it still does).
6. Measurement: no new events proposed; if the analyst wants one, a `services_view` with the chip id (no position) goes through the contract in `docs/GROWTH.md`.
7. The live stage runs on this screen as on the food map; the picture stage is the fallback.

## Rejected (one line each)

- Services on the main mountain at rest, or behind a layers toggle (`SC9` C): the clutter Pini asked to avoid.
- A second chip row in the food screen (`SC9` B): two filters on one map.
- A separate list without a map: the question is "where", a list alone cannot answer it.
- A count on the help chip: a number there reads as a score.
- MTA's rescue posts or toilets from its illustration: accuracy rule 2.
- An embedded camera stream: needs MTA's permission and a player; one link does the job.
- Cameras only as a row inside the services screen or the weather tab (round 1): Pini wants them seen without searching.
- Camera marks at exact points: MTA gives no position; the marks stay beside a real place of ours.
