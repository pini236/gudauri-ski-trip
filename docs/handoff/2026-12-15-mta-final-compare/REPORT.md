# Final comparison: MTA's official map, Android and iPhone, per announced item (15.12.2026)

Checker: `session_017QrNw6dTiuYPWqoFkS5JQa` (Opus). Docs only; no data changed. No MTA image, crop or pixel coordinate is in this file, the repo or any artifact: MTA's map was read only in the session scratchpad.

## Method

1. **MTA vs our data.** MTA's map page was read again today (scratchpad). Its newest object edit is 6.11.2026 (lifts 21.10, trails 4 to 6.11), so the map is the same one the earlier check registered (`docs/handoff/2026-12-15-new-items-vs-mta/REPORT.md`, thin-plate warp on 10 lifts, leave-one-lift-out median 95 m). The metre offsets below are from that check, plus the lit line (13 m mean, measured there). Flags re-read today: night skiing on **New Goodaura 3** and **Pirveli** only; snowmaking on Pirveli, Soliko 1, Goodaura 1, Goodaura 2 (two lines), New Goodaura 1, New Goodaura 3, Kikilo 2. Lifts: `No Name` magic carpet, `No Name` drag lift, `SNOW PARK` drag lift, no Khada, no Snow Park chair.
2. **Our data vs the named neighbours** (metres from our data, start / middle / end of the item): computed from `site/data/new-routes.json` rev 4 and `runs-and-lifts.json`.
3. **The apps, live model vs live model.** Android: `android-qa` run 49487665816 (`claude/night-litlines-android` `fd40e9c0`), shots 54 to 61 `redesign-wn-tour-*`. The final `main` `6127106b` differs from it only in a QA pose wait and the camera player (no drawing change); the final run 49495875364 ran the core part only, so it has no tour shots. iPhone: `ios.yml` run 49498951098 (code merged as `main` `4940e325`), `wn-tour-cover`, `wn-livetour-1` to `6`. Each stop was checked against the data neighbours seen on screen, not by eye alone; the iPhone readout's `nbr` (nearest real line in metres is nearest on screen) is quoted where it exists. Android has no such readout.

## Table

| Item | MTA (vs our data) | Data neighbours | Android (live) | iPhone (live) | Agree? |
|---|---|---|---|---|---|
| Covered carpet | `No Name` magic carpet north of the hub; our line's middle is 8 m from MTA's mapped middle, ends about 90 m (the painting draws it 381 m long, MTA says 200 m) | 139 to 225 m from the Firni gondola, 136 to 271 m from Sadzele 1, 226 to 305 m from the Snow Park run; nothing within 130 m | Short line with its tag, Firni-side cables around it, no run nearer than its neighbours | Same, zoom 4.48 against Android's wider view; `nbr 2/2` | **Yes** (both apps with MTA and with each other; zoom differs) |
| T-bar Tatra | MTA's Tatra drag lift: bottom 38 m, top 111 m from MTA's | 40 m from Tatra 1 along its length, 196 m from Tatra 2 at the bottom, top 21 m from Baby | Beside Tatra 1 on the outer side, top at the Baby area | Same side of Tatra 1, top at the `Baby` tag; `nbr 2/2` | **Yes** (the earlier iPhone "beyond Tatra 2" is fixed) |
| T-bar Snow Park | `SNOW PARK` drag lift on our old Snow Park chair line (3 m) | Drawn on the chair line (`onLift`) | Not in frame at the T-bar stop (the stop frames the Tatra T-bar; readout `in 1 n 2` on iPhone) | Not in frame | **MTA yes; apps not seen** at this stop |
| Tatra 3 | Mean 57 m (start 1, middle 15, end 141); MTA draws its upper third about 70 m nearer Tatra 2 | Starts and ends on Tatra 1 and 2 (0 m), middle 135 m from Tatra 1 and 191 m from Tatra 2; ends at the Shino bottom | Long hollow blue line from the Tatra top, west of the other Tatra lines, rest of the map quiet | Same shape and side, whole line framed; `nbr 3/3` | **Yes** (Android shows the line larger; framing only) |
| Kobi 3 | Relational only (the Kobi inset has 2 lifts): MTA 0.47 to 0.70 of the way from the gondola to Kobi, ours 0.43 to 0.62; inside its ±150 m | Leaves and rejoins Kobi (0 m), middle 49 m from Kobi and 76 m from the Kobi gondola | Kobi side, line beside the gondola below Bidara, star mark, no `צד Kobi` chip | Kobi side (`kobiSide 1`), line beside the gondola, much wider view, line above the centre (`dy -0.14`), `צד Kobi` chip, no star | **Place yes; framing differs** |
| Night lighting | MTA lights New Goodaura 3 (new) and Pirveli (old). Our lit line `new-goodaura-3` is 13 m mean from MTA's | Along the New Goodaura chair (0 at both ends, 62 m in the middle), 18 to 25 m from Goodaura 2 at its lower half | Amber glow and lamp dots along the chair line; card names `New Goodaura 3` | Same glow and dots, same place; card `New Goodaura 3`; `nbr 3/3` | **Yes** (fixed since 14.12: the glow was on New Goodaura 1) |
| Snowmaking | 7 trails flagged (above). The news names new snowmaking only on Soliko and Kikilo; ours lights Soliko 1, Kikilo 1, Kikilo 2 (MTA's one Kikilo line overlaps parts of both of ours) | Our refs are the runs themselves | Three pale bands on Soliko 1, Kikilo 1, Kikilo 2 | The same three bands; `nbr 12/12` | **Apps agree with each other; MTA flags 4 more trails** (Pirveli, Goodaura 1, Goodaura 2, New Goodaura 1 and 3), a decision the manager already took (light only Soliko and Kikilo) |

## What still differs

1. **Framing, not place:** the cover camera pitch (Android steeper, almost top-down; iPhone oblique), the carpet zoom and the Kobi 3 zoom (Android close, iPhone wide with the line above the centre). Already on the manager's list for after this build (P-28).
2. **Marks:** on the cover Android shows 5 stars (Kobi 3's included, near Bidara), iPhone 3; at the Kobi 3 stop Android has a star and no `צד Kobi` chip, iPhone the chip and no star.
3. **`Baby` tag:** shown on iPhone at the cover, T-bar and snow stops; Android shows no tag there (already on P-28).
4. **Snow Park T-bar:** neither app frames it at the T-bar stop, so its place on the phone was not compared (data and MTA agree: on the old chair line).
5. **Snowmaking scope vs MTA:** MTA flags seven trails, we light three (by the manager's earlier decision; not a placement fault).
6. **MTA's upper Tatra 3:** MTA draws it about 70 m nearer Tatra 2 in the upper third; inside the stated ±80 m. No change proposed.

No data change is proposed. Nothing here says any announced item is open or running.

## Not checked

- On a phone or device; CI emulator and simulator only.
- The end shots (same camera as the cover on both).
- Android's final `main` was not shot on the tour; the compared Android code differs from it only outside the drawing.
