# Android redesign: release go/no-go, second pass

Design reviewer, 30.11.2026, at the manager's request (STATUS P.14). Read only, no code changed. Not checked on a real phone.

**Sources.** Full emulator run 46393814457 on `04329499` (store candidate `fbdcc72d` differs only by the Kobi fix): parts `redesign` (66 shots), `redesign3` (79), `redesign4` (60), `redesign5` (6), `storesmoke` (5, the STORE build). Kobi: run 46392057744 part `kobi`, shots 02, 05, 07 (and 09). Only screens changed since 26.11 were reviewed; looks Pini approved were not re-judged.

**Red parts in the run, and why.** `redesign3`: the village row "ערב בבקתה" is now "משחקים" (stale script; the row opens `LiveGames`), then the meeting-picture and reclaim steps failed after it (re-run pending). `redesign4`: "my days did not show the trip" is stale (shots 21, 45, 59 show it). `redesign5`: the app was not running at the end (known emulator tail). `store,lang`: all ten shots are 0 bytes (infrastructure). DevOps is re-running these four.

## Blockers (broken layout or wrong text, each a small fix)

| # | Where | What | Shots | Fix |
|---|---|---|---|---|
| X1 | Top pill on the mountain, **large text** | The countdown caption collapses to "…" and the second line is cut off by the pill's bottom; only "20" and "-6°" are readable. On every mountain screen. | r4 32, 40, 41, 44 | Let the pill grow in height with the font, and drop the subtitle line before the title at large scales. |
| X2 | Top pill, **English** (also the release build) | "days to …" and "Lifts start on…": the title and the date are lost; only the number is left. | r3 78, 79; kobi 05, 07, 09; r5 04 | Give the countdown half more width (weather half shrinks to "−6°" and the icon), or a shorter English string ("days left"). Check ru and ka too, once `store,lang` shots exist. |
| X3 | "My days", **large text** | The vertical-drop total shows "11,0" for 11,090: a wrong number. | r4 45 (normal: r4 59) | Let the four totals wrap to two rows, or scale the numbers down; never cut digits. |
| X4 | Day screen top bar (end of a recording, and "my day") | The X button covers the first letter: "ום שלי" instead of "היום שלי". In the STORE build after every recording. | storesmoke 05; r4 16, 17 | Start padding on the title equal to the X's width (44). |

## Not verified (not blockers by themselves, but say so before upload)

- **The story screen** was never shot: its step lives in `store,lang`, which failed. One shot after the re-run is enough.
- **The share video frame** (r5 06): in this frame the date line and the speed label run off both card edges. It may be the video mid-animation; one look at the exported video.
- **Games** (renamed "משחקים"): reachable in code, not shot on the new design.
- **Meeting picture** in `redesign3` failed after the stale step; wait for the re-run.

## Checked and fine (changed since 26.11)

- **Hints:** all six on the mountain and both in the village, at night and in English (r3 69 to 78); first opening of the STORE build shows hint 1 (storesmoke 01). Shot 71 caught the mountain still loading, not a bug.
- **Countdown tile and season sheet** (r3 79, 30; r4 58 night).
- **Run card, shelf v2, station, far view, lenses** (r1 31 to 66): readable; long names end in "…" (nit).
- **Recording:** first sheet over the new mountain in the STORE build, live, search pill, standing, one descent, end with no descents, descent card, records, my days (r4, storesmoke 03 to 05).
- **Village (menu), my trip, ski pass, food near the station, group, "me", reminder → meeting** (r3 01 to 68): row 18 of `docs/QA.md` now verified (r3 68).
- **Kobi fix** (kobi 02, 05, 07): the run, the "צד Kobi" sign and closing back to the front are right in he and en.
- **Night** (r4 48 to 60) and the ski pass in en, ru, ka (r4 23, 26, 29).
- The debug "kobi:" text bar is only in the test build; the STORE build is clean (storesmoke).

## Nits (after the upload)

- Hebrew top pill: the subtitle date ends in "…" ("הרכבלים עולים ב-20 …").
- Shelf card: long names ("New Goodaura…") and the last facts line end in "…".

## Verdict

**NO-GO** for `fbdcc72d` as is, because of X1 to X4. All four are layout fixes with no design decision. **GO** once they are fixed on one commit and re-shot (r4 32/44/45, r3 78, storesmoke 05), with the story screen shot once.

## Re-check on the store candidate, main `2cb16770` (build 1110), 30.11.2026

Evidence: run 46403038363 (`17caf550`) parts `redesign4` and `storesmoke`; run 46414203127 (`6158da30`) parts `redesign3`, `redesign5`, `core`. App code identical to 1110 per the manager.

| # | Result | Shots |
|---|---|---|
| X1 top pill, large text | **Fixed.** The pill grows; title, subtitle and date are readable. | r4 33, 41, 45 |
| X2 top pill, English | **Fixed.** "days to opening · Lifts start on 20 Dec". | r3 79; r5 04; core 06 (release build) |
| X3 my days, large text | **Fixed.** 11,090 in full; totals in two rows. | r4 46 |
| X4 X over the day title | **Fixed.** "היום שלי" is whole. | storesmoke 05; r4 16, 17 |
| X5 share video card | **Fixed.** Title, four numbers and date line inside the card. | r5 06 |
| **X6 (new)** day top bar | **Blocker.** The fix moved the title, and now the "יום על ההר · דוגמה" tag covers the start of the date: "1.2026" instead of "30.11.2026". In the STORE build after every recording, day and night. | storesmoke 05; r4 16, 17 |

**X6 fix:** let the title end in "…" before the tag (weight on the title, the tag keeps its width), or drop the year from the date. One line; re-shoot storesmoke 05.

**Not verified:** the story screen (still no shot); ru and ka top pill (`store,lang` not in this evidence); a real phone.

**Verdict for 1110: NO-GO on X6 only.** GO once X6 is fixed and storesmoke 05 is re-shot. If Pini accepts the hidden date for this upload, nothing else blocks.

## X6 re-check, build 0.1.1128 (run 46421573132, `49b64cd1`), 30.11.2026

**Not fixed.** storesmoke 05 still shows "1.2026" under the "יום על ההר · דוגמה" pill. Cause: the pill belongs to `EmptyEnd.kt` (line 112), which draws its own top row (X and the sample pill) over the day screen's top bar; the title rule in `77bb3e66` never sees an overflow. Fix: hide the day screen's bar while the end screen is shown (its row already has the X), or move the pill into that bar. **NO-GO on X6.**

## X7 re-check (run 46427729083, `155e2d19`, includes `173cc77f`), 30.11.2026

**Fixed. GO for X7.** The no-descent end sheet has one top row only: the X circle and the "יום על ההר · דוגמה" tag; no day bar under it and nothing stacked. Seen in storesmoke 05 (store build, night) and redesign4 16 (day) and 17 (night).
