# Handoff: "New this season", round 5: the tour draws the mountain (D4, 14.12.2026)

This round is design only. Nothing is built, deployed or posted.

- **Boards:** the canvas https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2, page `new`.
- **Brief:** `docs/handoff/2026-12-14-new-this-season-tour/BRIEF.md`.
- **Pini's feedback:** `docs/handoff/2026-12-14-new-cards-feedback/LEDGER.md` (C-1 to C-10).
- **What is really new, with sources:** `docs/handoff/2026-12-14-new-cards-feedback/NEW-THIS-SEASON-CHECK.md`.
- **Generator:** `design/redesign/tools/wn5_boards.py`, which reuses the round 4 kit in `wn3_boards.py`.

Nothing starts until Pini approves on the canvas (rule 7).

## The idea

The first chair of the season. Each stop of the tour draws its new thing onto the mountain while you watch:

1. The camera arrives.
2. The line draws itself.
3. The star lands on it.
4. The card's number counts up.

The tour plays by itself, stop after stop, in the order you meet things on the mountain. Before this round the tour was a list of cards over lines that were already drawn, which is what made it flat (C-5).

**Only what is certainly new (Pini, 14.12.2026).** The tour is the six items MTA announced as new for 2026/27, the six `announced: true` items in `whats-new.json`:
- Tatra 3;
- Kobi 3;
- the two T-bars;
- the covered carpet;
- the new night lighting on the New Goodaura slope;
- 7.5 km of snowmaking.

Kobi 2 (on the 2025/26 map), New Goodaura 3 (unproven) and "Before you go" (nothing in it is new) are out of the tour and off the map. The T-bars, the carpet and the lighting are "being installed" (MTA 9.12.2026, completion scheduled for December), so no card says they are open or running.

The approved round 4 looks stay unchanged: the hollow line, the hollow cable with towers, the star on the line, the shelf, the cards and the run card.

## Boards (page `new`)

| Board | What |
|---|---|
| WN00 | Summary and three questions for Pini |
| WN3 | Cover: the whole front above the shelf, the new lines drawing in a cascade, the cover card with the play panel |
| WN21 | One stop, frame by frame (Tatra 3), with the timeline |
| WN4 | Stop 2: the T-bars draw bottom to top, two stars, "being built" |
| WN5 | Stop 4: the new night lighting; the real New Goodaura lift and slope light up |
| WN6 | Stop 5: snow rises from below on the snowmaking runs; a drawn snow gun pops in on the card (C-6) |
| WN11 | Stop 6: one turn to the Kobi side, Kobi 3 draws; no pill or compass while playing (C-7) |
| WN26 | Kobi side, paused: the compass and the side pill float above the head (C-7) |
| WN22 | End: the whole front with every new line, the cover card again with replay |
| WN23, WN24 | Every card of the tour and the end card, real size, Hebrew and English |
| WN25 | The order of the stops on the mountain |
| WN17 | One stop in English |

- **Removed from the page:** WN7 (the before-you-go sheet).
- **Approved boards, made accurate:**
  - WN2, WN12, WN13, WN19 and WN20 no longer draw a New Goodaura 3 line or mark.
  - The WN2 discovery tile says `תאורת לילה`.
  - The WN18 lift card's row says `בהקמה` and `לפי MTA, הסיום מתוכנן לדצמבר` instead of "ride time and stations at the season opening".
- **Otherwise unchanged:** WN1, WN8 to WN10, WN14 to WN16.

The boards animate in a 6 s loop (CSS only) and hold still under reduced motion.

## Order of the stops (mountain order, not data order)

| # | Stop | Item id | Camera (existing Stage calls only) |
|---|---|---|---|
| 0 | Cover | none | `framePoints` (the front new points: Tatra 3, Tatra T-bar, carpet, the old Snow Park line) |
| 1 | Covered carpet | `carpet` | `framePoints` (route points) |
| 2 | T-bars | `tbars` | `framePoints` (Tatra T-bar points plus the old Snow Park chair line) |
| 3 | Tatra 3 | `tatra-3` | `framePoints` |
| 4 | Night lighting | `night` | `showKeys({New Goodaura})` and `chooseLift(New Goodaura)` (the real slope and its lift) |
| 5 | Snowmaking | `snow` | `showKeys(refs)` (Soliko 1 and 2, Kikilo 1 and 2) |
| 6 | Kobi 3 | `kobi-3` | `showRun(KOBI_RUN)` (turns to the Kobi face), then the layer draws |
| end | Whole front, replay | none | `backToFront`, then `framePoints` of the front points (the only turn back) |

