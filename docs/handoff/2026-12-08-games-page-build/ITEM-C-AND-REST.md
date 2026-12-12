# Android games, session 3: item C (cards and wheels) and what remains

Written 8.12.2026 (13:10Z) by the manager. Session 2 (`session_017QrNw8yhgtrEWY1CYgYZUE`) is at its token line and stops; **this session owns every Yaniv and אליאס file on Android** (`games/yaniv/`, `game/explain/`, `redesign/GamesArt.kt`, sounds). Model: Opus 5.5, high effort (new drawn art). Branch `claude/games-fix-android-3` from `main` (session 2's work is merged at `ead3caa7`). Branch only, the manager merges after `android` is green. Stop at about 200K tokens and write what remains into `FIXES-REMAINING.md`.

## Pini's answer on the stills page (8.12.2026)

Stills: https://claude.ai/artifact/3WqvmQED15mdrn6f5NsjvN (`design/games-yaniv/cards-wheels/board.html`). Pini's words, translated:

- The cards look better. **The back is excellent: keep it as drawn.**
- **9 and 10: the front is worse.** Everything is packed to the middle and that pushes the number itself aside.
- **Court cards: king, queen and jack must show figures, with a small letter in the corners, as on real cards.** (The stills had only a big letter on a panel, "until there is an illustrator". He does not accept that.)
- **The joker does not look like a joker. Replace it.**
- "Everything else looks good, approved": the number wheels (one wheel per digit, no grey zeros), the hatched line under the numbers removed, the red window in the last 50.

## What to do, in this order

1. **Card fronts, new stills first (CLAUDE.md rule 7).** Redraw and show Pini a stills page (publish a new artifact; do not overwrite the old one): the nine, the ten, an ace, king, queen and jack in each suit colour, the joker, next to the current faces. Items:
   - **Pip layouts:** keep the corner index zones clear (index and small suit never touch or crowd the pips); the pip field gets real margins, pips smaller on 8, 9, 10 if needed; verify at the real hand size on a 360 dp phone, not only on the board.
   - **Court figures:** half figures, two-way (mirrored) as on real cards, with the letter and a small suit in two corners. **Draw them as our own original art** (a crowned king, a queen with a flower, a jack with a feathered cap, in the project's ink and paper palette). Starting points we own: the card room's courts (`design/games-yaniv/prototype-casino/src/deck-club.js`) and the Midnight set (`design/games-yaniv/prototype-third/`). Do not copy a commercial deck's figures. Vector drawn in code, no bitmap, keep the asset budget (condition: 4 MB total, today near 0).
   - **Joker:** a drawn jester (cap with bells, a face or mask, a diamond pattern) that reads as a joker at hand size. The score and the wild rule stay as they are.
   - **If the figures cannot reach "spectacular" with an Opus drawing, say so in the report and stop at stills: Pini decides about a stronger drawer. Do not ship weak art.**
2. **Build item C after Pini says yes to the stills** (the manager relays it): the new faces, plus the wheels as approved: `WheelWindow` one wheel per digit with no grey leading zeros, the hatched line under the numbers removed, a red window in the last 50 points. The wheels do not wait for the faces: build them now and the faces after approval.
3. **Tile pictures** (`redesign/GamesArt.kt`, `ArtYaniv`, `ArtAlias`): flowers, vignette, rings, hatch per the tile boards; the אליאס tile keeps the game name from the string key and must read at once as the game אליאס (Pini's request), never the box photo. Stills first only if the look changes beyond the boards.
4. **אליאס, what remains** (`FIXES-REMAINING.md`, "Session 2"): the setup screen words (E4), the paper review and end screens; `qa.explain forehead` exists. Add the scene names to `qa/run.sh` `gamesreview` for DevOps.
5. **G2:** one check that the store flavour never shows the old signpost games page.

## Rules

- No emulator or phone in the cloud: the proof is the `android` run (read only the `e: file` lines of a failure). Say plainly what is not tried on a phone.
- `i18n/strings.json`: add keys with a small script that reads and writes this file only (output to the same path, `ensure_ascii=False, indent=1`), never run a generator that takes this file as its output argument. Check for duplicate keys before every push.
- Sounds: CC0 only, registered in `licenses/sounds.md`, `python3 tools/check-sounds.py --strict` clean.
- Pini's other fixes arrive through `docs/handoff/2026-12-08-games-fixes-round/LEDGER.md` (the fixes-round session). A visual row there is yours; the rows G-12 to G-14 are the card front, the court figures and the joker above.
- Log line in `docs/STATUS.md` (three lines at most) and the row for this session; Monday item `3420549427`.
