# Design review: iPhone batch 18 (feedback batch 1, `claude/ios-batch1` head `8c31665`)

Shots: ios.yml run 47113573216 (about-trip, trip, group, shell, dayrec), 168 files. Ledger: docs/handoff/2026-12-03-ios-feedback/LEDGER.md.
(Written by the design reviewer; committed by the intake session because the reviewer cannot push.)

| Item | Verdict | What I saw |
|---|---|---|
| I-13 season sheet | GO | shell-season-he-day, -en-night, -trip-he-day: ring, title and MTA line, two tiles with big numbers, no empty area. Ghost frames in standalone season-* are harness only. |
| I-12 weather (NowSheet) | GO on the sheet, entry not shot | Tabs, three heights with wind and new snow, closure chips, footnote. Code onWeather sets .weather. |
| I-9 about | GO | New sheet style, version, sources, privacy, licences. |
| I-9 settings pane | not shot | Needed: shell:settings he day, en night, AX2. |
| I-15 ski pass | NO-GO on S1 | Structure matches the Android reference. S1: in shell-skipass-he-day the top pill stays; the pass title and back chevron are drawn over the pill text and the lanyard crosses it. Hide the pill while the pass is open, as Android. (Fixed by I-34, `claude/ios-pass-overlap` 49baf4e7.) |
| I-28 trip form | cannot judge | liveContent only when embedded; all form shots use the old layout; trip-form-filled-he/-en-night/-ru are blank. Needed: shell form shots he day empty and filled, en night, AX2. |
| I-20 new group | not shot | group-new-he is the old form (harness). Needed: shell route, he day, en night. |
| I-32 record start | not shot | Needed: searching, found, far, L01, X02, X01, he day plus en night. |
| I-24 one top bar | not shot | dayrec harness hides the nav bar; open ridge, story, records through the shell (he day, en night, AX2). |
| I-23 location sheet | not shot | Needed: where-am-I ask sheet, he day, en night. |
| I-27 picture fill | GO | Mountain runs to the bottom under the shelf cards. |
| I-26 runs button night | GO | Dark plate, light text. |
| I-8 shelf motion | code GO | withAnimation 0.4 s ease in-out, off with reduced motion; ticks keyed by run key. Needs 2-3 mid-motion frames or a recording to judge. |

A1: account-he, account-en, account-guest-he are the old account design; if "כניסה" in the Me sheet opens it, add to the ledger.

Summary: GO I-13, I-12, I-9 about, I-27, I-26, I-8 (code). NO-GO I-15 (S1). Not shot: I-9 settings, I-28, I-20, I-32, I-24, I-23. No code changed.
