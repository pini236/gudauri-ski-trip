# iPhone: the checkpoints (P3, L10 iPhone, build brief, 24.12.2026)

You are an Opus 5.6 builder. Pini decided (D2, D3): while a ski day is being recorded the app sends a short summary to our server about every 15 minutes and once at stop, each replacing the one before, so a recording lost with the phone still leaves what was skied. The Android client is merged on `main` and OFF (`DayCheckpoint.LIVE = false`); the server part is merged and NOT applied live; the policy text is merged and not deployed. You build the iPhone twin; nothing goes live from you. Reports go to the manager (`session_01SJ69hvPgsv988fpVSzFq8z`), English, at most ten lines and a link.

## Read first
`docs/STATUS.md`; `docs/handoff/2026-12-24-dayrec-checkpoints/APP-RULES.md` (the client rules, including the identity rule at the end, architect follow-up 13: you follow them to the letter); `server/CONTRACT.md` dayrec section; architect follow-ups 8, 10 and 13 in `docs/ARCHITECTURE.md`; `docs/handoff/2026-12-24-dayrec-never-delete/DECISIONS.md` (D2, D3, P3, the L10 notes at the end); the Android reference on `main`: `app/android/.../dayrec/upload/Checkpointer.kt`, `DayCheckpoint.kt`, `CheckpointBook.kt`, `CheckpointerTest.kt`; the iPhone light-upload worker: `app/ios/Packages/GudiCore/Sources/GudiDomain/DayUpload/*` and `app/ios/Gudi/DayRec/Upload/DayUploadCenter.swift`.

## Scope
1. While a recording is open, every 15 minutes (a timer on its OWN queue, never the recorder's), build a READ-ONLY snapshot of the day file (no lock, no write in the recorder's folder, a half last line dropped), the same summary the final uses, with `health.end = running`, and send it with `dayrec_day_put`; only if the summary changed since the last send; once at stop the final summary with its real end. Same `rec_id` for the checkpoints and the final.
2. All rules of APP-RULES (answers table, no retry bursts, `rate_limited` stops checkpoints for the day, `bad_shape` stops them for that recording only and the final still goes once, nothing after the final or after a delete, `dayrec_config` summary:true first) and the identity rule: the anonymous identity is created by the upload worker only, when the FIRST checkpoint is due, never at record start or app open, never by the recorder; offline or rate-limited sign-in: skip that checkpoint, try at the next, no retry loop.
3. OFF by one constant, like Android (`LIVE = false` equivalent): without it a build from `main` would send `running` to the live server before the server step. A test fails if the constant is on while the fixtures and rules are not all green.
4. Shared fixture `tools/fixtures/dayrec-summary.json`: it has two lists, `cases` and `running` (Android owns the file, read only for you); your logic tests must run BOTH lists in `GudiDomain` (Linux). If a shared fixture must change, stop and report: the manager assigns it.
5. The recorder is untouched (`DayRecorder.swift`): a test that the checkpoint code never writes in the recorder's folder and never holds anything the recorder waits for; a test that the day file is byte-identical with checkpoints on and off. Say plainly in the report what happens when the app is suspended in a pocket with background location (what you can prove and what you cannot); nothing on a device.
6. `docs/PARITY.md` row for the checkpoints on iPhone.

## Not yours
`DayRecorder.swift` and every recorder file, list files (`MyDaysV2.swift`, `MyDaysRules.swift`: the days-by-date lane), the gap analysis files (L6i is on them), `i18n/strings.json` (this job has no screen), `server/` (read only), `app/android/`, `site/`, `docs/PRIVACY.md`. Nothing live: the live server step waits for Pini's word and the architect's re-read of the real migration. Nothing to Apple or TestFlight from you.

## Proof you owe
`iOS` push run green (Linux logic tests and the app build; the app tests run on `main`), both fixture lists pass, the byte-identical-day-file test, the identity rule test (created once at the first due checkpoint, offline and rate-limited skip with no loop, the recorder never calls it). Say what is mock data. Not on a device.

## Branch and merge
Branch `claude/dayrec-checkpoint-ios`, from `main`. Merge `main` in before every CI run. The Mac runner takes at most two iPhone branches at once: L6i (the gap port) is the other; dispatch no manual Mac run without telling me. You push to the branch only; the manager merges.
