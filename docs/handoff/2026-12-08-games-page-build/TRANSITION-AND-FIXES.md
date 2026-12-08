# Android games: the cloth-rise transition and the design fixes, one session (manager, 8.12.2026)

Pini (8.12.2026): "I want a session for the transition and fixes on the new games." One session, Android first; this replaces the two-fixer split in `FIX-ANDROID.md` (read it for the finding lists Y, W, R, C, A, S, K; the source is `design/redesign/review-games-android.md`). The iPhone follows only after its own design review.

Session: `session_017QrNwAeY4ySMSgymoTNQ1e` (Y-FIX-A, switched to Opus 5.5 by Pini), branch `claude/games-fix-yaniv-android`.

## Base
Start by merging `origin/claude/games-page2-android` (P2-A, `eb8bcbd`, CI running): it carries the status rule, results hooks, continue and new-game front screens, and the אליאס tile card that now shows the game name. Then merge `origin/main`. Do not redo P2-A's work; it is cut off at the usage limit and will not continue.

## Scope, in this order (push to the branch after every item)
1. **The cloth rise** (ROUND2-BRIEF section 3, board `PL1`): opening Yaniv or אליאס from its tile, the game's cloth rises over the page (about 320 ms, from the tile's rectangle to full screen), back reverses it; reduce motion is a cross-fade; no new assets.
2. **Yaniv** (Y1 to Y5, W1 to W10, R1, R2, qa state `scored`): blockers first, W1 the number wheels as one tight drum per seat, then W2 (me first, the cream `אני` chip), W3, W5, W6, W7, W4, R1.
3. **אליאס** (C2 to C4, A1 to A5, S1 to S4, K1 to K5, the forehead screen, qa state `forehead`): K1 (no seconds number, the snowball's place on the slope is the clock), K2 (one huge `נכון`, small `דלג −1`), S1 (station marks at the row ends), then the shared family components.
4. **The tile pictures** (P2-A left them): the Yaniv and אליאס tile art to the design (flowers, vignette, rings, hatch), the light status bar C1, G2. The אליאס card shows the name (keep it).

Not in scope: the rules engines and their tests, results and status logic (P2-A did it), the real box picture, the site, the iPhone.

## Rules
- The bar is the canvas: open the boards next to your screen and match spacing, type, tilt, radius, colour and motion. No explanatory lines where the design can carry it.
- No new string without all four languages (אליאס: he and en); `python3 i18n/check.py`. No new measurement events; names and results are never sent.
- Usage: the account hit its 5-hour limit once today. Work alone, do not open agents, push every item, and do not poll CI.
- Checks: the `android` run on the branch (read only the FAIL lines); DevOps runs the `gamesreview` scenes afterwards, so keep the qa states `scored` and `forehead` fixed and silent.
- Report to the manager (`session_01SJ69hvPgsv988fpVSzFq8z`) at the end, at most 8 lines: head SHA, run ids, findings fixed, findings left with the reason, and what was not tried on a phone.
