# Server for checkpoints (P3, server part only), 24.12.2026

Owner: a server builder (Opus 5.6), branch `claude/dayrec-checkpoint-server`, branch only. **NOTHING is applied to the live project** (no migration, no function deploy, no switch change): the live apply is Pini's word after the architect re-reads the real code. Read first: `server/CLAUDE.md`, `server/CONTRACT.md` (dayrec section), `docs/handoff/2026-12-24-dayrec-never-delete/DECISIONS.md` (D2, D3, P3) and the architect's verdict, follow-up 8 in `docs/ARCHITECTURE.md`.

## What the apps will do later (not your job, for context)
During a recording the app sends the same summary that it sends at the end, every 15 minutes and once at stop, **only if it changed**, under the **same `rec_id`** (a re-send replaces the row, `dayrec_day_put` is already insert-or-replace). The summary has no coordinates and no clock times. No new data type reaches the server.

## What you build
1. Allow-list: `health.end` accepts a new value `running` (additive; every existing value and every existing fixture case keeps passing). Update the allow-list file `dayrec_allow.mjs` (and its Deno tests) and the fixture `tools/fixtures/dayrec-day.json` with cases for `running`. (The app-side mapping fixture `tools/fixtures/dayrec-summary.json` belongs to the Android checkpoint builder later: do not edit it, tell the manager what it must add.)
2. A **per-user put cap** of about 150 `dayrec_day_put` calls a day (replacements cost no quota today, so a checkpoint loop could otherwise run unbounded): a new counter, a clear error (a new code, `rate_limited` reused if the contract allows, your proposal), constants in one place. The existing quota (6 new recordings a day, 60 a season, 500 global a day) is untouched. Check the arithmetic: a six-hour recording is about 25 puts, so six recordings fit under 150.
3. Contract: `server/CONTRACT.md` dayrec section (the `running` value, the cap, the client rule: **a client treats `bad_shape` as stop for that recording**), `docs/GROWTH.md` rows if the event contract changes (the `dayrec_upload` events: add what the architect needs, no coordinates, no recording id).
4. A new migration file only if the cap needs one (never edit an applied migration). Tests: Deno and pgTAP locally (`server/test.sh --fresh`) and the `server` CI job green.
5. Safety: the switch (`private.limits() ->> 'dayrec_summary'`) still gates everything; old app builds must keep working unchanged.

## Report to the manager
Branch and commit, the diff summary, test results, the exact list of files that the **live** apply would change (function files and migration) and a rollback, the questions for the architect re-read, anything not proved.
