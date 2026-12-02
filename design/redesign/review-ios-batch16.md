# Design review: iPhone batch 16 (hint spotlight fix H1)

Reviewer: design reviewer session `session_017QrNw7nFaumJ4hZW4rcMnk` (message to the manager, 2.12.2026). Evidence: manual run 46858866337 (`shots=shell`, head `3150905b`), hint shots `shell-hint-<step>-<he|en>-day`, shelf flight shots.

## H1 (spotlight mirrored in Hebrew): fixed, GO

Every hint spotlight sits on its control and is mirrored correctly: `me` and `mode` left in he and right in en; `find`, `menu`, `rec` on the dock; `run` on a line. The shelf flight is unchanged and fine.

## H2 (bubble covers the lit control): NO-GO, fix needed

For `find`, `menu`, `rec` and `run` the bubble sits ON the spotlighted control (he and en): `find` hides almost the whole runs button, `menu` and `rec` show only an edge of the ring, `run` covers the lit point. A first-run hint must show what it names.

Rule: put the bubble above the target with about 12 pt gap (dock steps: above the whole dock); for `run`, on the side with more room. `me` and `mode` already do it right: use the same rule.

Manager note: probable cause is `HintOverlay.bubble`, whose `GeometryReader` lacks `.ignoresSafeArea()` (the hole and the dim have it), so the bubble is about 59 pt too low. The Release hint shots are taken after H2.
