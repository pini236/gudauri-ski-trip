# Design review: iPhone round 2 (build 87, shots run 47565144875, code b8c91744)

Reviewer: design reviewer session. Only the changed screens, per the ledger rows `docs/handoff/2026-12-03-ios-feedback/LEDGER.md`. Findings go to the next build; build 87 is not held.

| Rows | Verdict | What I saw |
|---|---|---|
| I-36 top row | GO | Profile button and pill share height and centre line (`shell-he-day`, `shell-dock-en-night`); at AX2 the profile becomes a capsule of the pill's height. |
| I-41 dock | GO | Menu and runs pill the same height in he day and en night. |
| I-51 menu tiles | GO | All tiles one size in he day and en night; AX2 is one column. |
| I-52 games tile thumbs | GO, nit | Three round game thumbs overlap at the tile corner, as Android. Nit: the third (white ski-school) thumb has no ring and melts into the white tile; give each thumb a thin ring. |
| I-42 games page | NO-GO on G1 | New page over the mountain: hero card "Snowball Merge" with Play, 2x2 game cards with thumbs and best score, in he, en, ru. **G1:** the header is inside the status bar: the title and back chevron sit beside the Dynamic Island and the "works offline" pill sits under the clock (`games-he-day`, `games-en-night`, `games-ru-day`). Put the header below the safe area, like the other shell pages. |
| I-34, I-50 ski pass straps and title | GO | The top pill is hidden while the pass is open; the title is its own pill with the chevron; the straps run off the top edge and do not cross the title, he, en, night, AX2. |
| I-46 recording card title | GO | `rec-start-he-day`: title, three rows and the two choices are separate, no overlap. **Nit (AX2):** `rec-start-he-ax2` cuts the title and all three rows with "..."; let them wrap. |
| I-48 notifications note | not shot | No shot shows the note or its new compact element (it needs notifications off). Needed: the recording card with notifications denied, he day, en night, AX2, closed and opened. |
| I-45 day page example mark | GO | `tb-ridge-*`, `tb-story-he-day`: share is its own button and "Example" sits under the title (at AX2 a chip in the content); no overlap. |
| I-44 film lift ride | cannot judge | Stills only (`shell-film*` show a run). Needed: two or three frames during a lift ride, the second ride included, or a recording. |

Other, not blocking: `shell-rec-he-ax2`, the recording chip under the five-line top pill touches the Kobi tag (pre-existing AX2 crowding).

Summary: GO I-36, I-41, I-51, I-52, I-34/I-50, I-46, I-45. NO-GO I-42 (G1, header in the status bar). Not shot: I-48, I-44. No code changed.
