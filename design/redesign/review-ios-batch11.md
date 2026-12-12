# Design review: iPhone batch 11 (I10 final)

Reviewer: design reviewer session, 2.12.2026. Read only, no code changed.
Run 46800834976 (`shots=i10`, main `ab00a682`). Re-check of the batch 9 fixes.

## Verdict: GO on L1, L2 and the re-shots; one AX2 fix (AX1), small

## Fixed

- **L1.** `i10-shell-ru`, `i10-shell-ka`, `i10-pill-ru-day`: the lift and weather lines wrap to two lines, no "..." in ru or ka. The text is the same size as en (compared side by side), so it is acceptable; nothing shrank.
- **L2.** `i10-shelf-ru` ("Самый крутой / участок"), `i10-shelf-ka`: the highlight line wraps to two lines on the card.
- **Re-shots.** `i10-shell-ru` now shows the mountain. `i10-shelf-closed-ru`: head "Открытые · Закрыто · 28" whole, red "Закрыто" tag and "Закрыта" state on the card.
- **Run-done head at AX2.** `i10-rundone-en-ax2`: "One descent · saved" and "Tatra 2" start below the pill.

## Fix

- **AX1. At AX2 the primary button sits behind the dock at rest.** "Another descent" shows half under the dock (text crossed by it). Being reachable by scroll is not enough for the main action, and a button drawn behind the dock reads as broken. Pin the button row to the bottom of the card, above the dock, and let only the card's content (numbers, why-line) scroll; at AX2 the Film/Share pair may stay in the scroll if there is no room. If that is too much, at minimum end the card above the dock so nothing is drawn behind it.
