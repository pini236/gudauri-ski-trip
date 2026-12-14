# Handoff: "new this season" (the mark, the list, the mountain with no invented line)

Canvas https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2, page "חדש העונה (13.12)" (`new`), boards `WN00` (summary and the three questions) and `WN1` to `WN16`. Source: `design/redesign/tools/wn_boards.py` (built on `sf_boards.py`; reliefs in `design/redesign/assets/wn/`). Brief: `docs/handoff/2026-12-13-whats-new-design/BRIEF.md`. Content sources: `docs/handoff/2026-12-13-gudauri-updates-research/WHATS-NEW-ON-THE-MAP.md` and `REPORT.md`.

**Waiting for Pini (rule 7). Nothing is built.** Drawn in the design tool, top view on the site's hillshade with our real runs and lifts; not tried on a phone. In the apps the same rules apply to the live 3D model and the picture stage. Both apps get the same design; the site is out (decision 102).

## The honesty rule, as drawn

- **No line is drawn for any new run or lift.** Nothing connects two ends: no chord, no dashes, no ribbon, no corridor glow.
- **Tatra 3** (both ends known): the two ends of our own `Tatra 1` and `Tatra 2`, which MTA says it shares. Bottom a ring, top a filled dot, in the run's colour, each with a soft round halo.
- **Kobi 2, Kobi 3, New Goodaura 3, the drag lifts and the carpet** (ends not known): one pin at a real station of ours: the Kobi gondola's upper station (one counted pin, "חדש · 2"), the New Goodaura chair's top, the Snow Park lift's bottom station (counted, "חדש · 3").
- `WN11` (the real line arrives) is demonstrated on `Tatra 2`, a real line, with a banner saying so on each phone.
- "Open" on `WN5` and `WN12` is an example of the state after 20.12. The apps show open only when the live feed says open.

## 1. The mark: fresh corduroy (`WN1`)

- A pill filled with the groomer's stripes: `repeating-linear-gradient(115deg, acc 0 3px, acc2 3px 6px)`, day `#6B3FD4` / `#5730BE` with white text, night `#B79CFF` / `#A485F6` with `#1A0B3D` text; a 1.5 px accent ring. The accent is ours, never a run colour. Word in Heebo 800.
- Sizes: small 22 high (12.5 px text: shelf card, list row), medium 28 (14.5: sheets, cards), large 64 (34: the share card, store and promo images).
- **States:** new (the pill alone); new and open / new and closed (a second segment on the casing colour with the status dot and the existing word `status.lift_open` / `status.lift_closed`); "line coming" (not a badge: a two-dot glyph, filled and ring with nothing between, and the words `הקו בדרך`, secondary ink); retired (outline pill, secondary ink, no fill, word `פורק`).
- **Motion:** one light band crosses the stripes, 600 ms ease-out, once, the first time this new thing is seen on this phone. Then the mark is still. No loop anywhere.
- **Where it sits:** shelf card: top corner, across from the colour bar. List row: after the name. Lift or run sheet: beside the title, joined with the status. On the mountain: a flag of the chosen-lift family (`SF2`): corduroy segment first, then the name on the run's colour (a lift: on ink), 2 px casing ring, 10 px stem; the same placement rule as the lift flag (flips below within 100 of the top, slides along the edge).
- **Screen reader:** the badge reads `app.new_badge_a11y` before the name ("חדש העונה: Tatra 3"); with a status: "חדש העונה: Tatra 3, סגור". Contrast: white on the day accent 6.6:1, dark on the night accent 8:1; the stripe pair differs only slightly, so the text contrast holds on both stripes.
- Reduced motion: no light band.

## 2. The list "חדש העונה" (`WN2` entries, `WN3` first time, `WN4` later, night, English, `WN5` after the opening)

