# Handoff: "New this season", round 5: the tour draws the mountain (D4, 14.12.2026)

This round is design only. Nothing is built, deployed or posted. The boards are on the canvas https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2, page `new`. Brief: `docs/handoff/2026-12-14-new-this-season-tour/BRIEF.md`. Pini's feedback: `docs/handoff/2026-12-14-new-cards-feedback/LEDGER.md` (C-1 to C-5). Generator: `design/redesign/tools/wn5_boards.py`, which reuses the round 4 kit in `wn3_boards.py`. Nothing starts until Pini approves on the canvas (rule 7).

## The idea

The first chair of the season. Each stop of the tour draws its new thing onto the mountain while you watch:

1. The camera arrives.
2. The line draws itself.
3. The star lands on it.
4. The card's number counts up.

The tour plays by itself, stop after stop, in the order you meet things on the mountain. What exists today is a list of cards over lines that are already drawn; that is what made it flat (C-5).

The approved round 4 looks stay unchanged: the hollow line, the hollow cable with towers, the star on the line, the shelf, the cards, the run card and the before-you-go sheet.

## Boards (page `new`)

| Board | What |
|---|---|
| WN00 | Summary and four questions for Pini |
| WN3 | Cover: the whole front above the shelf, every new line drawing in a cascade, the cover card with the play panel |
| WN21 | One stop, frame by frame (Tatra 3), with the timeline |
| WN4 | Stop 2: the T-bars draw bottom to top, two stars |
| WN5 | Stop 5: night, with the lit runs lighting one after another |
| WN6 | Stop 6: snow rises from below on the snowmaking runs; a drawn snow gun pops in on the card and sprays (C-6) |
| WN11 | Stop 7: one turn to the Kobi side, Kobi 3 draws; no pill, no compass while playing (C-7) |
| WN26 | Kobi side, paused: the compass and the side pill float above the head (C-7) |
| WN22 | End: back on the whole front, all lines lit, the before-you-go card, replay |
| WN23, WN24 | Every card of the tour at real size, in Hebrew and English (star in the card corner, the fit rules) |
| WN25 | The order of the stops on the mountain |
| WN17 | One stop in English |

WN7 is redrawn without the insurance (see "Insurance removed"). Unchanged (approved): WN1, WN2, WN8 to WN10, WN12 to WN16, WN18 to WN20. The boards animate in a 6 s loop (CSS only) and hold still under reduced motion.

## Order of the stops (mountain order, not data order)

