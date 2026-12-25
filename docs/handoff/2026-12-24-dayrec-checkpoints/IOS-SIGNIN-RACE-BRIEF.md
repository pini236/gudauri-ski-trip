# iPhone sign-in race in `ServerClient` (build brief, 25.12.2026)

You are an Opus 5.6 builder. The architect's verdict is `docs/ARCHITECTURE.md`, **follow-up 14 (24.12.2026): GO with changes**. Read that paragraph first; it is the spec. Reports go to the manager session (`session_01SJ69hvPgsv988fpVSzFq8z`) in English, at most ten lines and a link to a file.

## The problem (read in code, not reproduced)
`Packages/GudiCore/Sources/GudiDomain/Server/ServerClient.swift` does not serialise its read-then-write paths on the stored session. A group join racing the anonymous sign-up can make two identities, and two refreshes with one refresh token make the second answer `invalid_grant`, after which the app signs the person out. It exists today in the finished-day upload, and the dayrec checkpoints (every 15 minutes while recording, OFF by `DayCheckpointRules.live = false`) make it likelier. **It must be fixed before the iPhone checkpoint flag is flipped.** Android has no such race: its one `Server` owns one `Auth` whose session methods are `@Synchronized` (`app/android/.../server/Auth.kt`); follow that shape.

## Scope (the architect's five points)
1. One serial owner (an actor or one lock) of the stored session for EVERY path that reads then writes it: anonymous create, sign-in, guest link, refresh and sign-out.
2. Refresh is inside it too (two refreshes at once send ONE refresh request).
3. A sign-in or join that comes after a guest was made LINKS that guest (the existing link path); it never drops or overwrites it, so the person keeps one identity and the rows already sent under it.
4. No network call while holding a lock that the UI thread can wait on (await inside the actor).
5. Tests with a fake client, on Linux in `GudiDomainTests`: two callers at once make one identity; a join started while the anonymous sign-up is in the air ends with one session; two refreshes at once send one refresh request; a sign-out during a refresh ends signed out.
No contract, policy, label or string change. Callers (`Gudi/DayRec/Upload/DayUploadCenter.swift`, `Gudi/Group/GroupService.swift`, `Gudi/Account/SignIn.swift`, `DayUploadClient`, `LiveServer`, `Sync`, `Realtime`, `TripSync`, `Groups`, `LiveGroupAPI`) keep their behaviour; change them only as far as the new owner needs, in small hunks.

## Rules
- You do not touch: `DayRecorder.swift`, the analysis files, the days-by-date files (`DaysByDate.swift`, `DatesList.swift`, `MyDaysV2.swift`, day page files: two other iPhone lanes are working there), moments files, `app/android/`, `server/`, `site/`, `tools/fixtures/*`, `i18n/strings.json`. Keep the checkpoint switch OFF (`DayCheckpointRules.live = false`): flipping it, like any server change, waits for Pini.
- **Mac runner:** two iPhone branches (A2 and step B of days-by-date) already use it. You are a third, so be sparing: the code you write is almost all `GudiDomain`, which the Linux logic job compiles and tests; push only when a batch is ready, never poll, never dispatch a manual run (ask the manager first). The App build job (Mac) runs on the push; if it is cancelled for lack of a runner, do not re-push to retry, tell the manager. Never read full CI logs: the failing step or the FAIL lines.
- Merge `main` into your branch before every push (`git merge --no-ff origin/main`; never `git reset --hard`).

## Proof you owe
All new and existing `ServerTests`, `DayCheckpointTests`, `LiveShareTests` pass on Linux; `iOS` green on the branch; say what was proved only with the fake client. Not on a device.

## Branch and merge
Branch `claude/ios-signin-race`. Push to the branch only; the manager merges after a green run and a diff check. This is authentication, so the architect may re-read the diff: leave the PARITY and doc notes ready; do not edit `docs/STATUS.md`.