- **Entries:** (a) a one-time card on the home mountain, above the bottom buttons (68 high, accent ring, the badge with its light band, title, one line, X). A tap opens the list, X dismisses, either way it never returns. (b) A wide tile at the top of the menu, with a corduroy edge and the count; after the first visit the count goes and the ring becomes a normal line. (c) The same tile under the two tiles of the pre-season sheet (`IX2`). Small "חדש" flags stay on the mountain at rest.
- **The list:** a sheet over the dimmed mountain. Header: a 64 circle with the count on corduroy, the title, "גודאורי · 2026/27 · נפתחת ב-20.12" (after the opening: without the date). Sections: runs 4, lifts 3, more 2. Rows 55 min-height: colour bar or icon, name, one line, live status at the end. Night skiing and snowmaking carry no status. Rows in this list do not repeat the badge.
- **First time:** the light band crosses the count circle, rows enter one after another (40 ms apart, 220 ms each, 8 px rise and fade), done by 700 ms. **Later:** the sheet opens like any sheet.
- **Detail card** (`WN7`): title with the joined badge, kind line, facts (start, end, length; only what MTA published), "line coming" or "הקו על המפה", source and date, a share button. Selecting an item flies the camera with the existing selection calls (`showRun` rules of the launch feedback design); every other line goes quiet.
- **Content (all from MTA, dates in the research report):** Tatra 3 blue 3 km, from the Goodaura top to the Shino bottom; Kobi 3 blue 3 km; Kobi 2 blue 2.3 km (2,345 m in MTA's catalogue); New Goodaura 3 blue, night lit, no length published; two drag lifts, 1.4 km together, and a 200 m covered carpet, Snowpark area; night skiing on New Goodaura (New Goodaura 3, Pirveli), hours not published; snowmaking 12.5 km, 7.5 new, seven flagged trails. Possible colour changes are not shown.

## 3. On the mountain (`WN6` three options, `WN7`, `WN8` Kobi side, `WN9` lifts, `WN10` night and snowmaking, `WN12` shelf)

- **No line yet, three options for Tatra 3 (`WN6`):** A, ends: the two ends with halos. **B, beacon (recommended):** the ends plus a column of light standing on the top end (world up on the live model, screen up on the picture), visible from the whole mountain and impossible to read as a route. C, siblings: Tatra 1 and 2 (real lines) lit at 75 percent; not recommended, a sibling is easily read as Tatra 3, and it works for one run only.
- Recommended behaviour: at rest only the small flag; the beacon rises once (500 ms) when the item is chosen from the list, the shelf or a tap on the flag, and stands while it is chosen.
- **Kobi 2 and 3 (`WN8`):** choosing either crosses to the Kobi side with the approved move and compass (`SF6`, `SF7`); one counted pin at the gondola's upper station; the sheet lists both.
- **New lifts (`WN9`):** one counted pin at the Snow Park bottom station; the sheet says the exact position is not published. The old chairs stay drawn as today.
- **Night skiing (`WN10`):** Pirveli (a real line) lights with lamp dots; New Goodaura 3 is a flag at the chair's top. **Snowmaking:** the six flagged runs we have lines for light together; the seventh is the pin. On a run card: a small moon or snowflake icon beside the name (no new text).
- **In the run shelf (`WN12`):** a new run is an ordinary card with the badge; on settle the camera flies to the ends and the beacon rises, in place of the line and the name pill.

## 4. The real line arrives (`WN11`)

- Trigger: the data changes a run's `lineStatus` to `real`. The first time this phone shows the run after that: the beacon folds into the top point (200 ms), the line draws itself from top to bottom (900 ms ease-out, stroke reveal), the name pill lands on the line (120 ms). Once per run per phone; afterwards it is a normal run.
- The card: "הקו על המפה" replaces "הקו בדרך"; length, drop and profile now come from the line. The badge stays until the season ends.
- Reduced motion: the line appears with a 150 ms fade.

## 5. Share card (`WN13`) and retired lifts (`WN14`)

- Share: one image, 1080 x 1350 (drawn at half size), night relief, the large badge, four numbers (4 new blue runs, 3 new lifts in the Snowpark area, 12.5 km of snowmaking, opening 20.12), the app name and the `/app` link (the builder adds `?s=share-new`). No names, no personal data. **The wording is Pini's to approve.**
- Retired (Khada, the old Snow Park chair): grey dotted line, hollow stations, the outline badge `פורק`, "1986 עד 2026" for Khada (MTA; no year is known for the Snow Park chair, so none is shown). **Not shown until Pini says the lifts are confirmed removed.**

## Addendum (Pini, 13.12.2026, later): marked on the map, the MTA line, "revealed by us" (`WN15`, `WN16`)

- **Everything new is marked on the mountain at rest (`WN15`),** not only in the list: Tatra 3 by its two ends and its flag; New Goodaura 3 by a flag at the chair's top; the new lifts by a soft area (a blurred glow with no edge, radius about 44) and a counted flag "חדש · 3 · אזור הסנופארק" at the Snow Park bottom station; Kobi 2 and 3 by a counted flag on the ridge that crosses to the Kobi side, and one counted pin there. Runs of ours with snowmaking or night lighting carry a 22 px disc (snowflake or moon) at mid-line, shown when zoomed in (hidden when two discs would touch). Still no line, chord or ribbon.
- **The MTA line (`WN16`, with and without, side by side):** `מבוסס על המפה של MTA` with a small external-link glyph, 12.5 px, secondary ink, underlined in the line colour, a 44 high target. It sits at the foot of the item card and once at the foot of the list. Never on the map, never on a pin or a flag. It replaces the "per MTA, date" line of the first round.
- **A tap on it** opens a quiet sheet (not a warning): title `המפה הרשמית של MTA`, `mta.ski`, one sentence saying what was taken from it (names, colours, start and end), one button `פתיחה בדפדפן` to `https://mta.ski/en/resorts/gudauri-kobi/maps`. No endorsement is claimed.
- **Revealed by us:** the one-time card on the mountain says `אספנו הכל: 4 מסלולים, 3 רכבלים, גלישת לילה`; the first opening of the list is the event (section 2). No "first" or "exclusive" anywhere, and nothing reads open before the live feed says so.
- New strings: `app.new_based_mta` (he `מבוסס על המפה של MTA`, en `Based on MTA's map`, ru `По карте MTA`, ka `MTA-ს რუკის მიხედვით`), `app.new_mta_title` (`המפה הרשמית של MTA` / `MTA's official map` / `Официальная карта MTA` / `MTA-ს ოფიციალური რუკა`), `app.new_mta_body` (`השמות, הצבעים, וההתחלה והסיום של המסלולים החדשים לקוחים ממנה.` / `The names, colours, start and end of the new runs come from it.` / ru and ka: content), `app.new_open_browser` (`פתיחה בדפדפן` / `Open in browser` / `Открыть в браузере` / `ბრაუზერში გახსნა`), `app.new_home_sub` (`אספנו הכל: {runs} מסלולים, {lifts} רכבלים, גלישת לילה` / `All in one place: {runs} runs, {lifts} lifts, night skiing` / ru and ka: content). `app.new_source` is dropped.

## Strings (proposed; ru and ka for the content check)

| Key | he | en | ru | ka |
|---|---|---|---|---|
| `app.new_badge` | חדש | New | Новое | ახალი |
| `app.new_badge_a11y` | חדש העונה: {name} | New this season: {name} | Новое в сезоне: {name} | ახალი ამ სეზონში: {name} |
| `app.new_title` | חדש העונה | New this season | Новое в сезоне | ახალი ამ სეზონში |
| `app.new_sub_pre` | גודאורי · {season} · נפתחת ב-{date} | Gudauri · {season} · opens {date} | Гудаури · {season} · открытие {date} | გუდაური · {season} · იხსნება {date} |
| `app.new_sub` | גודאורי · {season} | Gudauri · {season} | Гудаури · {season} | გუდაური · {season} |
| `app.new_tile_sub` | {runs} מסלולים · {lifts} רכבלים · גלישת לילה | {runs} runs · {lifts} lifts · night skiing | {runs} трассы · {lifts} подъёмника · ночное катание | {runs} ტრასა · {lifts} საბაგირო · ღამის სრიალი |
| `app.new_home_title` | חדש העונה בגודאורי | New this season in Gudauri | Новое в Гудаури в этом сезоне | ახალი გუდაურში ამ სეზონში |
| `app.new_sec_runs` | מסלולים | Runs | Трассы | ტრასები |
| `app.new_sec_lifts` | רכבלים | Lifts | Подъёмники | საბაგიროები |
| `app.new_sec_more` | ועוד | More | Ещё | სხვა |
| `app.new_line_coming` | הקו בדרך | Line coming | Линия скоро | ხაზი მალე |
| `app.new_line_real` | הקו על המפה | Line on the map | Линия на карте | ხაზი რუკაზეა |
| `app.new_start` / `app.new_end` / `app.new_length` | התחלה / סיום / אורך | Start / End / Length | Старт / Финиш / Длина | დასაწყისი / დასასრული / სიგრძე |
| `app.new_top_of` / `app.new_bottom_of` | ראש {lift} / תחתית {lift} | {lift} top / {lift} bottom | верх {lift} / низ {lift} | {lift} ზედა / {lift} ქვედა |
| `app.new_source` | לפי MTA · {date} | Per MTA · {date} | По данным MTA · {date} | MTA-ს მიხედვით · {date} |
| `app.new_kobi_title` | חדש בצד Kobi | New on the Kobi side | Новое на стороне Kobi | ახალი Kobi-ს მხარეს |
| `app.new_snowpark` | אזור הסנופארק | Snowpark area | Зона сноупарка | სნოუპარკის ზონა |
| `app.new_place_unknown` | המיקום המדויק עוד לא פורסם | Exact position not published yet | Точное место пока не опубликовано | ზუსტი ადგილი ჯერ არ გამოქვეყნებულა |
| `app.new_drag_lifts` | {n} מעליות גרירה | {n} drag lifts | {n} бугельных подъёмника | {n} საბუქსირო საბაგირო |
| `app.new_carpet` | מסוע מקורה | Covered magic carpet | Крытый траволатор | გადახურული კონვეიერი |
| `app.new_together` | {km} ק״מ יחד | {km} km together | {km} км вместе | სულ {km} კმ |
| `app.new_night` | גלישת לילה ב-{place} | Night skiing on {place} | Ночное катание на {place} | ღამის სრიალი: {place} |
| `app.new_night_lit` / `app.new_night_hours` | מוארים / שעות: עוד לא פורסמו | Lit / Hours: not published yet | Освещены / Часы: пока не опубликованы | განათებული / საათები: ჯერ არ გამოქვეყნებულა |
| `app.new_lit_at_night` | מואר בלילה | Lit at night | Освещена ночью | განათებულია ღამით |
| `app.new_snowmaking` | שלג מלאכותי | Snowmaking | Искусственный снег | ხელოვნური თოვლი |
| `app.new_snow_sub` | {km} ק״מ, מהם {new} חדשים | {km} km, {new} of them new | {km} км, из них {new} новых | {km} კმ, აქედან {new} ახალი |
| `app.new_retired` | פורק | Dismantled | Демонтирован | დემონტირებულია |
| `app.new_share_*` (card) | חדש העונה · מסלולים כחולים חדשים · רכבלים חדשים באזור הסנופארק · ק״מ של שלג מלאכותי · פתיחת העונה · הכל על ההר, באפליקציה | New this season · new blue runs · new lifts in the Snowpark area · km of snowmaking · season opening · The whole mountain, in the app | (content) | (content) |

Existing keys reused: `status.lift_open`, `status.lift_closed`, `lift.kind_drag_lift`, `lift.kind_magic_carpet`, `run.share_button`, `map.kobi_side`. Russian plural forms and all Georgian text need the content check.

## Performance (cost of every effect, and the picture-stage fallback)

| Effect | Live model | Picture stage | Runs forever? |
|---|---|---|---|
| Corduroy fill | a static CSS/Compose/SwiftUI gradient or a 6 px tiled bitmap; no shader | same | no |
| Light band on a badge | one translate of a gradient mask, 600 ms, then removed | same | no, once per item per phone |
| End halos | two billboard sprites (one 64 px radial texture, additive) | two blurred circles in the overlay | no, static |
| Beacon | one billboard quad with a vertical gradient texture, additive, depth test off; rise = scale Y over 500 ms; only for the chosen item, so at most one on screen | one sprite in the overlay, same rise | no, static while chosen |
| New flags at rest | projected labels, the same path as the lift flag and food pins (at most five on screen) | overlay views at picture points | no |
| Line draw-in | the existing run mesh revealed by a 0 to 1 uniform or a growing vertex count, 900 ms | stroke-dash reveal on the overlay path | no, once |
| Lamp dots on a night run | up to about 15 small sprites along one run, only while night skiing is chosen | dots in the overlay | no |
| List cascade | 9 rows, opacity and 8 px translate | same | no, first open only |

Low-end fallback: drop the beacon rise and the halos (static beacon sprite), drop the cascade. No effect needs a new shader pass.

## Data shape (the architect's answer, 13.12.2026, `docs/ARCHITECTURE.md`; replaces the first proposal)

- **The list** is a new file, `site/data/whats-new.json` (schema 1, `rev`, items with their text in four languages), refreshed by both apps on the path `runs-and-lifts.json` already uses (ETag, at most every 6 h, packaged copy as fallback), so the list can change without a store release.
- **A run or a lift** carries `new: "2026-27"`. Certainty stays in `research`. **There is no `lineStatus` field:** a run without a real line sits in the existing `missing[]` (name, colour, `new`, from and to as lift stations), never with coordinates, and the app shows it as the "line coming" card and marks, with no map line. When a real line arrives the run moves into `pistes[]` and the draw-in of section 4 plays once.
- **One store version first** carries the screen, the mark, the no-line card, the strings and the reader.
- What the design needs from the data, in those terms: for a `missing[]` run, `from` and `to` (a lift and top or bottom) when both ends are known, or one `near` station; for an area item (the Snowpark lifts), one `near` station and a text; `night` and `snowmaking` flags per run; per phone: seen items, the home card dismissed, lines already drawn in.

## Risks for the architect (rule 11: both platforms, data contract)

1. **Remote data that changes the map** (a real line arriving without a store release): validation against the accuracy rules, caching, and what an old app does with an unknown `lineStatus`.
2. **`/api/status` names:** the live feed must map `Tatra 3`, `Kobi 2`, `Kobi 3`, `New Goodaura 3` and the new lifts (`trail_keys.ts` holds only runs in our data); until then the status segment must hide, not say closed.
3. **Stage calls:** selecting an item with no line needs a call that frames two points or one point and shows the beacon (`Stage.showNew(id)` or an extension of `showRun`); Kobi items reuse the face turn; the shelf must accept a run with no geometry (no profile, no steepness, no sort keys by drop).
4. **Shelf and lists assume geometry** (length from the line, rank discs, filters by lift): a new run has only MTA's length.
5. **Night and snowmaking flags** come from MTA's feed per trail: a contract field if they are to stay current; otherwise static in the file.
6. **Retired lifts:** `fromLifts` of nearby runs are computed from lift positions (Kikilo 1 lists Khada); removal changes run connections, so "retired" must be a display state first, not a deletion.
7. **Measurement:** new events (list opened, item opened, share) need a row in `docs/GROWTH.md` before any build. **Policy:** nothing personal is sent; the share card is an image.
8. The corduroy badge as a tiled image or gradient must look the same on both platforms at 1x to 3x (stripe period 6 px, 115 degrees).

## Three questions for Pini (also on `WN00`)

1. **A new run with no line:** ends (A), beacon (B) or siblings (C)? **Recommended: B**, with the small flag at rest and the beacon when the run is chosen.
2. **Where the new things appear:** only in the list, or also in the run shelf and the lifts list, with the one-time card on the mountain? **Recommended: everywhere, and the card once.**
3. **The share card:** are the wording and the numbers on `WN13` approved? **Recommended: yes**, without run names, so it does not age when something changes.

## Rejected (one line each)

- A dashed or faded chord between the ends (reads as the run; breaks accuracy rule 1). A blurred corridor between Tatra 1 and 2 (uses a position read from the protected map).
- A pulsing or looping badge (battery, and it stops being special). A sparkle or star glyph (generic; the corduroy is ours).
- A separate "new" tab or screen outside the mountain (the app is the mountain; the list is a sheet on it).
- Showing the possible colour changes or the T-bar lengths one by one (not announced; the 800 m and 600 m split is an inference).

## Not done

Russian and Georgian screens are not drawn (badge only, `WN1`); the store-screenshot and promo use of the mark is specified (large size) but not drawn as store images; the live 3D model look of the beacon is described, not rendered; nothing was tried on a phone.
