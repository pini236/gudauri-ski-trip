# Launch feedback ledger (opened 9.12.2026)

**The single place for every report that comes from the Israeli WhatsApp and Telegram skier groups after the app link is posted (planned 10.12.2026).** Pini forwards each report to the intake session (Sonnet, medium, standing role). The repo is the source of truth; the Monday board "תקלות ומשוב מהקבוצות" (id `5109775979`, https://pinizolberg-company.monday.com/boards/5109775979) is the view for Pini.

iPhone-only reports are also routed to the iPhone ledger (`docs/handoff/2026-12-03-ios-feedback/LEDGER.md`, new rows from `I-69`, kept by `session_017QrNw9sUvEsMPfsmB5bPTZ`); the row id is noted in the "Routed" column. That ledger is never edited from here.

## Rules

1. **Write down as received.** Quote the user's words (translated to English if Hebrew, short). Then echo to Pini in one or two Hebrew lines.
2. **No personal details, ever.** Group = the group's name only. No person's name, phone, username or any identifying detail, in the ledger or on the board.
3. **De-duplicate** against earlier rows: a repeat adds a count to the existing row's "What" cell (for example "+1, 10.12"), it does not make a new row.
4. **One clarifying question at most**, only when the report cannot be routed without it. The most useful are platform and version (Android: Settings, About; iPhone: Settings, About).
5. **Severity.** `blocker`: crash on launch or repeated crashes, cannot open the app, cannot join a group, data loss, a wrong or broken store page or link, anything about privacy or account deletion. `high`: a main feature broken for many. `normal` and `low`: the rest.
6. **Routing.** A blocker goes to the manager (`session_01SJ69hvPgsv988fpVSzFq8z`) at once. Everything else goes in one short digest per day or when Pini asks. Android, server, site and store items go to the manager with at most ten lines and the ledger row; the manager opens a builder session on its own branch and merges after CI is green; a new store version is Pini's gate. iPhone items go as a message of at most ten lines to the iPhone fixes intake session.
7. **States** (open until `verified`): `new` > `triaged` > `sent to owner` > `fixed in a branch` > `in a store build` > `verified`; or `will not fix` (with the reason).
8. The intake session never edits app or site code, never deploys, never contacts users or posts anywhere, never changes store settings.
9. The board is updated the same minute as the ledger (item title in Hebrew, detail updates in English).

## Rows

| Id | Date | Group | Platform | Version | What was reported | Steps | Severity | Owner area | Routed | Status | Board item |
|---|---|---|---|---|---|---|---|---|---|---|---|
| L-1 | 12.12 | WhatsApp group (first) | unknown | unknown | "Amazing! Only thing: when you open Food and drink in the village, the map is stuck and cannot be moved, so places get cut off" (Hebrew, paraphrased, via manager) | Open the menu, Food and drink, village tab (tab not confirmed) | normal | unknown (Android or iPhone) | not routed: waiting for platform, version and tab; repo check: movable food screen is in main on both apps, the village tab is a fixed painted picture by design | triaged | https://pinizolberg-company.monday.com/boards/5109775979/pulses/3433132673 |
| L-2 | 12.12 | WhatsApp group (first) | Android (probable, from the video; unconfirmed) | unknown | "When I move to Kobi it does not move to it automatically, and it took me time to understand where it is" (Hebrew, paraphrased; the screen recording is not in the repo) | In the "longest" run shelf the Kobi card becomes selected, but the map keeps the previous route highlighted and the camera does not fly to Kobi; a tiny "Kobi" label shows at the top edge only later. Unclear if he means the Kobi run, lift or side | normal | Android (design/experience; same area as L-3) | with the manager; no builder until Pini approves on the canvas (rule 7). Root-cause guess (unverified): the shelf card sets its own selection without `pickKey`/`choose`, so the stage neither highlights nor frames it | triaged | https://pinizolberg-company.monday.com/boards/5109775979/pulses/3433125829 |
| L-3 | 12.12 | WhatsApp group (first) | Android (probable; unconfirmed) | unknown | "Quite critical: when I pick a lift from the list the screen seems to centre on it, but it is still very hard to understand which lift it is, unlike runs, which have names and are easy to follow" (Hebrew, paraphrased) | Open the lifts list, pick a lift | high (core use; the user called it critical; one report so far) | Android (design/experience; check iPhone for the same) | with the manager; canvas first. Root-cause guess (unverified): selecting a lift only calls `frameLift` (camera) in `LiveMountain.kt`; unlike runs (`choose`/`pickKey`) it draws no highlighted line and no name label on the stage | triaged | https://pinizolberg-company.monday.com/boards/5109775979/pulses/3433133234 |
