# Store release night: Android and iPhone ready for upload by the morning (9.12.2026)

Pini, 9.12.2026 about 02:00 Israel time: "by the morning I want both Android and iPhone ready, including everything needed for the store upload."
Manager session: `session_01SJ69hvPgsv988fpVSzFq8z`. Target: everything below done by about 04:00Z (06:00 Israel).

## Decisions the manager made (Pini asleep; he can reverse any of them in the morning)

1. **The store version ships with the existing drawn court figures** (decision 107: the drawn figures ship now). The illustrator's three-line sample waits for Pini's choice; the full set goes into the next version. Nothing waits for it.
2. **iPhone version 1.3.0** (games). 1.2.1 build 89 is in Apple's review and its train may close overnight (error 90478 on a closed version), so the new build cannot be 1.2.1. Pini submits 1.3.0 after 1.2.1 clears, or cancels the 1.2.1 submission and submits 1.3.0 instead (his choice, in the checklist).
3. **The manager uploads the iPhone build to TestFlight** (`ios-release.yml`, manual, from `main` after the full `ios.yml shots=all` run is green on the same code) so the build is waiting in App Store Connect. **Nothing is submitted for review; Pini submits.** Android: CI builds `ski-store.aab` (release `android-store`); Pini uploads it to Google Play.
4. Nothing is run twice: the full runs and the store build start only when `main` holds the final code.

## Sequence and cutoffs (UTC)

| Step | Who | Done when |
|---|---|---|
| A. iPhone design fixes (IC1, IY1, IY2, IE1, IP1, IP3 and nits) | fixer `session_017QrNwAZwFwMzhxY27q1A1h`, branch `claude/games-ios-review-fixes` | `iOS` push run and `shots=games-review` green, looked at. **Cutoff 01:45Z:** merge what is green, drop the rest to a later build |
| B. Merge to `main`, iPhone version 1.3.0 in `app/ios/project.yml` (both targets), strings checks | manager | one commit, `main` final |
| C. Full runs on that SHA: `ios.yml shots=all`, `android-qa` (all parts), `android` dispatch (fresh `ski-store.aab` and preview), `tests` | manager | all started right after B |
| D. TestFlight upload | manager, `ios-release.yml` | only after the full iOS run is green on the same non-docs code; "Upload succeeded" |
| E. Store images: iPhone 10 per language (he, en, ru) with the games, Google Play 5 to 8 | `session_017QrNw9ZGYKofeQAVrtGSY9`, branch `claude/store-images-relaunch` | candidates on an artifact; Yaniv scenes shot after B |
| F. Store texts and the step page | `docs/handoff/2026-12-09-store-release/BRIEF-TEXTS.md` | paste-ready files and a Hebrew step page |
| G. Report to Pini | manager | build numbers, links, what was not verified |

## Rules for red

Never ship red: a red full run is fixed or the failing change is left out of the build, then the run repeats. The known red is `android-qa` `redesign5` (film memory, item 30, deferred by Pini): report it, do not hide it. Not on a device, not heard, no haptics felt: say so in the report.

## Final deliverables

- TestFlight build `1.3.0 (N)` processed, with the number in the checklist.
- `ski-store.aab` with its version (release `android-store`), the SHA it was built from, and the run links.
- Paste-ready texts (Apple What's New he/en/ru, reviewer notes, Google Play notes he/en/ru), images on an artifact, the checklist for Pini in Hebrew.
- STATUS, Monday, PARITY updated; log lines of at most three lines.
