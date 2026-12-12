# Design review: iPhone batch 17 (hint bubble fix H2)

Reviewer: design reviewer session `session_017QrNw7nFaumJ4hZW4rcMnk` (message to the manager, 2.12.2026). Evidence: manual run 46867079399 (`shots=shell`, head `3ad7fc21`), hint shots `shell-hint-<step>-<he|en>-day`.

## H2 (hint bubble covers the lit control): fixed, GO

- Dock steps (`find`, `menu`, `rec`): the bubble sits above the dock with a gap and the lit control is whole, in he and en.
- `run`: the lit point is clear above the bubble.
- `me` and `mode`: as before.

Every hint bubble sits clear of its lit control in he and en. The final hints verdict for 1.2.0 follows after the Release shots (`ios-release-shot.yml` run 46876350891 on `06932335`).

## Release hints (ios-release-shot run 46876350891 on `06932335`): GO, final for the 1.2.0 hints

- en, first launch: step 1 (run hint), the lit point is clear above the bubble.
- en, settled shot: still inside the hints (step 5, picture/live), the switch is lit and clear (only the shot name says "settled").
- he, first launch: the runs step, the button lit and whole, the bubble above the dock, mirrored right.
- he, settled: a clean shell.

The real Release app shows the fixed hints in he and en; no further hint fixes.
