# Android: the checkpoint job (P3, L10, build brief, 24.12.2026)

You are an Opus 5.6 builder. Pini decided (D2, D3): while a ski day is being recorded the app sends a short summary to our server about every 15 minutes and once at stop, each replacing the one before, so a recording lost with the phone still leaves what was skied. The server part is merged and NOT applied live (`claude/dayrec-checkpoint-server`, migration `20261224210000_dayrec_checkpoints.sql`); the policy text is merged and not deployed. You build the Android client; nothing goes live from you. Reports go to the manager (`session_01SJ69hvPgsv988fpVSzFq8z`), English, at most ten lines and a link.

## Read first
`docs/STATUS.md`; `docs/handoff/2026-12-24-dayrec-checkpoints/APP-RULES.md` (the client rules, written by the server builder: you follow them to the letter); `server/CONTRACT.md` dayrec section; architect follow-ups 8 and 10 in `docs/ARCHITECTURE.md`; `docs/handoff/2026-12-24-dayrec-never-delete/DECISIONS.md` (D2, D3, P3, section 11); the existing light-upload worker in `dayrec/upload/` (`DaySummary.kt`, `UploadMark.kt`) and `tools/fixtures/dayrec-summary.json`.

## Scope
1. A job separate from the recorder that, while a recording is open, reads a READ-ONLY snapshot of the day file (no lock, no write in the recorder's folder, a half last line dropped), builds the same summary the final uses (`DaySummary`) with `health.end = running`, and sends it with `dayrec_day_put` about every 15 minutes (WorkManager periodic job or the existing worker's schedule) and once at stop; only if the summary changed since the last send.
2. Rules from APP-RULES: failures are dropped, no retry bursts; `rate_limited` stops checkpoints for the day; `bad_shape` on a checkpoint stops checkpoints for that recording only and the final is still sent once; a checkpoint never changes the final's upload mark; none after the final or after a delete; nothing sent unless `dayrec_config` says the summary switch is on (it is checked as today).
3. Shared fixture: `running` in ENDS but not CLEAN_ENDS in `tools/fixtures/dayrec-summary.json` (you own this file; the iPhone builder follows), new cases: running mid-descent, between items, with no result yet; update `tools/dayrec/summary.py` and its tests.
4. The recorder is untouched: a test that proves the checkpoint job never writes in the recorder's folder and never holds a lock the recorder needs. A QA step on the emulator (new function in `qa/run.sh`) that records with mock location, waits for a checkpoint against a stand-in server or a logged request, kills the app, and shows the checkpoint was made.

## Not yours
Recorder files (`DayRecService.kt`, `DayLog.kt`, `DayEngine.kt`), analysis files, list files, `DayMountain.kt`, `server/` (read only), `docs/PRIVACY.md`, `app/ios/`, `i18n/strings.json` (no new user text: this job has no screen). Nothing live: the live server step (migration then `api`) waits for Pini's word and the architect's re-read of the real migration.

## Proof you owe
Python reference and Kotlin tests pass the same cases; `android` green on the branch; the QA step shot or log looked at by you. Say what is only mock data and the emulator. Not on a phone.

## Branch and merge
Branch `claude/dayrec-checkpoint-android`, from `main`. Merge `main` in before every CI run (the shared `qa/run.sh` conflicts are resolved by the manager). Branch only; the manager merges.
