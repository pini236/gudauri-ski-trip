# Design review: iPhone batch 15 (I3i runs-button opening flight, Release app shots)

Reviewer: design reviewer session, 2.12.2026. Read only, no code changed. (Committed by the manager from the reviewer's message: the reviewer's session cannot push to `main`.)
Flight: run 46836055077 (`shell-shelffly-he-day` 90 ms, `shell-shelffly2-he-day` 250 ms, `shell-shelffly-en-night`, `shell-shelf-he-day` landed). Release: run 46825972851 (`release-he-first`, `-he-settled`, `-en-first`, `-en-settled`). Spec: `design/handoff/2026-11-27-redesign-run-button-v4/` "The opening".

## Verdict: flight GO; Release shots NO-GO on one fix (H1)

## The flight, against the table

- **90 ms:** the bar ("Menu", record, glass) has sunk and faded (0 to 140, ease-in); the button's surface is mid-travel, already wider than the button and rising toward the strip; its content is gone (fades by 60% of the way; with the curve 90 ms is about there). No chips or cards yet (they start at 140 and 160). Night (en) the same with the night surface.
- **250 ms:** the panel has landed at the strip's place and size (left/right 12, radius about 22); the strip's row and ticks are not in yet (they start at 270): correct. Chips are in, about at full rise; the centre card is in with the side cards still fading: centre first, as the table says.
- **Landed** (`shell-shelf-he-day`): strip, chips, cards as in the approved shelf.
- Not shown in stills: reduced motion (150 ms cross-fade, no travel) and close (280 ms plain reverse). Accept on the builder's word; Pini sees both on the device. A plain reverse on close is right (the spec has no ticks falling back).

## Release app

- `release-he-settled`, `release-en-settled`, `release-en-first`: the real Release shell, same as the QA shell (pill, Kobi tag, picture/live and location buttons, dock with "Runs 28", record). Good: nothing from the DEBUG paths is missing on the main screen.
- **H1 (fix). The first-run hint's spotlight is mirrored in Hebrew.** `release-he-first`: the hint says "the mountain in a picture or a live model... switch between them here", but its spotlight cut-out sits at the right edge of the screen, half off it, over empty mountain, while the picture/live button is on the left (and stays dimmed). The spotlight must sit on the picture/live button; check every hint step in he (RTL) and en.
- **Check:** `release-en-first` shows no hint at all. Manager: expected, the Release shot run installs once and runs he first, so the hints are already consumed (DevOps now reinstalls before each language).
