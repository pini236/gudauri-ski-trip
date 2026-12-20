# "New this season": remove the "being built" wording (both apps)

Owner: manager session. Builder: one Sonnet session (medium), both platforms, branch `claude/wn-remove-building`.
Date: 20.12.2026 (the season opened today).

## What Pini asked (20.12.2026, in Hebrew, translated)

In "New this season" the T-bars, the carpet and the night lighting say `בהקמה` (being built). The season is open now.
Change it to say it is already active, or drop the label altogether: "it is just new".

## Decision (manager, within Pini's words)

**Remove the "being built" wording. Do NOT replace it with "open" or "active".**
Reason: MTA's live inventory (20.12.2026 about 05:17Z, `https://mta.ski/en/resorts/gudauri-kobi`) shows the Snow Park drag lift
OPEN and three magic carpets OPEN, but the new Tatra T-bar (600 m) is not in the operational inventory at all (only in the catalog),
and night lighting has only a `nightLighting` flag on New Goodaura 3 and Pirveli, with no hours. We cannot say the T-bar or the
lighting is working, so the cards say nothing about status. Per Pini: it is simply new.

## Where the wording lives (found by grep; check both platforms)

1. **Shelf cards of the tour.** Android `app/android/.../redesign/WnCards.kt` (`WnShelfCard`, the lift branch and the night branch set
   `cap = building`, string `app.wn_building` = `בהקמה, לפי MTA`). iPhone `app/ios/Gudi/WhatsNew/WnCards.swift` (`cap: S.appWnBuilding`, three places).
   -> No caption on these cards (`cap = null`, the way the snow card already has none). Keep the card 232 x 172 and the text column
   as is; if the card looks unbalanced without the caption, do not invent a design: take the shot and report it.
2. **Lift card (WN18).** Android `WnCards.kt` (`LiftRow(... app_wn_lift_ride_title, app_wn_lift_ride_sub ...)`, strings `בהקמה` and
   `לפי MTA, הסיום מתוכנן לדצמבר`). iPhone `WnCards.swift` (`S.appWnLiftRideTitle`, `S.appWnLiftRideSub`).
   -> Remove that whole row and the divider above it. Keep the length line and the "approximate line, by MTA's map" row.
3. **Map tag on the old Snow Park chair line.** String `app.wn_snowpark_tag` = `מעלית גרירה בהקמה בקו הזה`.
   -> he: `מעלית גרירה חדשה בקו הזה`; en: `New T-bar on this line`; ru: `На этой линии новый бугель`; ka: `ამ ხაზზე ახალი ბუგელია`
   (ru and ka stay in `check`). Check that the tag still fits where it is drawn, in all four languages.
4. **Strings.** Add and change text only in `i18n/strings.json` first (CLAUDE.md), then run the generators. Remove `app.wn_building`,
   `app.wn_lift_ride_title`, `app.wn_lift_ride_sub` once nothing references them (update `WnCardFitTest.kt` line 68, which lists
   `app.wn_building`). Never run a generator with `i18n/strings.json` as its output file (the 8.12 mistake): generators write to the
   documented targets or to the scratchpad.
5. **Data.** `site/data/whats-new.json`, items `tbars`, `carpet`, `night`: the `sub` text `בהקמה, לפי MTA` (and en, ru, ka) is parsed by
   Android but not displayed anywhere. Remove `sub` for these three items if every reader and `tools/check-map-data.py` treat it as
   optional (Android `WhatsNew.kt` uses `has("sub")`; check the iPhone reader and the site tests), otherwise use `חדש` / `New` / `Новое` / `ახალი`.
   Bump `rev` only if a reader or test needs it. This file reaches phones only after a manual site deploy (Pini's word): do NOT deploy.
6. `docs/PARITY.md`: touch a row only if one mentions the wording.

## Scope limits

- Do not touch the lifts list files of the two other sessions running today: `LiveLifts.kt`, `status/LiftStatus.kt`, `MainActivity` lift names,
  `Lifts/LiftsViews.swift`, `GudiDomain/LiftStatus.swift`, `App/AppModel.swift`, `tools/fixtures/lift-board.json`.
- No change to routes, the map layers, the Stage, games, food or the tour logic. Nothing else in the wording ("per MTA" on the approximate-line
  rows stays; the approximate-line footers stay).
- No MTA picture is stored anywhere (accuracy rule 2).

## Proof

- Android: branch `android` run green; `android-qa` manual run with the part that holds the "what is new" shots (`auto` picks it from
  `.github/qa-parts.tsv`); look at the shots of the T-bars card, carpet card, night card, the lift card (WN18) and the Snow Park tag, in Hebrew,
  and one check of ka for fit.
- iPhone: `iOS` push run green (app build and app tests); `ios.yml` manual run `shots=wn`; same shots.
- Say plainly what was seen and what was not (not on a phone or device).

## Report

At most ten lines to the manager (`session_01SJ69hvPgsv988fpVSzFq8z`) with the branch, the head sha, the runs and what the shots show.
The manager merges after green runs. Nothing goes to Apple, Google Play or the live site from this task.
