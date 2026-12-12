# iPhone part I11a: retire the plain/dayrec split (decision 91, big task 1, release part 1)

English only; the repo is attached. Medium effort, Sonnet. Plan: `docs/handoff/2026-12-02-ios-i11/PLAN.md` (DevOps), architect ruling in `docs/ARCHITECTURE.md` (row "iOS I11 release plan", 2.12.2026, conditions binding). Process as before: branch `claude/ios-i11a` from `main`, manual `ios.yml` runs (`variant=dayrec shots=<at most two lists>`), the manager merges after a green run on the final head and the shots are seen. Register your session id in the STATUS row "iOS: I11a" before starting.

Goal: after this part the shell is THE app, with the ski day always on, one build, no flag, no variant. Nothing goes to Apple.

## Part 1, mechanical (merge first)
1. Fold `app/ios/project-dayrec.yml` into `project.yml`: `DAYREC` stops being a condition (see 3), `UIBackgroundModes: [location]`, `NSLocationTemporaryUsageDescriptionDictionary` (DayRecording), `NSSupportsLiveActivities`, the `GudiLive` Live Activity extension (bundle id, profile name `GUDI_PROFILE_LIVE`), the `Gudi/Resources/DayRec` folder, `MARKETING_VERSION: 1.2.0`, and the test target. Delete `project-dayrec.yml`. DevOps (`session_01B7WsKFuWhyvYcU9VQLfMRW`) edits the workflows and the `check-ios-*` scripts on your branch after your fold commit: tell them in one message when it is pushed; do not edit `.github/workflows/` yourself.
2. Remove `ShellFlag.on` and its gates (`GudiApp.swift` lines using it, `Meet/Reminders.swift`, `ShellView.swift`): the shell is always on. Keep the QA route parser (`ShellFlag.qa`) under a new name (`QARoute`, DEBUG only). **Check every `#if DEBUG` that the shell relied on: in a release build `ShellFlag.on` was false, so this is the first release build with the shell; list each DEBUG-only path you found in your report.**
3. Remove the dead `#if DAYREC` / `#else` / `#endif` blocks in a separate mechanical commit: keep the DAYREC side, drop the else side, and the condition in the test target.
4. Result must still compile and pass GudiCore tests; one manual run `shots=shell,runs` green, shots viewed (any one shell, one run card).

## Part 2, deletions (separate commits, after part 1 is green)
5. Write `docs/handoff/2026-12-02-ios-i11a/DELETE-LIST.md` first: every old screen file you propose to delete, the AUDIT.md row that marks it superseded (`docs/handoff/2026-11-30-ios-parity/AUDIT.md`), and how you know nothing reaches it any more (grep for the type name). **Delete only files the audit marks superseded** (old home, old shell screens, old run panel, old day screens replaced by the new ones). Do NOT delete: Sign in with Apple, swipe-to-delete meetups, `Reminders.sync` and its tap routing, the group's offline copy, `/j/` and `/join/` deep links, the games, `Bests.swift`, `DayRec/ReplayScreen`, the old 3D Metal map and 2D overview unless the audit row says the new stage covers them (A-098 and A-508 say they must not be lost until it does: if unsure, keep and list in the report).
6. Prune shot lists (`app/ios/qa/shots/*.txt`) of routes that point to deleted screens; keep every shot that covers the must-not-lose list, and add one for any item that has none (Sign in with Apple screen, meetup swipe-delete, join link, a game).
7. One manual run on the final head with the lists that cover these screens (two runs if needed), shots seen.

## Do not
Touch workflows, `docs/PRIVACY.md`, the Sentry or version/build-number work (DevOps and I11b), the Android app, or any design. Version is only `1.2.0` in the project file.

## Report
At most ten lines to the manager `session_01SJ69hvPgsv988fpVSzFq8z`: head sha, run ids, DEBUG-only paths found, files deleted and kept, what is not done. Update your STATUS row and add one log line (at most three lines) in your last commit.
