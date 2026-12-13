# "What is new this season": the list, and a spectacular "new" look (design only)

Date: 13.12.2026. Owner: the manager (`session_01SJ69hvPgsv988fpVSzFq8z`). Builder: one **Fable 5.2** designer, effort high (Pini chose Fable for this, decision 106). Design only: boards on the new canvas and a handoff. No app, site or data code.

**Pini's words (13.12.2026, Hebrew, paraphrased):** add the list of everything new this year to the app, with a special design for how it is shown, a mark that says "new" that is amazing and spectacular; everything that is new must be in the app; it can drive downloads like crazy; "fake it till you make it". He also wants us to find the places of the new runs so they can be drawn (a separate session does that, see below).

Read first: `CLAUDE.md` (accuracy rules, "no explanatory lines", native Hebrew), `docs/STATUS.md`, `docs/handoff/2026-12-13-gudauri-updates-research/WHATS-NEW-ON-THE-MAP.md` (the list, with sources) and `REPORT.md` there (sections 1 to 3, what is confirmed and what is a plan), `design/redesign/` and the handoffs in `design/handoff/2026-12-13-selection-and-food-map/` (the shelf, the live mountain, the Kobi side, flags and chips you must stay consistent with), `docs/PARITY.md`. Canvas: new page `new` in https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2 (repo `design/redesign/canvas2/`). Handoff: `design/handoff/2026-12-13-whats-new/README.md`.

## What is new (the content, all truthful)

1. **New runs:** Tatra 3 and Kobi 3 (blue, about 3 km each, announced by MTA 18.9 and 9.12.2026), plus Kobi 2 and New Goodaura 3 (new on MTA's list; New Goodaura 3 is the night-lit run).
2. **New lifts:** two new T-bars (about 1,400 m together) and a 200 m covered carpet in the Snowpark area; the Khada chair and the old Snow Park chair are gone (**Pini: they stay on our map until we see for certain they were removed**, so design the "retired" state but do not assume it).
3. **Night skiing** moves to New Goodaura (New Goodaura 3 and Pirveli are flagged night runs); hours are not published.
4. **Snowmaking:** 7.5 km new on Soliko and Kikilo, 12.5 km in all; MTA flags seven trails.
5. **Season opens 20.12.2026.** Everything starts as `closed` (the live feed); the new things must read well while closed, and again when they open.
6. Possible colour changes (Kikilo 1 and 2 red, New Goodaura 1 green) are NOT announced; do not show them.

Each item carries: what it is, source, certainty (`announced`, `listed by MTA`, `open now` from the live feed). **Never claim an item is open or groomed before the live feed says so.** No invented numbers.

## The honesty rule for lines (accuracy rules 1 and 2, non-negotiable)

We have **no real line** for any new run yet. A line on the map comes only from OSM, a GPS recording or a measurement. So the design must make "new, here, line coming" feel exciting **without drawing a route we invented**. Allowed: the name, colour, length, start and end markers (MTA's published start and end), a "new" mark, a soft non-route glow or halo around the two ends, a schematic glyph that is clearly not a route, the card in the list. Not allowed: any line, dashed chord or ribbon that follows terrain between the ends and could be read as the run. Give Pini **two or three options for the "no line yet" state**, recommend one, and design the **moment the real line arrives** (the line draws itself in, the badge changes). Fake-it-till-you-make-it is about the energy and the presence, not about geometry. Where the two ends are not known (Kobi 3, New Goodaura 3), show a single "new" pin near the right lift instead.

## What to design (phone first, 390 x 844, light and dark, Hebrew RTL, then en, ru, ka)

1. **The mark.** A "new" signature that belongs to our design language and is unmistakable: the badge, its states (new, new and open, new and closed, retired), its motion (one gentle entrance, no endless loop that burns battery), and how it sits on a shelf card, a list row, a lift sheet and a map pin. It must also work as a store-screenshot and promo element.
2. **The list screen "new this season".** Entry points (the menu, the pre-season sheet, a one-time card on the home mountain, a count on the menu tile), the list itself, the detail card per item (what, how long, where it starts and ends, status from the live feed, source). The first time it opens should feel like an event; later visits calm.
3. **On the mountain.** Live model and picture: how a new run, a new lift and the night and snowmaking flags show, how selecting one flies the camera there (reuse the shelf and selection from the launch feedback design, do not reinvent), the compass and Kobi side for Kobi 2 and 3.
4. **The arrival of a real line** (for the data session): the transition from "line coming" to a drawn line, and what the card says.
5. **A shareable moment** (optional but wanted): one card a person can send to a WhatsApp group ("new this year in Gudauri") that makes people install the app; image only, no personal data; sharing wording is Pini's to approve.
6. Retired lifts (Khada, old Snow Park chair): a quiet, respectful state, not shown until Pini says.

## Constraints

- Text: plain native Hebrew, short, no explanatory lines when the UI is clear (CLAUDE.md). A strings table with he, en, ru, ka (ru and ka marked "for the content check") and the keys proposed.
- Performance: the live mountain is already heavy; list the cost of every effect (shader, overlay, animation) and give a cheaper fallback for the picture stage. No effect that runs forever.
- Accessibility: contrast, screen-reader text for the badge, reduced motion variant, 44 dp targets.
- Data shape: propose the minimum fields a run or lift needs (`new`, `since`, `certainty`, `lineStatus`), as a proposal for the architect (a shared data file, possibly updated without a store release); do not decide it.
- Not in scope: games, the site (decision 102: apps only), any code.

## Output and end

Canvas page `new` with boards and a handoff README (states, strings table, motion, performance, data proposal, risks for the architect, and **three questions for Pini with a recommendation each**). Update `docs/STATUS.md` (a log line of at most three lines), commit on branch `claude/whats-new-design`, push; the manager merges and shows Pini. At the end send the manager at most ten lines and the canvas link. If you reach about 200K tokens, stop, push and say so. Everything in English except product text. No posting, no spending.

## Addendum from Pini (13.12.2026, later)

Pini: all the new runs and additions must be **fully marked on the map**; a note that they are new and **based on MTA's map, with a link to the map**, is welcome, but it **must not get in the way of the spectacular experience and of the feeling that we (the app) revealed the new things**.

What this means for the design:
- **Every new item is marked on the map**, not only listed: new runs, the two T-bars, the covered carpet, the night-lit run, the snowmaking runs. For each, show what we really know: name, colour, start and end markers where MTA gives them (Tatra 3 has both ends, from our own Tatra 1 and 2), a single pin near the right lift or a soft area (for example "Snowpark area") where only a zone is known. Still **no line, dashed chord or ribbon between the ends** until a real source exists (rule 1); the design of "line coming" and of the arrival of a real line is how the map feels complete before and after.
- **Attribution and link:** one small, tasteful "based on MTA's map" line with a link to `https://mta.ski/en/resorts/gudauri-kobi/maps` (the official map page; no deep link exists). It lives in the item card and at the foot of the list, **never on the map surface and never repeated on every pin**. One tap opens the browser; design what happens (a quiet sheet, not a warning). Wording is plain and says where the facts come from; it does not claim an endorsement.
- **Revealed by us:** the copy and motion can say that Gudi gathered everything new in one place; it must not claim "first" or "exclusive" (we cannot prove it) and must not imply anything is open or groomed before the live feed says so.
- Show Pini the version with and without the attribution on the same board so he sees that it does not disturb the look.
