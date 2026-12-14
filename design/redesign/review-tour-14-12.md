# Design review: the "New this season" tour (D4), 14.12.2026

Reviewer: design reviewer (read only). Spec: `design/handoff/2026-12-14-new-this-season-tour/README.md`.
Scope: the tour screens only (cover, six stops, paused, end, card texts).

## Evidence

- **iPhone:** run 49356631245 (`iOS manual shots=wn`), head `dfabb2d5`, artifact `ios-screenshots`, files `wn-tour-*.png`. The branch head `4968076` changes tests and STATUS only after it.
- **Android:** run 49361399228 (`android-qa`), head `038b5667`, artifact `android-qa-redesign`, shots `54` to `61-redesign-wn-tour-*`.
  - In this run every shot from `56-tbars` on is one stop late, so the T-bars stop and the Kobi 3 stop were never shot. `b512432` (long QA holds) should fix this.
  - Run 49371024375 on `b5124328` was still running when this report was written, and it is not reviewed here.

## Verdict

- **iPhone: NO-GO, one blocker (camera C-1 on the front stops).**
- **Android: GO on what was seen, with should-fix items.** The T-bars and Kobi 3 stops are unverified until run 49371024375 shoots them.
- **Texts: GO on both platforms**, in Hebrew, English, Russian and Georgian, in every shot that exists:
  - nothing says or implies that a lift, T-bar, carpet, lighting or run is open;
  - no price, insurance or Premium Skipass appears;
  - the 75 snow guns are never called new (he `תותחי שלג`, ru `снегопушек`).

## Findings

| # | Item | Platform | Verdict | Severity | Evidence |
|---|---|---|---|---|---|
| 1 | Stop 1 carpet: the camera keeps the cover framing, so the carpet is not visible at all (its star is behind the shelf) | iPhone | NO-GO | **blocker** (C-1) | 49356631245 `wn-tour-1-he-day` vs `wn-tour-cover-he-day` (same framing) |
| 2 | Stop 2 T-bars: cover framing; only the Tatra T-bar shows, and the Snow Park T-bar and its second star are not seen | iPhone | NO-GO | **blocker** (C-1, same cause as 1) | `wn-tour-2-he-day`, `wn-tour-2-en-day` |
| 3 | Stop 5 snow: cover framing, not the four snowmaking runs. The ice band reads as one wide blurred white stroke across the map, not bands on the runs | iPhone | NO-GO | should-fix | `wn-tour-5-he-day`, `wn-tour-5-ru-day` |
| 4 | Stop 2 tag reads `T-bar (Tatra)` in the Hebrew UI. Android named it by the item title in `b512432` | iPhone | NO-GO | should-fix | `wn-tour-2-he-day` |
| 5 | Stop 4 night in Hebrew: the shot shows the cover state (empty bar, play button), not the night stop. The Georgian shot of stop 4 is correct, and the he stop 5 bar shows the night segment as seen. Most likely QA timing; the builder should confirm the tour does not reset at stop 4 | iPhone | unverified | should-fix (confirm) | `wn-tour-4-he-day` vs `wn-tour-4-ka-night` |
| 6 | Stop 4 night (ka): veil, lit New Goodaura slope and its lift, card `New Goodaura` with the moon, `შენდება, MTA`. Matches WN5 | iPhone | GO | | `wn-tour-4-ka-night` |
| 7 | Stop 3 Tatra 3: line drawn, star, tag, centred enough; card `3.0` ק״מ, `מסלול כחול חדש` | iPhone | GO | | `wn-tour-3-he-day` |
| 8 | Stop 6 Kobi 3, playing: turns to the Kobi side, Kobi 3 drawn with star and tag. The head has no `צד Kobi` chip (spec: quiet chip in the head on the Kobi side) | iPhone | GO | should-fix | `wn-tour-6-he-day` |
| 9 | Kobi paused: no compass and no `צד Kobi` pill above the head (known, being fixed) | iPhone | NO-GO | should-fix (known) | `wn-tour-kobi-he-day` |
| 10 | Cover, end, story bar: bar fills from the start edge (right in he, left in en, ru, ka); counter isolated; end shows full bar and `שוב` replay. Cover card texts match WN23 | iPhone | GO | | `wn-tour-cover-he-day`, `wn-tour-end-he-day`, `wn-tour-2-en-day` |
| 11 | Stop 1 carpet: the camera frames the carpet near the centre, with its star and tag. The C-1 fix works here | Android | GO | | 49361399228 `55-redesign-wn-tour-1-carpet` |
| 12 | Stop 1 tag reads `Covered carpet` in Hebrew. Fixed in `b512432` per its commit, to confirm in 49371024375 | Android | GO if confirmed | should-fix | `55-...-carpet` |
| 13 | Stop 3 Tatra 3: the line runs along the top edge and off the screen, and its star sits under the top row. Not centred | Android | NO-GO | should-fix | shot file `56-redesign-wn-tour-2-tbars` (it shows `3 / 6`) |
| 14 | Stop 4 night: the chosen lift line shows, but there is no night veil and no lit slope or lamps. Matches the known gap (veil and lamps only on iPhone) | Android | NO-GO | should-fix (known gap) | shot file `57-redesign-wn-tour-3-tatra-3` (it shows `4 / 6`) |
| 15 | Stop 5 snow: frames the snowmaking runs as solid blue lines. No ice rise or glint (known gap); the card has the drawn gun and correct rows | Android | GO | should-fix (known gap) | shot file `58-redesign-wn-tour-4-night` (it shows `5 / 6`) |
| 16 | Stars collide with the `מצלמות חיות` chip at the top (cover, and end: a star sits on the chip text) | Android | NO-GO | should-fix | `54-redesign-wn-tour-cover`, `61-redesign-wn-tour-end` |
| 17 | End: whole front, full bar, cover card with replay. The replay glyph reads as a bare open circle with no arrow head | Android | GO | nit | `61-redesign-wn-tour-end` |
| 18 | T-bars stop and Kobi 3 stop not shot (QA off by one) | Android | unverified | | 49361399228; re-check on 49371024375 |
| 19 | A debug line (`kobi: kobi init ...`) covers the top of the map in every QA shot. This should be the preview flavour only; confirm the store flavour hides it | Android | nit | nit | all tour shots |

## Not seen

- Motion, haptics and timing.
- Reduced motion and screen readers.
- Android in English, Russian or Georgian (no tour shots exist for them).
- A real device.
