# P1: the app never deletes a recording (Android and iPhone builders)

Read first: `docs/STATUS.md`, then `docs/handoff/2026-12-24-dayrec-never-delete/BRIEF.md` (the verified facts and the architect's verdict). This file is your task.

## Why

Pini, 24.12.2026: "a recording must never be deleted by the app, in any circumstance." Since 27.11.2026 (handoff `docs/handoff/2026-11-27-redesign-my-days/`, P.23) the app deletes a day that just ended with no descent of 20 m or more inside the resort, because the days list filled with test days. That is reversed. Pini approved building this fix, branch only, **no store upload, no TestFlight, no deploy**.

## Scope (both platforms)

1. Remove the automatic deletion of a just-ended day with no real descent. The day stays in the days store and in the list like any other day. It opens in the state a day with no descents already has (the mountain behind, no lines). Nothing that says "not saved" may remain on the screen.
2. Remove every other automatic delete of a recording, found by an audit (grep every delete of a day file, its result file, its moments file and its upload mark). List them all in your report, with file and line, and say which you left because the user chose it (days list swipe, delete button, "delete all") and why.
3. A delete the user chooses stays. Uninstall and cleared app data cannot be prevented.
4. Do not change what the uploader sends: it already sends every finished, non-cut day. These days will now be sent too; that is intended.
5. Do not edit the recorder: `DayRecService.kt`, `DayLog.kt`, `DayEngine.kt`, `DayAnalysis.kt`, `DayRecorder.swift`. Do not touch `server/`, the policy, or `i18n/strings.json` (leave a string that becomes unused; if a new or changed sentence is unavoidable, stop and send the proposed text to the manager, who takes it to Pini).

## Android (`app/android/`, branch `claude/dayrec-keep-android`)

- `redesign/DayMountain.kt` (`unsaved`, its `LaunchedEffect` delete, `DayUpload.deleted(context)`, `notSaved = unsaved` at the sheet call).
- `dayrec/DayRec.kt` `cancel()` called from `redesign/LiveDay.kt` (`FarSheet` `onSample` and `onDismiss`): stop the recording and keep its file; the navigation stays as it is.
- `redesign/KeepRules.kt`: keep the rule code (it may be reused to group days without descents later) but stop using it for deleting; say so in its comment.
- `qa/run.sh` asserts the log line `redesign day not saved`: change it to assert the day stays, and add a step for the far-sheet case if the emulator can reach it.
- Checks before the push: `./gradlew :app:testPreviewDebugUnitTest :app:assemblePreviewRelease` where the SDK exists, otherwise the `android` workflow on the branch; the `android-qa` part that has the day scenes (manual run on the branch, `auto` picks it).

## iPhone (`app/ios/`, branch `claude/dayrec-keep-ios`)

- `Shell/ShellDayEnd.swift` `settle()`: no `DayStore.deleteDay` for a day with no real descent; the `.unsaved` end state is never produced and its screen is removed or unreachable (see the callers in `Shell/ShellView.swift`, `ShellState.swift`).
- `GudiDomain` `KeepRules` and its shared fixture stay (not used for deleting; comment it).
- The far case: the sheet (`DayStartSheets.swift` `DayFarSheet`, `ShellView.swift` around line 470) comes before the recording starts, so there may be nothing to delete. Confirm in code and report; if a recording can be dropped there, keep it.
- Do not touch `DayRecorder.swift`. There is no Swift compiler in the cloud: `ios.yml` on the branch is the compiler. Add or update the qa shots for the end-of-day screen of a day with no descent (`app/ios/qa/shots/`), and look at them.

## Report to the manager (a short message, the branch name, no merge)

Files changed; the audit list; the CI runs and their results; what you looked at in the shots; what is not proven (nothing here is tried on a phone); and what Pini can check on his phone: record a short walk, press Stop, the end screen opens with no "not saved", and the day is in the list; on Android, start a recording far from Gudauri, dismiss the "far" sheet, and the day is in the list.
