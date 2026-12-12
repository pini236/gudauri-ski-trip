# iPhone rules ports R1 and R2 (pure logic, no screens, no simulator)

Architect table (30.11.2026, `docs/ARCHITECTURE.md`, "iPhone parallel build order"): R1 and R2 start NOW because they need no screen, no simulator and touch no shared file. Later iPhone parts (I4, I5, I6, I8) use these rules and do not re-port them. iOS never copies Android values: both clients read the same fixture.

## Pattern (every rule)
1. Read the Android rule file and its `*Test.kt` in `app/android/app/src/main/java/io/github/pini236/skiapp/redesign/` and `app/android/app/src/test/java/io/github/pini236/skiapp/redesign/`.
2. Put the test values in a shared fixture `tools/fixtures/<rule>.json` (look at `tools/fixtures/README.md` and `stage-geo.json` for the form; one fixture per rule).
3. Port the rule to Swift in `app/ios/Packages/GudiCore/Sources/GudiDomain/<Area>/` with the same names where it helps, plus a test in `app/ios/Packages/GudiCore/Tests/GudiDomainTests/` that reads the fixture. Check first that `GudiDomain` does not already hold the rule (Trip, Season, Meet, DayRec, Locate exist): do not duplicate.
4. Change the matching Android `*Test.kt` only so it reads the same fixture. No other Android change.
5. No `Package.swift` edit (SwiftPM picks folders up). No UI, no `AppModel`, no `GudiApp`, no files outside your folders.

## Verification
The Swift tests run only on GitHub: on push, the job "Logic (GudiCore) tests" on `ios.yml` (about 2 min, may wait in the Mac queue). Do NOT dispatch the simulator build. Android: the `android` workflow unit tests must stay green.

## R1 (branch `claude/ios-rules-r1`), mountain rules
Shelf (`ShelfRulesTest`, `ShelfV2Test`, `RunsButtonTest`), run card (`RunCardRulesTest`, `FilmRulesTest`), top pill (`TopPillModelTest`), lens (`LensRulesTest`), and `ChosenRulesTest` if it is a pure rule. Folders: `GudiDomain/Shelf/`, `RunCard/`, `TopPill/`, `Lens/`.

## R2 (branch `claude/ios-rules-r2`), day rules
Keep rule (`KeepRulesTest`, shared `min_descent_drop_m`), my days and records (`MyDaysRulesTest`, `DayListTest`, `RecordsTest`), story (`StoryRulesTest`), hints (`HintTimingTest`), day title (`DayTitleRulesTest`). Folders: `GudiDomain/MyDays/`, `Story/`, `Hints/`, `DayTitle/`. Skip anything `GudiDomain/DayRec/` already covers and say so in the report.

## Report (at most ten lines)
Rules ported (Android test to Swift test to fixture), anything skipped and why, CI run ids (GudiCore job and `android`), and any Android value that disagrees with its handoff (list, do not decide). Update your STATUS row id and add one log line (three lines at most) before the last commit. Never push to `main`.
