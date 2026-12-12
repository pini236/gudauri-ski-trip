# Handoff: the iPhone adaptation (30.11.2026, big task 1, decision 91)

**Status:** designed, waiting for Pini (six yes/no questions on `IP00`). Builders start a part only after his answer (rule 7).
**Canvas:** https://claude.ai/artifact/8NrAKy97KWRj3JWcxx41yQ, page "iPhone: התאמות (30.11)" (version 103), boards `IP00` (summary, questions) and `IP1` to `IP9` (one board per topic, phones side by side, day/night switch). Source: `design/redesign/tools/ip_boards.py` (`--preview <dir> <assets dir>` writes plain pages).
**Scope:** only where the iPhone is a different platform. The approved Android look (canvas boards, `design/handoff/2026-11-2*`) is the spec; nothing here redraws it.
**Frame:** iPhone 15/16 Pro, 393 x 852 pt, Dynamic Island 126 x 37 at y 11, safe area 59 top and 34 bottom, display corner radius 55. Portrait only (as today).

| Part | Topic | Board | Plan part |
|---|---|---|---|
| [part-1-sheets.md](part-1-sheets.md) | Sheets and detents | IP1 | I3, I4, I6, I8 |
| [part-2-gestures.md](part-2-gestures.md) | Back swipe and gestures | IP2 | I3, I4, I8 |
| [part-3-haptics-names.md](part-3-haptics-names.md) | Haptics, long-press name, reduced motion | IP3 | I1, I3 |
| [part-4-live-activity.md](part-4-live-activity.md) | Lock screen, Dynamic Island | IP4 | I8, I9 |
| [part-5-dynamic-type.md](part-5-dynamic-type.md) | Dynamic Type | IP5 | I1, I10 |
| [part-6-system-controls.md](part-6-system-controls.md) | Pickers, keyboard, permissions, sign-in | IP6 | I5, I6 |
| [part-7-links.md](part-7-links.md) | Maps, SKIPASS, share, Photos | IP7 | I5, I9 |
| [part-8-safe-areas.md](part-8-safe-areas.md) | Safe areas | IP8 | I3 |
| [part-9-run-profile.md](part-9-run-profile.md) | Run profile in RTL | IP9 | I4 |

## Questions for Pini (IP00), with the recommendation

1. Sheets on the mountain stay ours (floating, concentric corners, edge-attached at full height); the trip date/time fields, the member menu and sharing use the system's. (yes)
2. No haptic on an ordinary tap; haptics only for a selection change, the end of the hold, save, error and long press. (yes)
3. Lock screen and island: no live speed; run sign, clock, day top speed and "סיום"; "הירידה שהרגע עשית" on the lift; a "נשמרה" card for 15 minutes after one descent. (yes)
4. Ticket office: Apple Maps directly (walking), not Google Maps. (yes)
5. SKIPASS: the in-app App Store sheet ("Open" when installed), no installed-app check. (yes)
6. Run profile in Hebrew: top at the right, as Android and the approved RK. (yes)

## Needs the architect (rule 11) before code

- "סיום" on the lock screen and in the island: a `LiveActivityIntent` (App Intent) that stops the recorder without opening the app (L05 said so; the current `GudiLive.swift` has no button and shows live speed).
- SKIPASS via `SKStoreProductViewController` (StoreKit, no `LSApplicationQueriesSchemes`).
- Saving to Photos add-only (`NSPhotoLibraryAddUsageDescription`, `PHPhotoLibrary` add-only access): privacy label and policy check.
- The stage camera with a sheet open (shared with the food map, FM).

## New strings for content (`session_019k19PuDmyzecDEFv7DGcdx`)

- iPhone wording of `app.ds_saved`: "נשמר בתמונות" (Android says "בגלריה"); a platform variant or a new key `app.ds_saved_ios`.
- Lock screen: "ירידה {n}", "מרבית היום {v} קמ״ש", "עוד כ-{n} דק׳" (minutes left on the lift). Everything else reuses keys: `app.rec_now`, `app.rec_probably`, `app.rec_stop`, `app.rec_on_lift`, `moment.last_descent.title.1`, `app.run_saved`, `loc.*`, `app.rec_cut_*`, `acct.later`, `app.sr_office_nav`, `app.skipass_app`.
- The Apple and Google buttons, the system alerts, the keyboard and the pickers are drawn and localised by the system.

## Honestly

Drawn in the design tool and checked by local render (Playwright, 393 x 852), not on an iPhone. System parts (alerts, keyboard, calendar, wheel, share sheet, lock screen, island) are approximations; the system draws them. The canvas holds at most 512 own files, so the 38 phone drawings are grouped into ten files (one per topic).
