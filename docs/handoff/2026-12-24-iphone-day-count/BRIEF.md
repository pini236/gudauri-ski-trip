# iPhone: every day counts when its recording ends (W7, build brief, 24.12.2026)

You are an Opus 5.6 builder. Pini approved this on 24.12.2026 (W7): the iPhone must count every ski day when its recording ends, as Android does, and not only days whose story was opened. He was told that iPhone numbers may change because missing days come in. Reports to the manager (`session_01SJ69hvPgsv988fpVSzFq8z`), English, at most ten lines and a link.

## The problem (found by the summary-once builder)
On iPhone a recording enters the moments history (`MomentsBook`, `MomentsStore`) only when its STORY is opened (`DayEngine.story` is called only from the story screen and the old day screen). On Android it enters when the recording ends. So the end-of-trip summary misses every trip date whose story was never opened, and does not appear with fewer than 2 opened days; records, first colour and new runs are compared against less history than on Android.

## Read first
`docs/STATUS.md`; `docs/handoff/2026-12-24-dayrec-never-delete/DECISIONS.md` (D9, D10, W7, section 11); `docs/handoff/2026-12-24-trip-summary-once/BRIEF.md`; Android reference: `app/android/.../dayrec/Moments.kt` and `MomentsStore.kt`; shared fixtures `tools/fixtures/dayrec-moments*.json` and `tools/dayrec/` (read only).

## Scope
Make the iPhone add a finished day to the history once, when the recording ends and its analysis exists (and once, lazily, for finished days already on the phone that never entered it), in the same order and with the same rules as Android, so that the numbers equal what Android would produce for the same recordings. A day already counted is never counted twice (the `last_day` and `by_day` rules of the summary-once lane stay).
- Never while a recording is being made, never from the recorder: run it from the app's own path after the day ends or at app open, on a background queue. Do not touch `DayRecorder.swift`.
- Existing history files on phones must keep working: an additive field with a safe default, no migration that rewrites numbers already stored. State plainly in the report which numbers can change for a user who opened only some stories.
- Tests: `GudiDomain` logic tests (Linux) over the shared fixtures plus new cases, including: three days, only the last story opened; two recordings on one date; a day already counted; a cut day. If a SHARED fixture must change, stop and report: the manager assigns it (Android owns them, no Android session is open on it now). New iPhone-only cases may live in a new file under the iPhone tests.

## Not yours
Recorder files, list files (`MyDaysV2.swift`, `MyDaysRules.swift`: the days-by-date lane), the gap analysis files, `i18n/strings.json`, `server/`, `app/android/`, `site/`.

## Proof you owe
`iOS` push run green (Linux logic tests and app build; the app tests run on `main`), the equal-numbers test against the Android reference cases, and what Pini checks on his phone: record or have two finished days with stories unopened, open only the last, see the trip summary count both. Not on a device. Nothing to Apple or TestFlight from you.

## Branch and merge
Branch `claude/ios-day-count`. Merge `main` in before every CI run; the Mac runner takes at most two iPhone branches at once (the manager schedules). You push to the branch only; the manager merges.