- **Why this order:** the camera turns to the Kobi face once, at the last stop, and back once at the end. The C-1 trigger (Kobi 3, then a fast swipe to a front item while the turn is still running) cannot happen in the played tour. The builder still fixes C-1 itself (wait for the turn, no fixed 650 ms) for manual swipes.
- **Shelf order:** the shelf order is this list. `WnRules.lensKeys` builds it for `WnLens.NEW`, from a new order table in `WnRules` (Android) and `GudiDomain/WhatsNew` (iPhone).
- **No new Stage call.** The draw-in, the star, the night veil, the lamps and the frost are drawn by the shell layer (`WnRouteLayer` and its iPhone twin) through `toScreen`, like the round 4 marks.
- **The night item's data:** its `refs` must become `["New Goodaura"]` and its `routes` empty (today `refs: ["Pirveli"]`, `routes: ["new-goodaura-3"]`). The night lens of the shelf shows only New Goodaura as newly lit. Pirveli's lighting is not new.

## One stop: motion

| Phase | Starts | Duration | Easing | What |
|---|---|---|---|---|
| Camera | 0 | the stage's own move (about 0.8 s) | the stage's | Wait for the stage's settle (the C-1 fix), never a fixed delay |
| Line | settle | 1.2 s | `cubic-bezier(.22,.61,.36,1)` | A run draws from its start (top) to its end. A lift's cable draws from the bottom station up, then its towers and stations fade in (0.25 s). The trim is applied to all three strokes of the hollow look (casing, colour, core) together. |
| Count | settle | 0.6 s | linear steps | The card's number counts from 0 to its value: a decimal in 0.1 steps, metres in round steps. It is skipped for a stop with no number. |
| Star | settle + 1.2 s | 0.22 s | `cubic-bezier(.34,1.56,.64,1)` (scale 0 to 1, small overshoot) | The round 4 capsule mark, with a light haptic tick (0.3). For the T-bars, the second star lands 0.12 s later. |
| Hold | settle + 1.42 s | 5 s | linear | The current segment of the story bar fills with the stop's colour |
| Advance | end of hold | the shelf's own scroll (0.45 s) | the shelf's | The next card comes to the middle, and the next camera move starts |

A full tour is six stops of about 6.5 s each, plus the camera moves: about 45 s (Pini, 14.12.2026: the stops moved too fast; was a 0.9 s line and a 3.2 s hold).

**Cover (stop 0):**
- The lens opens on the cover card, with the camera on the whole front.
- The new lines draw in a cascade, 0.12 s apart (Tatra 3, Tatra T-bar, carpet), with the same 1.2 s draw. The stars pop in the same order (far-view disc; the round 4 merge rule folds the Snow Park T-bar's mark into the carpet's).
- The tour waits for play, on the cover card's panel or on the head button. Opened from the discovery card's `סיור על ההר` (WN2), it plays at once.

**Night lighting (stop 4):**
- After the camera settles, a night veil fades in over the stage, under the WN layer (0.9 s, ease-in-out; the night `veil` token `rgba(6,11,22,.58)`).
- Then the real New Goodaura lift turns full strength (the chosen-lift look of decision 109), and its slope, our run `New Goodaura`, lights up: lamp halo, warm core and lamp dots (the approved lit look), 0.5 s fade, 0.3 s after the lift.
- Pirveli stays a quiet line, because its lighting is not new. There is no run count and no hours: MTA names the slope only.
- The veil fades out when the stop is left.
- The board shows the app's real night picture. The cheap build is the veil over the current light; the real night light would need a new Stage call (architect), so it is not proposed for this week.

