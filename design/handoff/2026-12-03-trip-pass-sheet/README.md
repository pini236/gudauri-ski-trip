# Pre-season sheet from the top pill (ledger I-13), builder handoff

**Approved by Pini, 3.12.2026** ("מאשר את הקנבס לוח עיצוב לפריט 13"), as drawn on boards IX00 to IX4:
https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2 (page `ixfb`). Board source: `design/redesign/tools/ix_boards.py`.
Ledger: `docs/handoff/2026-12-03-ios-feedback/LEDGER.md`, row I-13. I-1 (visible close X) is out of scope.

## What changes

Today on iPhone (`app/ios/Gudi/Season/LiveSeasonSheet.swift`, shown from `ShellSheets.swift` `case .season`) the
sheet is three plain rows pinned to the top of a sheet with empty space under them. Android
(`redesign/LiveSeason.kt`) has the same rows in a content-sized sheet. Both become:

1. **Head row:** the pill's wait ring, grown to 84 pt/dp (stroke 5, track `line`, arc `acc`, round cap, starts at
   12 o'clock, the same fraction the pill ring shows), with the days number inside (32, weight 300, tabular).
   Beside it, 14 apart: title (19, bold) and a sub line (13, `ink2`, up to two lines).
2. **Two tiles**, a 2-column grid, gap 10, each min height 128, radius 20, 1 px `line` border, fill
   `rgba(20,30,50,.035)` (night `rgba(255,255,255,.06)`), padding 12/14/13. Inside, top-aligned to the start:
   a 30 round icon chip (`acc` at 12 %, night 18 %), 8 gap, a big number (34, weight 300, tabular), a label (13.5 bold),
   a sub line (12.5, `ink2`). A small chevron (16, `ink2` at 70 %) sits at the top end corner, mirrored in LTR.
   The whole tile is one button.
3. Sheet padding 6 top (grab handle), 16 sides, 28 bottom; gap 14 between head and tiles. No close button: it closes by
   drag or a tap outside, as today.

**iPhone:** the sheet is sized to its content (measure it; no `.fraction(0.45)` and no `.large`), floating 8 pt from the
left, right and bottom edges, corners 28 on top and 47 at the bottom (matches the device corner), material background
as the other shell sheets. **Android:** keep the current bottom `LiveSheet` (content-sized, edge to edge); change only
its content to the ring head and the tiles.

**Motion:** on open the ring grows from the pill into the sheet's ring (250 ms, standard ease). Reduce Motion /
animations off: the sheet appears with the ring in place, no flight.

## States

| State | Head title | Head sub | Tile A (trip) | Tile B (ski pass) |
|---|---|---|---|---|
| Trip saved | `app.tp_lifts_up_on` with the opening date | weekday · `app.season_source` | icon plane; number = days to the flight; label `app.season_tile_flight` (plural by n, no number in it); sub `app.trip_ski_line` | icon pass; number = trip pass total + ₾ (₾ at 20, weight 400); label `app.skipass_hero` with `app.skipass_adult`; sub `app.season_tile_buy` |
| No trip | same | same | icon plus; `trip.when_fly` in `acc` (20 bold) in place of the number; sub `app.season_tile_when_sub` | the one-day adult pass: price, `app.skipass_hero` with n = 1, sub `app.season_tile_buy` |
| Tomorrow, today, late, moved | keep today's logic and texts (`app.season_tomorrow`, `_today`, `_late`, `_moved` and their `_sub`) in the head; the ring shows what the pill shows | | unchanged | unchanged |
| No price data | | | unchanged | hide the number, keep label and sub (never a made-up price) |

Tile A opens the trip screen (as the "my trip" row does today); tile B opens the ski pass screen (`onSkipass`).

## Strings

Existing, reused: `app.tp_lifts_up_on`, `app.season_source`, `app.trip_ski_line`, `app.skipass_hero`, `app.skipass_adult`,
`app.skipass_price`, `trip.when_fly`, `app.season_days_a11y`, `common.days_to_flight`. Add `app/ios` to their `where`
where it is missing. **New (three keys; ru and ka to be checked by the content session, `check: ["ru","ka"]`):**

| Key | he | en | ru | ka |
|---|---|---|---|---|
| `app.season_tile_flight` (plural, the number is drawn apart) | one: יום לטיסה · two/other: ימים לטיסה | one: day to the flight · other: days to the flight | one: день до вылета · few: дня до вылета · many: дней до вылета · other: дня до вылета | one/other: დღე ფრენამდე |
| `app.season_tile_buy` | בקופה בכפר | At the village ticket office | В кассе в посёлке | სოფლის სალაროში |
| `app.season_tile_when_sub` | התאריכים, בלי הרשמה | Your dates, no sign-up | Ваши даты, без регистрации | თქვენი თარიღები, რეგისტრაციის გარეშე |

Then `python3 i18n/check.py` and the platform string build, as usual.

## Accessibility

- Ring: one element, label `app.season_days_a11y` (n, date). The head title and sub are read after it.
- Tile A: one button, label "`common.days_to_flight`(n), `app.trip_ski_line`"; no trip: "`trip.when_fly`, `app.season_tile_when_sub`".
- Tile B: one button, label "`app.skipass_hero`, `app.skipass_price`(total), `app.season_tile_buy`".
- Chevrons and icon chips are decorative (hidden). Targets: the tiles are well over 44. Dynamic Type / font scale:
  tiles grow in height, the grid stays two columns; at the largest accessibility sizes stack the tiles in one column.

## Done when

The design reviewer compares iPhone and Android, light and dark, he and en, with and without a trip, against IX2
to IX4, and Pini sees it on his phone. No other screen changes.
