# Handoff: "New this season", round 2 (D1, 13.12.2026)

Design only, nothing built. Canvas https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2, page `new`, boards `WN00` to `WN17` (round 1 boards replaced in place). Generator: `design/redesign/tools/wn2_boards.py` (round 1's `wn_boards.py` is superseded). Brief: `docs/handoff/2026-12-13-whats-new-design-2/BRIEF.md`. Waits for Pini on the canvas (rule 7).

## What changed from round 1

Every board is assembled from the approved kit of the real app (the painted mountain, the top pill, the run shelf with its tick strip and lens chips, the run card, the menu tiles), so no generic cards, no striped pill, no annotation boxes. The only new element is the flag.

## The design

- **The mark (`WN1`): a flag planted on the mountain** (pole, pennant in the accent, the snow it stands in). On the mountain it marks a place; on a run with no number yet the piste sign plate carries it; in a row or chip it is the same small flag with the word. Entry (once): the flag drops, the pennant unfurls, the tag fades in. Reduced motion: no animation, the flags are simply there.
- **Three levels of knowing a line (`WN1`)**: measured (the usual solid line), **approximate route** (beads, like planted course poles, on a soft band), ends only (a soft corridor and two open rings). An approximate route is never drawn as a continuous line and is always named `תוואי משוער` on its map tag and card foot.
- **Discovery (`WN2`)**: once after the update the flags are planted one by one on the home mountain and one card rises: `חדש העונה 26/27`, three tiles, `סיור על ההר` and `אחר כך`. After that it is gone.
- **The tour is the run shelf (`WN3`, `WN4`)**: a new lens `חדש העונה`, one stop per new thing; the mountain lights and flies to each stop as its card settles (the behaviour approved in decision 109). Count rule: only what MTA announced, **6** (Tatra 3, Kobi 3, the two T-bars as one stop, the covered carpet, night skiing, snowmaking). Kobi 2 and New Goodaura 3 follow as shorter ticks, "also on the map now", no flag in the count; the last tick is `לפני שנוסעים`.
- **Night skiing (`WN5`)** and **snowmaking (`WN6`)** are lenses of their own in the shelf's chip row (and stops of the tour). Night: the mountain turns to its night picture and flies to the lit slope; lit runs are a line of warm lamps; hours state `השעות יפורסמו`. Snowmaking: a frosted band under the run line, one small gun badge per run (not gun positions), a flag on the runs with new guns (Soliko 1, Kikilo 2).
- **New lifts (`WN4`)**: a soft zone with a flag over the Snowpark area and one tag; no line and no station is invented.
- **Before you travel (`WN7`)**: opening date, prices unchanged, the entry insurance rule (text needs Pini), Fast Track, and one row for the live cameras (designed by D2 on page `svc`; only the slot is here), with the quiet MTA line at the foot.
- **A new run is a full run (`WN8` to `WN10`, `WN11` Kobi side)**: name, flag plate, colour chip, from and to, share; length per MTA, drop and average slope (arithmetic from the two known ends); the profile area shows the two real end heights joined by beads and `הפרופיל יתעדכן בפתיחת העונה`; the film button waits (`בפתיחת העונה`); conditions work; open state says there are no videos yet and carries `לפי המפה של MTA`.
- **At rest (`WN12`)**: thin beads for Tatra 3, a corridor for New Goodaura 3, three small flags; nothing else added. **Menu (`WN13`)**: one wide tile above the grid. **Line confirmed (`WN14`)**: beads join into the line, the profile fills in, `תוואי משוער` goes. **Share (`WN15`)**. **English (`WN16`, `WN17`)**.

## The lines on the boards are mock (rule 1 is not lifted)

Tatra 3 is the mean of our own Tatra 1 and Tatra 2 (MTA: shares both ends, runs between them). Kobi 3 is OSM way 1453864134, an unproven candidate. New Goodaura 3 has a corridor along its chair only; Kobi 2 has a flag at the Kobi top station only. Shipping the approximate routes needs Pini's explicit decision and a new architect review: the approved data shape has no "approximate" flag (proposal: `route: "approx"` on the run, with `research.conf` low and the source).

## New strings (he / en; ru and ka to be proposed by content)

`חדש העונה` / New this season · `6 חידושים` / 6 new · `סיור על ההר` / Tour the mountain · `אחר כך` / Later · `תוואי משוער` / approximate route · `מסלול כחול חדש` / New blue run · `הפרופיל יתעדכן בפתיחת העונה` / The profile comes with the opening · `בפתיחת העונה` / at the opening · `שיפוע ממוצע` / average slope · `אורך, לפי MTA` / long, per MTA · `גלישת לילה` / Night skiing · `מסלולים מוארים` / lit runs · `השעות יפורסמו` / Hours to be published · `שלג מלאכותי` / Snowmaking · `תותחי שלג חדשים העונה` / New snow guns this season · `לפני שנוסעים` / Before you travel · `ביטוח בכניסה לגאורגיה` / Entry insurance for Georgia · `לפי המפה של MTA` / Based on the map of MTA · `המסלול חדש, עוד אין ממנו סרטונים` / The run is new, no videos from it yet.

## For the architect and the builders

- Cost on the live model: beads are one dashed stroke per run (two passes), the band one wide stroke; flags are shell-layer views like the lift name flag; the night lens swaps to the night light the model already has. No per-frame work beyond the existing marks.
- Accessibility: every flag has the word next to it or in its label; approximate routes are announced as such; touch targets 44; reduced motion honoured.
- Risks: the approximate flag in the data (above); the insurance text; night hours unknown; T-bar and carpet positions unknown (zone only).

## Not done, honestly

Checked by local render of every board except the Kobi side picture (`WN11`: the vector layer was checked, the photo layer only on the canvas). The menu tile's count numeral did not show in my render (`WN13`). The pre-season sheet tile and Russian and Georgian texts are not drawn. I stopped at the session token line.