**Snow (stop 5, C-6):** Pini could not see what is new about the snowmaking, so the stop now shows it twice: on the map, where it exists, and on the card.
- **On the map:** the camera frames the four snowmaking runs MTA names (`Soliko 1`, `Soliko 2`, `Kikilo 1`, `Kikilo 2`), all on the front.
  - Snow rises from below on each run: an ice band (15 dp, blur 2.5, day `#D8F1FF`, night `ICE`) is trimmed from the run's end (bottom) up to its start, over 1.7 s with ease-out, the runs 0.15 s apart.
  - Then a soft white glint (9 dp, blur 1.6, two glints per line) runs down each line every 2.8 s, linear, while the stop is open. It is never a dash pattern: dashes are the app's closed-run look.
- **On the card:**
  - The panel is a drawn fan snow gun (tripod, barrel at 38°, the app's 2.2 stroke, `#2A8FD8`). It pops in with scale 0 to 1 and the overshoot easing (0.5 s), then sprays 16 small dots from the barrel in a loop (1.4 s each, staggered).
  - The number slot holds two rows: `7.5` ק״מ `חדשים` and `75` `תותחי שלג`.
  - Only the 7.5 km is called new (MTA 18.9, 10.11 and 9.12.2026: 7.5 km additional, 12.5 km in total). MTA says 75 guns are being made for Gudauri, not that they are new, so the guns are never called new in any language.
  - The foot is `על Soliko ו-Kikilo`.
- **Photo:** none in the repo, and none may be stored from the web. The drawn gun is the recommendation. If Pini wants a real photo instead, it must be one he owns or has written rights to: a portrait (at least 3:4, 600 px wide) of the new gun shooting snow, in a panel widened to 72 dp for that card only.

**End:**
- The camera goes back to the whole front with every new line drawn (rest widths) and every star shown.
- The cover card returns to the middle, its panel now replay (`שוב`), and the story bar is full.
- Replay restarts from stop 1. Nothing else is added: no closing line, no extra card.

## States and rules

- **Playing:** the head shows `חדש העונה`, the counter `3 / 6` and a 36 dp ink pause button. The chip row is hidden while the lens plays and comes back on pause, so the mountain gains 56 dp.
- **Paused:** any touch on the mountain or the shelf pauses, and the button shows play. The current stop stays drawn.
- **Manual:** a swipe on the shelf pauses autoplay. Each card that comes to the middle draws its line in 0.5 s (same easing), with no count and no hold fill. Play resumes from the current card.
- **Stopping:** leaving the lens, opening a card, or the app going to the background stops the tour. Coming back shows the cover again.
- **Reduced motion, TalkBack, VoiceOver:**
  - no autoplay;
  - lines are drawn whole, stars are shown and numbers are shown final;
  - no glint and no veil fade (the veil appears at once);
  - each card is announced as today: title, number with its unit, caption.

## The shelf head during the tour (C-8)

The tour has its own head, on the same paper panel (radius 22, 12 dp from each edge), 66 dp high, at 516 dp from the top.

- **Story bar, full width:** one segment per stop (6), 4 dp high, 3 dp apart, radius 2.
  - Seen segments are in their stop's colour: a run blue `plateB`, a lift ink, night `LAMP`, snow `#2A8FD8`.
  - The current segment is a 28 % tint of its colour and fills from the start edge (right in Hebrew, left in English) over the hold.
  - Coming segments are a 14 % ink track.
  - There is no empty space and no cluster. The ticks mean stops, and so does the counter.
- **One row under it:**
  - the title `חדש העונה` (16/700);
  - on the Kobi side, a quiet chip `צד Kobi` (24 high, ink 7 %);
  - the counter `3 / 6` (14/600, ink2, tabular, isolated left to right) at the end;
  - a 36 dp ink button for play, pause or replay.
- **The cover** shows the bar all in the track colour, with no counter. **The end** shows the bar full and the replay button.
- The lens header plural (`6 חידושים`) is not used in the tour. The cover, the menu tile and the pre-season tile all say 2 runs and 3 lifts.

## The Kobi side pill and the compass (C-7)

- **While the tour plays** (WN11), the `צד Kobi` pill and the compass button are hidden. The tour turns the camera itself, and the head says `צד Kobi`.
- **Paused or manual on the Kobi side** (WN26), the compass and the `צד Kobi` pill float together 10 dp above the head, at its end edge. The compass is 48 dp glass with the red north needle; a tap turns back to the front and pauses the tour. When the tour resumes, both fade out (0.2 s).
- **Outside the tour**, the builder moves the compass off the shelf counter (the known nit) to the same spot above the shelf head.

## Cards: what each says

Rules:
- A word never sits in the number slot.
- The title is never repeated as the caption.
- No filler lines.
- Units are only `ק״מ` and `מ׳`.
- Latin names inside Hebrew are wrapped in bidi isolates (`⁨` and `⁩`, or `<bdi>`).
- The text column is 136 dp. Captions take one line, feet at most two. No ellipsis anywhere, ever.
- The star sits in the card's corner (fit rule 1).
- Nothing announced is called open: the T-bars, the carpet and the lighting carry `בהקמה, לפי MTA`.

| Stop | Panel (52 dp) | Title | Number + unit | Caption (accent) | Foot |
|---|---|---|---|---|---|
| Cover | accent, a white disc with play, `סיור` | חדש העונה | `26/27` | `2 מסלולים · 3 רכבלים` | תאורת לילה ושלג מלאכותי |
| Carpet | the hollow cable shape | מסוע מקורה | `200` מ׳ | בהקמה, לפי MTA | הקו במפה משוער |
| T-bars | both cable shapes | מעליות גרירה | two rows: `600` מ׳ `Tatra`, `800` מ׳ `Snow Park` (26/300) | בהקמה, לפי MTA | הקווים במפה משוערים |
| Tatra 3 | the hollow run shape | Tatra 3 | `3.0` ק״מ | מסלול כחול חדש | הקו במפה משוער |
| Night lighting | night ink `#0F1828`, a moon and lamp dots | תאורת לילה | a facts row: moon `New Goodaura` (16/700) | בהקמה, לפי MTA (`#B07A10`) | none |
| Snow | ice tint, the drawn snow gun | שלג מלאכותי | two rows: `7.5` ק״מ `חדשים`, `75` תותחי שלג | none | על `Soliko` ו-`Kikilo` |
| Kobi 3 | the hollow run shape | Kobi 3 | `3.0` ק״מ | מסלול כחול חדש | הקו במפה משוער |
| End | accent, a white disc with replay, `שוב` | חדש העונה | `26/27` | `2 מסלולים · 3 רכבלים` | תאורת לילה ושלג מלאכותי |

## Text fit, measured with the app's fonts (C-2)

Every card string was measured in Chromium, which shapes text with HarfBuzz as Android does, using the font chain from `GudiFont.kt`:
- Heebo (`app/android/app/src/main/res/font/heebo.ttf`) for Hebrew and Latin;
- Roboto for Cyrillic (the Android system font; `@fontsource/roboto` 5.1.0);
- Noto Sans Georgian (`noto_sans_georgian.ttf`).

Sizes are the card's own (sp = dp at the default font scale). The budgets come from the shipped card: 232 wide, 16 padding each side, the 52 panel and a 12 gap, which leaves a 136 dp text column. Larger system text sizes are not measured.

**Fit rules (the builder implements them; the boards follow them):**
1. The star moves off the title row to the card's top corner over the panel: a 22 dp paper disc with the accent star. The title gets 124 dp after the colour bar.
2. The title is 17 sp when it fits with at least 8 dp to spare, else 14 sp.
3. Where even 14 sp does not fit, the shelf card uses a short title. The full name stays in the run and lift cards and in the screen-reader label:
   - ru `Траволатор` (carpet), `Бугели` (T-bars), `Оснежение` (snowmaking), `Подсветка` (night lighting);
   - ka `ტრავოლატორი` (carpet, 14 sp), `დათოვლვა` (snowmaking), `ახალი სეზონი` (cover).

   New keys: `app.wn_card_carpet`, `app.wn_card_tbars`, `app.wn_card_snow`, `app.wn_card_night`, `app.wn_card_cover`. Each falls back to the full key.
4. The cover's caption may wrap to two lines (Russian `2 трассы · 3 подъёмника` is 146 dp). The cover still fits: 138 of the 144 inner dp.
5. No string is ever drawn with an ellipsis. A builder test lays every key out at 136 dp in the four languages and fails on overflow; this table is its expected result.

**The smallest margin per slot after the rules (dp, worst string):**

| Slot (budget) | he | en | ru | ka |
|---|---|---|---|---|
| Title, 17 or 14 sp (124 after the bar) | 36, `מעליות גרירה` | 10, `New this season` | 22, `Новое в сезоне` at 14 | 10, `ახალი სეზონი` |
| Number 42/300 + unit 13/500 (136) | 22, `26/27` | 22, `26/27` | 22, `26/27` | 22, `26/27` |
| Two-row number 26/300 + unit + name 13/700 (136) | 11, `800 מ׳ Snow Park` | 11, `800 m Snow Park` | 12, `800 м Snow Park` | 15, `800 მ Snow Park` |
| Guns row `75` + unit (136) | 50, `תותחי שלג` | 48, `snow guns` | 31, `снегопушек` | 40, `ზარბაზანი` |
| Caption 12.5/700, one line (136) | 31, `2 מסלולים · 3 רכבלים` | 22, `Being built, per MTA` | 18, `Новая синяя трасса` (the cover caption wraps, rule 4) | 10, `2 ტრასა · 3 საბაგირო` |
| Foot 12/400, up to two lines (272) | 150, `תאורת לילה ושלג מלאכותי` | 120, `Night lighting and snowmaking` | 89, `Ночное освещение и оснежение` | 43, `ღამის განათება და ხელოვნური თოვლი` |
| Facts row 16/700 with icon (136) | 8, `New Goodaura` | 8 | 8 | 8 |
| Panel label 13/700 (48) | 28, `סיור` | 15, `Again` | 10, `Обзор` | 11, `კიდევ` |
| Tour head row, title + side chip + counter + button (338) | 118 | 71 | 34 | 10 |

The shipped card (17 sp, star in the title row) would have cut a title in all four languages, not only the units Pini saw (before the rules: en `Before you travel`, ru `Крытый траволатор`, `Бугельные подъёмники`, `Искусственный снег`, ka `დახურული ტრავოლატორი`, `ხელოვნური თოვლი`, and others). The scripts ran in the session's scratch space; the numbers above are the record.

## Removed from the tour (Pini, 14.12.2026: mark only what is certainly new)

Sources and verdicts: `NEW-THIS-SEASON-CHECK.md`.
- Kobi 2 was on the 2025/26 MTA map.
- New Goodaura 3 is not proven new.
- Nothing in "Before you go" is new: the opening is every year, the day price is disputed, the cameras are not new, and the Premium Skipass is for season-pass holders only.
- The insurance had already been removed (amount, and mandatory since 1.1.2026).

**Data (`site/data/`):**
- `whats-new.json`:
  - remove the items `kobi-2`, `new-goodaura-3` and `before-you-go` (with `opening`, `insuranceGel`, `fastTrack`, `cams`);
  - the `night` item gets `refs: ["New Goodaura"]` and no `routes` (today `refs: ["Pirveli"]`, `routes: ["new-goodaura-3"]`);
  - the `snow` item drops `new-goodaura-3` from `routes`.
- `new-routes.json`: remove the `kobi-2` and `new-goodaura-3` routes. They stay in `missing[]` of `runs-and-lifts.json` only if the data gate needs them, never drawn. The approximate routes cover only the six items.
- The data gate (`tools/check-map-data.py`, its baseline and fixtures) must follow: only the six announced items may carry an approximate line.

**Strings (`i18n/strings.json`), the builder removes them and their uses:**
- `app.wn_before`, `app.wn_before_cap` (round 5 proposal), `app.wn_b_opening_label`, `app.wn_b_opening_sub`, `app.wn_b_price_label`, `app.wn_b_price_sub`, `app.wn_b_ins_label`, `app.wn_b_ins_sub`, `app.wn_b_ft_label`, `app.wn_b_ft_sub`;
- `app.wn_tile_opening`, `app.wn_tile_by_mta`, `app.wn_tile_day`, `app.wn_tile_insurance`, `app.wn_tile_mandatory`, `app.wn_tile_fast`;
- `app.wn_insurance`, `app.wn_opening`, `app.wn_day_price`, `app.wn_fast_track` (its use on the before-you-go card), `app.wn_cams` (its use there);
- `app.wn_now_on_map`, `app.wn_new_on_map` (round 5 proposal), `app.wn_lit_count`, `app.wn_lit_night`, `app.wn_two_names` (round 5 proposals for the old night card).

The cameras keep their own entry (the useful places and cameras design); only their place in "Before you go" goes. `app.wn_cams_title` stays.

**Code, both platforms:**
- the before-you-go card and sheet (Android `WnCards.kt` and the before card, iPhone `WhatsNew/`), its menu or tile entries, its QA scenes (`wn:before`) and tests;
- the night card's count and its Pirveli light;
- any reader field or model for the removed items;
- the Kobi 2 and New Goodaura 3 approximate lines, cards and marks.

## Strings

`he` and `en` are from the boards; `ru` and `ka` are proposals for the content check.

Existing keys still used: `app.wn_title`, `app.wn_new_blue`, `app.wn_snow`, `app.wn_tbars`, `app.wn_carpet`, `app.wn_sum_runs` and `app.wn_sum_lifts` (joined with ` · `), `app.shelf_km_cap`, `app.shelf_m_cap`. `app.wn_night` changes its text to "night lighting" (below).

| Key | he | en | ru | ka |
|---|---|---|---|---|
| `app.wn_night` (new text) | תאורת לילה | Night lighting | Ночное освещение | ღამის განათება |
| `app.wn_building` | בהקמה, לפי MTA | Being built, per MTA | Строится, по MTA | შენდება, MTA |
| `app.wn_tour_play` | סיור | Tour | Обзор | ტური |
| `app.wn_tour_pause` | השהיה | Pause | Пауза | პაუზა |
| `app.wn_tour_again` | שוב | Again | Снова | კიდევ |
| `app.wn_tour_pos` | {n} / {total} | {n} / {total} | {n} / {total} | {n} / {total} |
| `app.wn_tour_side` | צד {side} | {side} side | Сторона {side} | {side}-ის მხარე |
| `app.wn_cover_foot` | תאורת לילה ושלג מלאכותי | Night lighting and snowmaking | Ночное освещение и оснежение | ღამის განათება და ხელოვნური თოვლი |
| `app.wn_line_approx` | הקו במפה משוער | Approximate line | Примерная линия | მიახლოებითი ხაზი |
| `app.wn_lines_approx` | הקווים במפה משוערים | Approximate lines | Примерные линии | მიახლოებითი ხაზები |
| `app.wn_snow_where` | על {a} ו-{b} | On {a} and {b} | На {a} и {b} | {a} და {b} |
| `app.wn_snow_new_w` | חדשים | new | новых | ახალი |
| `app.wn_guns_unit` (plural; never with "new") | תותח שלג / תותחי שלג | snow gun / snow guns | снегопушка / снегопушки / снегопушек | ზარბაზანი |
| `app.wn_card_carpet` | (falls back) | (falls back) | Траволатор | ტრავოლატორი |
| `app.wn_card_tbars` | (falls back) | (falls back) | Бугели | (falls back) |
| `app.wn_card_snow` | (falls back) | (falls back) | Оснежение | დათოვლვა |
| `app.wn_card_night` | (falls back) | (falls back) | Подсветка | (falls back) |
| `app.wn_card_cover` | (falls back) | (falls back) | (falls back) | ახალი სეზონი |

**Keys that leave the shelf cards** (the builder checks other uses):
- `app.wn_lift_later`, `app.wn_hours_tbd`, `app.wn_per_mta_approx`, `app.wn_at_opening`, `app.wn_m_mta`, `app.wn_lit`, `app.wn_beginners` (round 5 proposal, now unused);
- `app.wn_snow_new` (it repeated, and it claimed new guns);
- the lens header plural `app.wn_count`;
- the lift card's `app.wn_lift_ride_title` and `app.wn_lift_ride_sub`, which become `בהקמה` and `לפי MTA, הסיום מתוכנן לדצמבר` (WN18).

## Cost for builders

These are estimates for Opus, one builder per platform, both on top of the C-1 to C-4 batch.
- **B, the floor** (order, card rewrite, draw-in, star pop, count, night veil and lamps, snow rise and glint, cover and end, the removals above): about 1 day each on Android and iPhone.
- **A, recommended: B plus autoplay** (timer, story-bar fill, pause on touch, manual mode, chips hidden while playing, reduced motion and screen readers): about 0.5 day more each.
- **Performance:** the draw-in is a path trim on paths the layer already builds (Compose `PathMeasure.getSegment`, SwiftUI `.trim`). Nothing allocates per frame, and nothing runs while paused or closed.

**If the budget is tight, cut in this order:**
1. The snow glint.
2. The night veil.
3. The count-up.
4. Autoplay.

Never cut the draw-in, the order, the card texts, or the removals.

## Not verified

- Nothing ran in the app.
- The boards were rendered in Chromium from the shipped kit (`wn3_boards.py`, checked in round 3 against `ios.yml` run 49150724715). They were compared by eye with the Android QA shots of `claude/android-integration` (artifacts 16749893032, 16750818392).
- The night board uses the real night picture; the build is a veil.
- The Kobi stop uses the round 4 Kobi picture geometry only.
- Card text widths were measured with the app's fonts in Chromium, not on a phone. Larger system text sizes are not covered.

## Coverage of Pini's ledger (C-1 to C-10)

One line per row of `docs/handoff/2026-12-14-new-cards-feedback/LEDGER.md` (read on `main`, 14.12.2026 17:10Z).

| Row | What Pini saw | Solved by | Where |
|---|---|---|---|
| C-1 | The camera does not centre on the new lifts and the carpet; the picture stays on the Kobi side | **Builder fix, not design:** wait for the face turn instead of the fixed 650 ms, drop a stale retry, hand over to the live model when the points are not on the front. The played tour removes the trigger: Kobi 3 is the last stop, with one turn back at the end (WN25). | WN4, WN25; "Order of the stops" |
| C-2 | Lift cards: the title repeated as the caption, the unit cut, filler, `800 · 600` with no unit | The title is never the caption, units only `מ׳` and `ק״מ`, filler removed; T-bars as two rows; every string measured with the app's fonts in four languages and the fit rules applied ("Text fit"). | WN4, WN23, WN24 |
| C-3 | Night card unclear, `2` with no noun, empty panel, filler, nothing lit on the map | Now `תאורת לילה`, with only the new New Goodaura lighting: a moon panel with lamp dots, a facts row `New Goodaura`, `בהקמה, לפי MTA`; no count, no hours, no Pirveli. On the map the real New Goodaura lift and slope light up under the night veil. | WN5, WN23 |
| C-4 | `בפתיח` cut in the number slot; unclear description; `6 חידושים` against `8 מתוך 8` | No word in the number slot; approximate cards say `הקו במפה משוער`; New Goodaura 3 is out (not proven new); the counter counts stops (`3 / 6`). | WN23, the head on every stop board |
| C-5 | The whole tour is not exciting | The tour draws the mountain: the line draws, the star lands, the number counts, autoplay with the story bar, night and snow treatments, the cover and the end. | WN3, WN21, WN22, WN25 |
| C-6 | Snow: what is new is not clear | Snow rises from below on the four runs, a frost glint, a drawn snow gun popping in, `7.5 ק״מ חדשים` and `75 תותחי שלג` (guns never new). A real photo only if Pini supplies one he owns. | WN6, WN23 |
| C-7 | The Kobi pill and the compass sit inside the shelf header | Hidden while the tour plays; floating above the head when paused; outside the tour, the compass moves above the shelf head (builder). | WN11, WN26 |
| C-8 | The shelf header looks bad | A full-width story bar, one segment per stop, over one row: title, side chip, counter, button. | Every stop board, WN21 |
| C-9 | "Before you go" and the entry insurance | The insurance is removed, then the whole card and the WN7 sheet leave the tour (C-10). | "Removed from the tour" |
| C-10 | Only what is new this season (the Premium Skipass asked) | The tour is the six MTA-announced items. Kobi 2, New Goodaura 3, "Before you go" (Premium Skipass, price, opening, cameras) and Pirveli are gone. The T-bars, carpet and lighting say `בהקמה, לפי MTA`, never open. | Every board; "Removed from the tour" |

Not design (builder only): C-1's camera wait and retry; the text-fit test that keeps the measured margins.
