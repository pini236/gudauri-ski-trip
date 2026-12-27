# iPhone ski recording: what was checked (27 to 28.12.2026)

Asked by Pini. Tests only: no app code changed, nothing sent to TestFlight or the store. Input for R34
(`docs/handoff/2026-12-27-ios-recording-cut/BRIEF.md`), whose files were not touched. `DayRecorder`, `DayStore`, `DayJournal` and `IdleWatch`
are the same in 1.3.2 (build 103) and in `main`, so the recorder findings hold for the store version too.

**The cause of the four cut recordings is still not proven.** What the checks rule out and leave open is in "The cause" below.

Evidence: simulator run 52186389403 (manual, green, debug build, iPhone simulator, English); Linux logic tests (742, 0 failures).

## 1. Seen in the simulator (the running app, real buttons, simulated location)

| Check | Result |
|---|---|
| Six trips to the background, then 45 s in the background | PASS: still recording, 30 more readings reached the disk (it writes every 30 s) |
| 40 s with the screen locked | PASS: 32 more readings on the disk |
| App killed in front, opened again | PASS: 136 readings before and after; the "day was cut" sheet; "Go on" adds to the same file |
| The same, closing the day instead (app test) | PASS: 120 of 120 readings, closed |
| 500 background flushes in a row (app test) | PASS: one file, 500 of 500 |
| Cut day of 8 hours opened | PASS: the sheet is up 8 s after launch, 16 s with the live 3D model (1 hour: 8 s) |
| Memory | PASS: 82 MB in a new recording, 84 at 1 h, 115 at 8 h, 141 at 8 h with the 3D model; no growth in 30 s of each |
| Processor, recording page up | **FAIL (load grows with the day)**: 48% of a core in a new recording, 71% at 1 h, 130% at 8 h, 117% at 8 h with the 3D model. The screen still answered (0.1 to 0.6 s) |
| Location permission taken away while recording | **FAIL**: 0 readings in the next 35 s; the page still says "Recording", keeps the last speed (20 km/h) and says only "Weak GPS signal" |
| "Go on" when the permission is gone | **FAIL**: the cut day is closed and a NEW recording is offered; two files for one day |
| Live Activity after a kill | **FAIL**: still in the Dynamic Island with the app gone, as if it records |
| GPS that repeats one place (app test) | **FAIL**: stops at exactly 60 min, whatever the skier does |
| First reading over an hour old (app test) | **FAIL**: accepted, and the day stops at the second reading |
| No reception from start to stop (app test) | PASS: the recording is kept, closed, with 0 readings |
| Poor accuracy (1,500 m, 90 m) (app test) | Written as they are; an invalid one (negative) is dropped |

Also seen: "On the 158744075 lift", a map id shown as the lift's name.

## 2. Checked in the logic only (Linux tests on the app's own code)

- Killed at any byte of a write: every whole line is read and going on works. PASS. A kill loses at most 27 readings (30 s).
- 60 kills in one day, 2,000 flushes in one day: nothing lost. PASS.
- 8 hours with a phone's full digits: 5.8 MB; the 10 MB limit comes after about 14.5 hours. PASS.
- Stop by itself, phone at rest, 20 made-up GPS drifts for each error: 3 and 5 m, all stop at 60 min; 8 m, 18 of 20 stop, at 60 to 293 min;
  **12 m and more: none stopped in 5 hours**. One far reading starts the hour again.
- **Over 60 min with no reading, then one near the same place: stops at once with no notice.** With no reading at all it never stops.
- A cut day three days old is still offered, and "Go on" puts two dates in one file. Only the newest cut day is ever offered.
- Update: six days in the journal format of 1.3.2 are all found, their files are not touched by reading, and the cut one is offered. PASS.

## 3. Read in the code only (not run)

- **"Keep recording" on the stop notice only hides the notice** (`ShellDayLive.swift`: `kept = true`; nothing resets `IdleWatch`): the day stops anyway.
- The stop notice is only on the screen: no notification and no sound, so a phone in a pocket gets none. Near a lift the page does not show it.
- `resume()` checks the permission but not whether the location is precise.
- `resume()` and closing a cut day send no usage event, so the end of a cut day is not in the data.
- The whole day file is read and analysed every 30 s while recording, also in the background; and read twice and analysed every 5 s while the
  recording page is up. One such refresh took 0.2 s at 1 h and 1.3 to 2.3 s at 8 h (Mac, debug build).
- Results saved by 1.3.2 (analysis 2) are worked out again from the recording when a day is opened (analysis 3).

## 4. Needs a real iPhone

1. Update the store 1.3.2 to the new version over several saved days, one of them cut: every day, its numbers, the cut sheet. **Not done here at all.**
2. A 5 to 8 hour recording in a pocket, mostly locked, opened now and then: does the app stay alive, battery, heat. Also with the 3D model.
3. A system kill for memory or for a stuck screen: the simulator has neither.
4. Real GPS on a lift, in a building and in a pocket: does it freeze or drift (section 2).
5. Turning location off, and Precise Location off, in Settings in the middle of a recording (the simulator's reset is not the same act).
6. The Live Activity after closing the app: how long it stays. "Keep recording" at 58 minutes without moving.

## The cause of the cuts

PostHog, read again: the four recordings of the brief are confirmed. In two of them the app started from zero 22 and 48 s after it came back to the front.
- Memory: no growth seen here, and the numbers are low. Less likely, not ruled out (short runs, no real memory pressure).
- The heavy recording page: real, and grows with the day. But one cut came after only 17 minutes, when the load is still small, so it does not explain all four.
- Sentry `GUDI-IOS-8` (1.3.2, iPhone 11, low power mode, 26.12): the app was ended with a stuck main thread about 10 s after launch. It was in
  Israel, at none of the four times. It shows that such an end does happen in this version.
- The person closing the app, or the system: the data cannot tell. Reporting how the last run ended (brief, step 1) is what will.

`8141e550`, 27.12: the second recording stopped after exactly 60 min, so it never left 30 m of its first reading. A stuck GPS, an old first
reading's place, or a person who sat: the data cannot tell.

## Suggested order for R34 (the manager and Pini decide)

1. Report how the last run ended, and events for going on and closing a cut day.
2. "Keep recording" really starts the hour again.
3. Permission lost while recording: say so, and keep the day open when it comes back.
4. Ignore a reading older than the start; do not stop at the first reading after a hole; decide on weak and stuck GPS.
5. End an old Live Activity at launch.
6. Work out only the new part of the day, not all of it every 5 and 30 s.

## The tests

- `RecordingStressTests.swift` (16) and `GudiAppTests/RecordingCheckTests.swift` (7) run as usual. Names with `testToday` pin a finding as it is
  today: the fix must change them.
- `GudiUITests/RecordingCheckUITests.swift` is by hand: add the line `# recording-check` to `app/ios/qa/a11y-screens.txt` (and leave one or two screens
  there, the step has 15 minutes), run `ios.yml` with `shots=nav`; results and small pictures are in the log's "scanned" lines.