| # | Stop | Item id | Camera (existing Stage calls only) |
|---|---|---|---|
| 0 | Cover | none | `framePoints` (all front new points: Tatra 3, New Goodaura 3, Tatra T-bar, carpet) |
| 1 | Covered carpet | `carpet` | `framePoints` (route points) |
| 2 | T-bars | `tbars` | `framePoints` (Tatra T-bar points plus the old Snow Park chair line) |
| 3 | Tatra 3 | `tatra-3` | `framePoints` |
| 4 | New Goodaura 3 | `new-goodaura-3` | `framePoints` |
| 5 | Night | `night` | `showKeys(refs)` plus the route points (needs C-1's turn fix only if the user came from Kobi) |
| 6 | Snowmaking | `snow` | `showKeys(refs)` |
| 7 | Kobi 3 | `kobi-3` | `showRun(KOBI_RUN)` (turns to the Kobi face), then the layer draws |
| 8 | Kobi 2 | `kobi-2` | same face, `framePoints` on the Kobi stage |
| 9 | Before you go, the end | `before-you-go` | `backToFront`, then `framePoints` of all front points (the only turn back, after the last stop) |

- **Why this order:** the camera turns to the Kobi face once, and back once at the very end. The C-1 trigger (Kobi 3, then a fast swipe to a front item while the turn is still running) cannot happen in the played tour. The builder still fixes C-1 itself (wait for the turn, no fixed 650 ms) for manual swipes.
- **The shelf order** is this list. It is built by `WnRules.lensKeys` for `WnLens.NEW`, which is a new order table in `WnRules` (Android) and `GudiDomain/WhatsNew` (iPhone). The data file does not change.
- **No new Stage call.** The draw-in, the star, the night veil, the lamps and the frost are drawn by the shell layer (`WnRouteLayer` and its iPhone twin) through `toScreen`, as the round 4 marks are.

## One stop: motion

| Phase | Starts | Duration | Easing | What |
|---|---|---|---|---|
| Camera | 0 | the stage's own move (about 0.8 s) | the stage's | Wait for the stage's settle (the C-1 fix), never a fixed delay |
| Line | settle | 0.9 s | `cubic-bezier(.22,.61,.36,1)` | A run draws from its start (top) to its end. A lift's cable draws from the bottom station up, then its towers and stations fade in (0.25 s). The trim is applied to all three strokes of the hollow look (casing, colour, core) together. |
| Count | settle | 0.6 s | linear steps | The card's number counts from 0 to its value, a decimal in 0.1 steps, metres in round steps. It is skipped for a stop with no number. |
| Star | settle + 0.9 s | 0.22 s | `cubic-bezier(.34,1.56,.64,1)` (scale 0 to 1, a small overshoot) | The round 4 capsule mark. Light haptic tick 0.3. Two items (the T-bars): the second star lands 0.12 s later. |
| Hold | settle + 1.12 s | 3.2 s | linear | The selected strip tick fills from the bottom with the stop's colour |
| Advance | end of hold | the shelf's own scroll (0.45 s) | the shelf's | The next card comes to the middle, and the next camera move starts |

A full tour is nine stops of about 5 s each, plus the camera moves: about 55 s.

**Cover (stop 0):** the lens opens on the cover card with the camera on the whole front. The new lines draw in a cascade, 0.12 s apart (Tatra 3, New Goodaura 3, Tatra T-bar, carpet), with the same 0.9 s draw; the stars pop in the same order (far-view disc). The tour waits for play, either on the cover card's panel or on the head button. Opened from the discovery card's "סיור על ההר" (WN2), it plays at once.

**Night (stop 5):** after the camera settles, a night veil fades in over the stage under the WN layer (0.9 s, ease-in-out; the night `veil` token `rgba(6,11,22,.58)`). Then Pirveli lights (lamp halo, warm core, lamp dots, the approved WN5 look; 0.5 s fade), and New Goodaura 3 lights 0.9 s later. The veil fades out when the stop is left. The board shows the app's real night picture. The cheap build is the veil over the current light; the real night light would need a new Stage call, which needs the architect, so it is not proposed for this week.

**Snow (stop 6, C-6):** Pini could not see what is new about the snowmaking. Now the stop shows it twice: on the map, where it exists, and on the card.

- **On the map:** the camera frames the four snowmaking runs (`Soliko 1`, `Soliko 2`, `Kikilo 1`, `Kikilo 2`) and New Goodaura 3, which are all on the front. That needs C-1's turn fix if the user came from Kobi; in the played order they don't.
  - Snow rises from below on each run: an ice band (15 dp, blur 2.5, day `#D8F1FF`, night `ICE`) is trimmed from the run's end (bottom) up to its start, over 1.7 s with ease-out, the runs 0.15 s apart and New Goodaura 3 last.
  - After that, a soft white glint (9 dp, blur 1.6, two glints per line) runs down each line every 2.8 s, linear, while the stop is open. It is never a dash pattern: dashes are the app's closed-run look.
- **On the card:**
  - The panel is a drawn fan snow gun (tripod, barrel at 38°, in the app's 2.2 stroke, `#2A8FD8`). It pops in with scale 0 to 1 and the overshoot easing (0.5 s, at the start of the stop), then shoots a spray of 16 small dots out of the barrel in a loop (1.4 s each, staggered).
  - The number slot holds two rows: `7.5` ק״מ `חדשים` and `75` `תותחי שלג`. Both count up.
  - Only the 7.5 km is called new. MTA's page (mta.ski/en/news/supersnow-guns-in-gudauri, 10.11.2026) says 75 guns are being made for Gudauri, not whether they are new this season or the whole fleet. So the guns are never called new, in any language or anywhere in the tour, and the card does not present them as the new thing. MTA says 7.5 km more snowmaking this season and 12.5 km in total.
  - The foot `על Soliko ו-Kikilo` stays only because our data note names those runs (MTA's news of 9.12).
  - The foot is `על Soliko ו-Kikilo`. There is no caption, so the old "same words twice" is gone.
- **Photo:** none in the repo, and none may be stored from the web. The drawn gun is the recommendation (no rights question, same language as the app). If Pini wants a real photo instead, it must be one he owns or has written rights to: a portrait (at least 3:4, 600 px wide) of the new gun shooting snow, which would replace the drawn panel. Its spot is the 52 dp panel, so it would also need the card's panel widened to 72 dp for that card only.

**End (stop 9):** the camera goes back to the whole front with every new line drawn (rest widths), every star shown (far view, round 4 merge rule) and the before-you-go card in the middle. The head button becomes replay ("שוב", which restarts from stop 1). A tap on the card opens the approved before-you-go sheet (WN7).

## States and rules

- **Playing:** the head shows `חדש העונה`, the counter `3 / 9` and a 36 dp ink pause button. The chip row is hidden while the lens plays (it comes back on pause), so the mountain gains 56 dp.
- **Paused:** any touch on the mountain or the shelf pauses, and the button shows play. The current stop stays drawn.
- **Manual:** a swipe on the shelf pauses autoplay. Each card that comes to the middle draws its line in 0.5 s (same easing), with no count and no hold fill. Play resumes from the current card.
- **Leaving the lens, opening a card, or the app going to the background** stops the tour. Coming back shows the cover again.
- **Reduced motion, TalkBack, VoiceOver:** no autoplay. Lines are drawn whole, stars are shown, numbers are shown final, and there is no glint and no veil fade (the veil appears at once). Each card is announced as today (title, number with unit, caption).
## The shelf head during the tour (C-8)

Pini said the header "does not look good". The capsule ticks sat in a small cluster in the middle with empty space on both sides, and the 8 ticks did not match the "6 חידושים" title. The tour now has its own head, on the same paper panel (radius 22, 12 dp from each edge), 66 dp high, at 516 dp from the top (the chips are hidden while the tour plays, so the cards keep their place):

- **Story bar, full width:** one segment per stop (9), 4 dp high, 3 dp apart, radius 2.
  - Seen segments are in their stop's colour: a run blue `plateB`, a lift ink, night `LAMP`, snow `#2A8FD8`, the end the accent.
  - The current segment is a 28 % tint of its colour and fills from the start edge (right in Hebrew, left in English) over the hold.
  - Coming segments are a 14 % ink track.
  - There is no empty space and no cluster. The ticks mean stops, and so does the counter.
- **One row under it:**
  - the title `חדש העונה` (16/700);
  - on the Kobi side, a quiet chip `צד Kobi` (24 high, ink 7 %);
  - the counter `3 / 9` (14/600, ink2, tabular, isolated left to right) at the end;
  - a 36 dp ink play, pause or replay button.
- **The cover** shows the bar all in the track colour, with no counter. **The end** shows the bar full and the replay button.
- The lens header plural (`6 חידושים`) is not used in the tour. The menu and season tiles keep their own count (question 4 on WN00).

## The Kobi side pill and the compass (C-7)

- **While the tour plays** (WN11), the `צד Kobi` pill and the compass button are hidden. The tour turns the camera itself (out to Kobi at stop 7, back at stop 9), and the head says `צד Kobi`. Nothing sits over the head.
- **Paused or manual on the Kobi side** (WN26): the compass (48 glass, the red north needle; a tap turns back to the front and pauses the tour) and the `צד Kobi` pill float together 10 dp above the head, at its end edge. They are never inside it. When the tour resumes they fade out (0.2 s).
- **Outside the tour** (other lenses, the run card) nothing changes from the shipped placement, except that the builder moves the compass off the shelf counter (the known nit) to the same spot above the shelf head.

## Cards: what each says (C-2 to C-4 cannot happen)

Rules:
- A word never sits in the number slot.
- The title is never repeated as the caption.
- No filler lines: `השעות יפורסמו`, `זמן עלייה ותחנות · יהיו זמינים בפתיחת העונה`, `הפרופיל יהיה זמין` and `לפי MTA` on the shelf card are all gone. MTA as the source stays on the run card and the approximate sheet.
- Units are only `ק״מ` and `מ׳`, so they always fit.
- Latin names inside Hebrew are wrapped in bidi isolates (`⁨` and `⁩`, or `<bdi>`).
- The text column is 136 dp. The caption fits on one line in every language, and the foot may take two lines. No ellipsis anywhere, ever.

| Stop | Panel (52 dp) | Title | Number + unit | Caption (accent) | Foot |
|---|---|---|---|---|---|
| Cover | accent, a white disc with play, `סיור` | חדש העונה | `26/27` | `4 מסלולים · 3 רכבלים` | גלישת לילה ושלג מלאכותי |
| Carpet | the hollow cable shape | מסוע מקורה | `200` מ׳ | באזור המתחילים | הקו במפה משוער |
| T-bars | both cable shapes | מעליות גרירה | two rows: `600` מ׳ `Tatra`, `800` מ׳ `Snow Park` (26/300) | none | הקווים במפה משוערים |
| Tatra 3 | the hollow run shape | Tatra 3 | `3.0` ק״מ | מסלול כחול חדש | הקו במפה משוער |
| New Goodaura 3 | the hollow run shape | New Goodaura 3 (14 sp) | a facts column: moon `מואר`, snow gun `שלג מלאכותי` (16/700). MTA gives no length. | מסלול כחול חדש | הקו במפה משוער |
| Night | night ink `#0F1828`, a moon and lamp dots on a little line | גלישת לילה | `2` מסלולים | מוארים בלילה (`#B07A10`) | `Pirveli` ו-`New Goodaura 3` |
| Snow | ice tint, the drawn snow gun popping in and spraying | שלג מלאכותי | two rows: `7.5` ק״מ `חדשים` (accent `#1F7FC4`), `75` תותחי שלג (26/300; never "new") | none | על `Soliko` ו-`Kikilo` |
| Kobi 3 | the hollow run shape | Kobi 3 | `3.0` ק״מ | מסלול כחול חדש | הקו במפה משוער |
| Kobi 2 | the hollow run shape | Kobi 2 | `2.3` ק״מ | מסלול כחול, חדש במפה | הקו במפה משוער |
| Before you go | accent tint, the lift icon (gondola) | לפני שנוסעים (no star) | `20` and the short month (from the date formatter) | הרכבלים עולים | Fast Track בסקיפס פרימיום (`app.wn_fast_track`, an existing key) |

- **Run count:** the cover says 4 runs because the tour shows four. The menu and pre-season tiles say 2 today (`wn_sum_runs` counts announced runs). Question 4 on WN00 asks Pini to make the tiles count the same 4. Until he answers, the tiles stay as approved.

## Text fit, measured with the app's fonts (C-2)

Every card string was measured in Chromium, which shapes text with HarfBuzz as Android does, using the font chain from `GudiFont.kt`:
- Heebo from `app/android/app/src/main/res/font/heebo.ttf` for Hebrew and Latin;
- Roboto for Cyrillic (the Android system font; `@fontsource/roboto` 5.1.0, the same family; not packed in the app);
- Noto Sans Georgian from `noto_sans_georgian.ttf`.

Sizes are the card's own (sp = dp at the default font scale). The budgets come from the shipped card: 232 wide, 16 padding each side, the 52 panel and a 12 gap, which leaves a 136 dp text column. The margin is the space left over in the worst string of each slot. Larger system text is not measured.

**The fit rules this gives (the builder implements them; the boards follow them):**
1. **The star moves off the title row** to the card's top corner over the panel: a 22 dp paper disc with the accent star (WN23). The title then gets 124 dp after the colour bar.
2. **The title is 17 sp when it fits with at least 8 dp to spare, else 14 sp.** At 17 sp, `New Goodaura 3` leaves only 1 dp, so it is 14 sp in every language.
3. **Short card titles, only for the shelf card**, where even 14 sp does not fit. The full name stays in the run and lift cards and in the screen-reader label:
   - ru `Траволатор` for the carpet;
   - ru `Бугели` for the T-bars;
   - ru `Оснежение` for snowmaking;
   - ka `ტრავოლატორი` for the carpet (14 sp);
   - ka `დათოვლვა` for snowmaking, also the New Goodaura 3 fact;
   - ka `ახალი სეზონი` for the cover.

   New keys: `app.wn_card_carpet`, `app.wn_card_tbars`, `app.wn_card_snow`, `app.wn_card_cover`. Each falls back to the full key where a language does not set it.
4. **The cover's caption may wrap to two lines** (Russian `4 трассы · 3 подъёмника` is 146 dp). The cover's height still fits: 20 + 6 + 42 + 6 + 32 + 32 = 138 of the 144 inner dp.
5. **No string anywhere is drawn with an ellipsis.** A builder test lays every key out at 136 dp in the four languages and fails on overflow; this table is its expected result.

**The smallest margin per slot after the rules (dp, worst string):**

| Slot (budget) | he | en | ru | ka |
|---|---|---|---|---|
| Title, 17 or 14 sp (124 after the bar) | 23, `New Goodaura 3` at 14 | 10, `New this season` at 17 | 16, `Перед поездкой` at 14 | 10, `ახალი სეზონი` at 17 |
| Number 42/300 + unit 13/500 (136) | 22, `26/27` | 22, `26/27` | 22, `26/27` | 22, `26/27` |
| Two-row number 26/300 + unit + name 13/700 (136) | 11, `800 מ׳ Snow Park` | 11, `800 m Snow Park` | 12, `800 м Snow Park` | 15, `800 მ Snow Park` |
| Guns row `75` + unit (136) | 50, `תותחי שלג` | 48, `snow guns` | 31, `снегопушек` | 40, `ზარბაზანი` |
| Caption 12.5/700, one line (136) | 22, `מסלול כחול, חדש במפה` | 50, `New on the map` | 18, `Новая синяя трасса` (the cover's caption wraps, rule 4) | 10, `4 ტრასა · 3 საბაგირო` |
| Foot 12/400, up to two lines (272) | 144, `Fast Track בסקיפס פרימיום` | 93, `Fast Track with the Premium Skipass` | 107, `Ночное катание и оснежение` | 50, `ღამის სრიალი და ხელოვნური თოვლი` |
| Facts 16/700 with icon (136) | 31, `שלג מלאכותי` | 23, `Snowmaking` | 26, `Оснежение` | 24, `დათოვლვა` |
| Cover panel label 13/700 (48) | 28, `סיור` | 21, `Tour` | 10, `Обзор` | 16, `ტური` |
| Tour head row, title + side chip + counter + button (338) | 118 | 71 | 34 | 10 |

Before the rules, the measured overflows were:
- en `Before you travel`;
- ru `Новое в сезоне`, `Ночное катание`, `Перед поездкой`, `Крытый траволатор`, `Бугельные подъёмники`, `Искусственный снег`;
- ka `ახალი ამ სეზონში`, `ღამის სრიალი`, `მგზავრობამდე`, `დახურული ტრავოლატორი`, `ხელოვნური თოვლი`;
- `New Goodaura 3` in every language.

So the shipped card (17 sp with the star in the row) would have cut a title in all four languages, not only the units Pini saw. The scripts and raw results are not kept in the repo (they ran in the session's scratch space); the numbers above are the record.

## Insurance removed (Pini, 14.12.2026)

Pini: remove the entry insurance. We never show an amount, and it has been mandatory since 1.1.2026, so it is not new this season.

**On the boards now:**
- **The before-you-go shelf card** (WN22, WN23, WN24) keeps the opening date (`20` with the short month, `הרכבלים עולים`). The shield becomes the lift icon. The foot is the existing `app.wn_fast_track`; it fits in all four languages, at most two lines (he 144 dp to spare, en 93, ru 125, ka 115).
- **The WN7 sheet** keeps the approved 2 by 2 look with four facts our files state:
  - the opening `20.12` (MTA);
  - the day pass `120 ₾`, adult (`site/data/prices.json`, pass `d1`);
  - Fast Track with the Premium Skipass (MTA);
  - MTA's 4 live cameras as the fourth tile. Its tap opens the cameras, as the old row did, and the separate row is gone.
- No other board showed the insurance (checked: no board on page `new` contains it).

**What the builders delete (both platforms):**
- strings `app.wn_insurance`, `app.wn_tile_insurance`, `app.wn_tile_mandatory`, `app.wn_b_ins_label`, `app.wn_b_ins_sub` from `i18n/strings.json` and their uses, plus the round 5 proposal `app.wn_before_foot` (never added; the foot is `app.wn_fast_track`);
- the field `insuranceGel` in `site/data/whats-new.json` (the `before-you-go` item) and its reader, model field and tests;
- the insurance tile in the before-you-go card on Android and iPhone, and the shield on its shelf card.

## Strings

`he` and `en` are from the boards. `ru` and `ka` are proposals for the content check.

The existing keys still used are `app.wn_title`, `app.wn_new_blue`, `app.wn_night`, `app.wn_snow`, `app.wn_tbars`, `app.wn_carpet`, `app.wn_before`, `app.wn_sum_runs`, `app.wn_sum_lifts` (joined with ` · `), `app.shelf_km_cap` and `app.shelf_m_cap`.

| New key | he | en | ru | ka |
|---|---|---|---|---|
| `app.wn_tour_play` | סיור | Tour | Обзор | ტური |
| `app.wn_tour_pause` | השהיה | Pause | Пауза | პაუზა |
| `app.wn_tour_again` | שוב | Again | Ещё раз | თავიდან |
| `app.wn_tour_pos` | {n} / {total} | {n} / {total} | {n} / {total} | {n} / {total} |
| `app.wn_cover_foot` | גלישת לילה ושלג מלאכותי | Night skiing and snowmaking | Ночное катание и оснежение | ღამის სრიალი და ხელოვნური თოვლი |
| `app.wn_line_approx` | הקו במפה משוער | Approximate line | Примерная линия | მიახლოებითი ხაზი |
| `app.wn_lines_approx` | הקווים במפה משוערים | Approximate lines | Примерные линии | მიახლოებითი ხაზები |
| `app.wn_new_on_map` | מסלול כחול, חדש במפה | New on the map | Новая на карте | ახალი რუკაზე |
| `app.wn_beginners` | באזור המתחילים | Beginner area | Зона для новичков | დამწყებთა ზონა |
| `app.wn_fact_lit` | מואר | Lit | Освещена | განათებული |
| `app.wn_fact_snow` | שלג מלאכותי | Snowmaking | Оснежение | დათოვლვა |
| `app.wn_runs_unit` (plural) | מסלול / מסלולים | run / runs | трасса / трассы / трасс | ტრასა |
| `app.wn_lit_night` | מוארים בלילה | Lit at night | С подсветкой | ღამით განათებული |
| `app.wn_two_names` | {a} ו-{b} | {a} and {b} | {a} и {b} | {a} და {b} |
| `app.wn_snow_where` | על {a} ו-{b} | On {a} and {b} | На {a} и {b} | {a} და {b} |
| `app.wn_snow_new_w` | חדשים | new | новых | ახალი |
| `app.wn_guns_unit` (plural; never with "new") | תותח שלג / תותחי שלג | snow gun / snow guns | снегопушка / снегопушки / снегопушек | ზარბაზანი (the card title says snowmaking; `თოვლის ზარბაზანი` overflows by 18 dp) |
| `app.wn_card_carpet` | (falls back) | (falls back) | Траволатор | ტრავოლატორი |
| `app.wn_card_tbars` | (falls back) | (falls back) | Бугели | (falls back) |
| `app.wn_card_snow` | (falls back) | (falls back) | Оснежение | დათოვლვა |
| `app.wn_card_cover` | (falls back) | (falls back) | (falls back) | ახალი სეზონი |
| `app.wn_tour_side` | צד {side} | {side} side | Сторона {side} | {side}-ის მხარე |
| `app.wn_before_cap` | הרכבלים עולים | Lifts open | Старт сезона | სეზონის გახსნა |
| (the before-you-go foot reuses `app.wn_fast_track`: Fast Track בסקיפס פרימיום, Fast Track with the Premium Skipass, Fast Track с Premium Skipass, Fast Track Premium Skipass-ით) | | | | |

Keys that leave the shelf cards (they stay only where they are still used elsewhere, the builder checks):

- `app.wn_lift_later`
- `app.wn_hours_tbd`
- `app.wn_per_mta_approx`
- `app.wn_at_opening`
- `app.wn_m_mta`
- `app.wn_lit`
- `app.wn_snow_new` (`תותחי שלג חדשים העונה`: it repeated, and it claimed new guns that MTA does not claim)
- the lens header plural `app.wn_count`

The names in `{a}` and `{b}` come from the data (`refs` and route names), each wrapped in bidi isolates.

## Cost for builders

These are estimates, Opus, one builder per platform. Both rest on the C-1 to C-4 batch: the camera wait for the turn, and the card text fixes, which this spec replaces.

- **B, the floor** (order, card rewrite, draw-in, star pop, count, night veil and lamps, snow glint, cover and end): about 1 day each on Android and iPhone.
- **A, recommended, B plus autoplay** (timer, hold fill on the tick, pause on touch, manual mode, chips hidden while playing, the reduced-motion and screen-reader rules): about 0.5 day more each.
- **Performance:** the draw-in is a path trim on paths the layer already builds (Compose `PathMeasure.getSegment`, SwiftUI `.trim`). The glint is one dash per line. Nothing allocates per frame, and nothing runs when the tour is paused or the lens is closed.

**If the budget is tight, cut in this order:**
1. The snow glint (keep the static haze).
2. The night veil (keep the lamps).
3. The count-up (show the final number).
4. Autoplay (manual, still drawing).

Never cut the draw-in, the order, or the card texts.

## Not verified

- Nothing ran in the app.
- The boards were rendered in Chromium (Playwright) from the shipped kit (`wn3_boards.py`, checked in round 3 against `ios.yml` run 49150724715). They were compared by eye with the Android QA shots of `claude/android-integration` (artifact 16749893032: `54-redesign-wn-shelf-new`, `55-...-kobi3`, `56-...-night`; 16750818392: `54-redesign-wn-discover`).
- The kit's top pill is the pre-season one. The QA shots show the lifts-open pill, because QA pins a status.
- The night board uses the real night picture, while the build is a veil (above).
- The Kobi stop uses the round 4 Kobi picture geometry only (the Kobi picture is not in the local preview).
- Card text widths were measured with the app's font files in Chromium (see "Text fit"), not on a phone; larger system text sizes are not covered.

## Coverage of Pini's ledger (C-1 to C-8)

One line per row of `docs/handoff/2026-12-14-new-cards-feedback/LEDGER.md` (read on `main`, 14.12.2026 15:25Z).

| Row | What Pini saw | Solved by | Where |
|---|---|---|---|
| C-1 | The camera does not centre on the new lifts (and the carpet); the picture stays on the Kobi side | **Builder fix, not design:** wait for the face turn instead of the fixed 650 ms, drop a stale retry, hand over to the live model when the points are not on the front (ledger notes). The design removes the trigger in the played tour: mountain order turns to Kobi once and back once (WN25). The lifts stop frames the Tatra T-bar line plus the old Snow Park chair line (WN4). | WN4, WN25; "Order of the stops" |
| C-2 | Lift cards: the title repeated as the caption, the unit cut (`מ׳, לפי`), the filler foot, `800 · 600` with no unit | Card rules: the title is never the caption, units only `מ׳` and `ק״מ`, filler keys removed. The T-bars card is two rows `600 מ׳ Tatra` and `800 מ׳ Snow Park`; the carpet card is `200 מ׳`, `באזור המתחילים`, `הקו במפה משוער`. Every card string was measured with the app's fonts in he, en, ru, ka ("Text fit"): the star moves to the card corner, titles step to 14 sp, short ru/ka card titles; every slot now has a positive margin, and a builder test keeps it. | WN4, WN23, WN24; "Cards" |
| C-3 | Night card: not clear what it is, the `2` has no noun, the panel is empty, `השעות יפורסמו` is filler, nothing lit on the map | `2 מסלולים` with the noun, caption `מוארים בלילה`, foot naming the two runs, a night ink panel with a moon and lamp dots, the filler gone. On the map: the night veil, then Pirveli and New Goodaura 3 light one after the other. The map lighting also needs C-1's turn fix when entered from Kobi (not in the played order). | WN5, WN23; "Night" |
| C-4 | `בפתיח` cut in the number slot; the description not clear; `6 חידושים` against `8 מתוך 8` | No word ever sits in the number slot: New Goodaura 3 shows a facts column (moon `מואר`, gun `שלג מלאכותי`). Every approximate card's foot says `הקו במפה משוער`. The counter counts stops (`3 / 9`), and the `6 חידושים` header is not used in the tour. | WN23, WN24, the head on every stop board |
| C-5 | The whole tour is not exciting | The tour draws the mountain: the line draws, the star lands, the number counts, autoplay with the story bar, night and snow treatments, the cover and the end. | WN3, WN21, WN22, WN25; "The idea", "One stop: motion" |
| C-6 | Snow: what is new is not clear; ideas: snow rising from below, a snow gun popping in, a real photo, focus on where it exists | Snow rises from the bottom of each snowmaking run, then a frost glint. A drawn snow gun pops in on the card and sprays. The card says `7.5 ק״מ חדשים` and `75 תותחי שלג` (the guns are never called new: MTA does not say they are). The camera frames the runs on the front. A real photo only if Pini supplies one he owns (spec in "Snow"). | WN6, WN23; "Snow" |
| C-7 | The `צד Kobi` pill and the compass sit inside the shelf header | Hidden while the tour plays (the head says `צד Kobi`). When paused on the Kobi side, they float above the head, never on it. Outside the tour, the compass moves to the same spot above the shelf head (builder). | WN11, WN26; "The Kobi side pill and the compass" |
| C-8 | The shelf header looks bad: ticks clustered in the middle, empty sides | A new head: a full-width story bar with one segment per stop, filling as the stop runs, over one row (title, side chip, counter, button). The ticks and the counter both mean stops. | Every stop board, WN21; "The shelf head during the tour" |

Not design (builder only): C-1's camera wait and retry; the text-fit test that keeps the measured margins ("Text fit", rule 5).

