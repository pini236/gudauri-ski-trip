# Kill-survival proof for ski-day recordings (P2, build brief, 24.12.2026)

You are an Opus 5.6 builder. Pini's rule (D1): the app never deletes a recording; and (P2) a recording must survive the app being killed at any moment. P1 (no automatic delete) is merged on both platforms. Prove the second half with tests. Reports to the manager (`session_01SJ69hvPgsv988fpVSzFq8z`), English, at most ten lines and a link.

## Read first
`docs/STATUS.md`; `docs/handoff/2026-12-24-dayrec-never-delete/DECISIONS.md` (D1, P2, section 6 lane L9, section 11); `docs/handoff/2026-12-24-dayrec-never-delete/BRIEF.md` (what the recorder writes and when); `app/android/CLAUDE.md`.

## Scope (Android first; iPhone only logic tests that need no Mac)
1. Unit tests on the day-log reader: a log cut at any byte (a half last line, a missing closing line, an empty file, a file with only the header) is read up to the last complete line, never throws, and the day stays in the list. Use real recorded files from `tools/fixtures/dayrec-logs` and cut them at many offsets.
2. A QA step in `app/android/qa/run.sh` (a NEW function, not an edit of an existing one): start a recording with the emulator's mock location, let some points be written, kill the process hard (`kill -9` of the app process, not a clean stop), start the app again, and assert: the file is still there, it is readable to the last complete line, the app offers the cut day (existing `crash_recovery` behaviour), and nothing deleted it (P1). Repeat at two moments: during a descent and between descents.
3. If a test shows a real defect (a file lost or unreadable), STOP and report to the manager with the evidence; do not fix recorder files yourself.

## Not yours
Recorder files (`DayRecService.kt`, `DayLog.kt`, `DayEngine.kt`, `DayRecorder.swift`): read only, nobody edits them. No analysis files (`DayAnalysis.kt`), no list files, no `server/`, no `i18n/strings.json`. The iPhone kill test on a simulator is a later step (the Mac runner is shared); do not touch `app/ios/` now.

## Proof you owe
Tests green in `android`; the QA step green in the `android-qa` part you add it to (ask the manager which part before dispatching a run); say what was proved only on the emulator and mock location. Not on a phone.

## Branch and merge
Branch `claude/dayrec-kill-proof`. Merge `main` in before every CI run; the shared `qa/run.sh` conflicts are resolved by the manager at merge (new functions only). You push to the branch only; the manager merges.
