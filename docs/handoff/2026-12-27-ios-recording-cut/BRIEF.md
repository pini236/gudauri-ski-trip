# iPhone: recordings cut in the middle of a day (27.12.2026)

Status: NOT started as a build. Written by the manager session after Pini's `כן, להעביר למנהל` (27.12.2026 22:37 Israel, relayed
by `session_017QrNw6Tq35vF3hSzJQ5zcg`, `prev_id` shown; DECISIONS 26 item 37). For the NEXT iPhone version. Build 107 does not
carry it, and it does not hold back Android. No TestFlight, no store upload, no turning on the server save.

## What the data says (PostHog project 291066, Gudauri time, all 1.3.2 from the store; reported by the data session, not re-read by me)

Since 20.12: eight skiers, 22 recordings of 10 minutes or more. Android: 13 recordings of six skiers, every real start has an end.
iPhone: 9 recordings of two skiers have an end, 7 started a ski day and never sent an end.
- Four of the seven: `dayrec_start`, then `app_open` with `cold=true`, and no `dayrec_stop` of that recording (the app was closed in the
  middle and opened from zero). `1222618b` 27.12: start 12:46:38, warm open 13:53:37, cold open 13:53:59 (22 s after the warm one);
  `d74a7532` 24.12: start 09:55:13, warm 10:11:42, cold 10:12:30 (48 s later); `f335bce9` 24.12: start 09:55:41, warm 10:31:34,
  cold 11:40:05; `4a2d6a8a` 24.12: start 11:41:07, warm 13:06:52, cold 14:04:45.
- Three with no end and no sign of a close: `8141e550` (25.12 and 26.12), `3af03cbe` (25.12).
- No Sentry crash matches. Cause unknown: memory (a system kill leaves no crash report), a hang, or the user closing the app.
- Also: 6 of the 22 recordings stopped by themselves; two of the eight skiers opened the day story.

## What the code does today (read by me, `app/ios`, nothing run)

- `DayRecorder.swift`: at start (`init`) an unfinished day makes the state `interrupted`; `resume()` and `dismissInterrupted()` run only
  from the cut-day sheet (`ShellView.swift` `DayCutSheet`) when the person presses a button. Nothing continues by itself.
- `dismissInterrupted()` closes the day with `crash_recovery` and sends no `dayrec_stop`; `resume()` sends no event either.
- `dayrec_stop` is sent only from `stop(reason:)` (`DayRecorder.swift` line 202). A day that was cut never produces one.
- `Telemetry.swift`: the queue is in memory, at most 100 events, one try per batch; a batch that fails is dropped (`flush()` empties the queue
  before the request and has no retry). An event written while the phone has no signal on the mountain is lost.
- No relaunch support: nothing in the app asks iOS to start it again after a system kill (no significant-location-change monitoring, no MetricKit).
- Sentry (`CrashReporting.swift`): sessions are off (`enableAutoSessionTracking = false`); I did not check whether watchdog/memory-kill
  tracking is active in the version we ship, and no such event exists in Sentry.
- What was recorded up to the close stays on the phone (the day file is written as it goes). What is lost is the rest of the day and the end report.

## What Pini asked for (relayed)

1. Find out why the app is closed in the middle of a recording on the iPhone.
2. The recording goes on by itself after the app is opened again.
3. The usage reports are kept until there is signal.

## Pini's answers (27.12.2026, relayed, DECISIONS 26 item 37)

- A series of tests of recording on the iPhone, in a strong Opus 5.6 session.
- Going on after a cut should just happen: "it is supposed to just record, and that's all". So no canvas for it: the question sheet goes
  away when the cut day is recent and in Gudauri; today's sheet stays for an old cut day. The window and the other edge cases go to the architect.

## What this needs before any code (manager's reading, for the architect and Pini)

1. **Cause first, read only:** add reporting of how the app ended (MetricKit exit reasons: memory, watchdog, user), no identifying data;
   a Sentry look at watchdog events; a memory look at the live screen over a long day (3D map, Live Activity, the 30-second numbers pass).
   Without it fixes 2 and 3 treat the symptom.
2. **Going on by itself** (Pini: no design needed, see above). Edge cases for the architect: how old a cut day may be and still go on without asking (a recording the person ended by closing the app on
   purpose must not restart hours later); only inside Gudauri; what the person sees when it went on; Android does the same today
   (a sheet that asks), so the parity row in `docs/PARITY.md` changes with it. Location permission as it was granted (when in use
   or always) decides if it can run in the background after a reopen.
3. **Keeping events on the phone until there is signal is a contract and privacy matter: architect review (CLAUDE.md rule 11)** and, if it
   changes the text of `/privacy` (events stored on the phone and sent later), Pini's approval of the text. Android's queue should be checked
   for the same gap. Events carry no position; their storage on the phone is not new data.
4. A missing `dayrec_stop` after `crash_recovery` / resume is a measurement gap in `docs/GROWTH.md` (the contract): the end of a cut day is
   not reported at all today.
5. Linux tests for the rules (age limit, which states go on by themselves, the queue file), one Mac run for the screens, no store upload.

## Builder brief (ready, the session is NOT opened: it opens on Pini's word in the manager session)

Model: Opus 5.6, high effort (Pini). Branch `claude/ios-recording-cut` from `main`. Area: `app/ios/Gudi/DayRec/DayRecorder.swift` and what it
needs, `Gudi/App/Telemetry.swift`, `Gudi/App/CrashReporting.swift`, `Packages/GudiCore/Sources/GudiDomain/DayRec/` rules, tests, a PARITY row;
NOT the list by date, the mountain picture, strings, shared fixtures, `server/`, `.github/workflows/` (DevOps). No Swift compiler for the app
in the cloud: Linux tests for the rules (`swift test --package-path app/ios/Packages/GudiCore`), the Mac only through ONE manual run that the
manager dispatches on the builder's ask; no TestFlight, no store upload, the checkpoint switch stays OFF.

**UPDATE 28.12.2026 (00:00 Israel): step 1, the series of tests, was DONE by another session at Pini's ask (tests only, no app code): `docs/handoff/2026-12-27-ios-recording-check/REPORT.md`, tests `RecordingStressTests.swift`, `RecordingCheckTests.swift`, `RecordingCheckUITests.swift` on `main`. Read the report first. The builder starts at step 2 and does not redo step 1; the tests named `testToday*` pin today's behaviour, so a fix must change them. The report's suggested order for the fixes: (1) report how the last run ended and events for going on and closing a cut day, (2) `Keep recording` really restarts the hour, (3) permission lost while recording is said and the day stays open (new text and screen: canvas first), (4) ignore a reading older than the start, no stop at the first reading after a hole, decide on weak and stuck GPS, (5) end an old Live Activity at launch, (6) analyse only the new part of the day. Cause of the four cuts: still NOT proven.**

Work, in this order:
1. **The series of tests (Pini's ask), before any fix (DONE, see the update above; kept for the record):** (a) Linux rule tests for the cut-day state: a day cut at many places (cut mid-line,
   with and without a closing line, before the first point, a second cut after a resume) reads to the last whole point and is offered or
   resumed as designed; (b) an app test on the simulator that records a synthetic Gudauri day from `tools/fixtures/dayrec-logs` through the
   location simulation, ends the process at several moments (`simctl terminate`), opens again and checks what the recorder state is and that
   the file only grows; (c) a long-day memory test: a synthetic 8 hour recording at one reading a second with the live screen, and the
   numbers and feed passes running, measuring memory growth (`XCTMemoryMetric` or footprint); (d) a telemetry test: events written with no
   network, the app ended, the next start.
2. **Find the cause of the closes:** report how the app ended (MetricKit exit reasons, no identifying data), check Sentry watchdog tracking,
   read the memory result of 1c. A finding with evidence, not a guess, back to the manager before the fix.
3. **Go on by itself after a cut** inside the window the architect sets (same Gudauri date, a short while old, permission still given, not ended by
   the person), with today's sheet for older cut days; `resume` and the close with `crash_recovery` report a `dayrec_stop` or a new event so the
   measurement has no hole (change to `docs/GROWTH.md` through the architect).
4. **Keep events on the phone until there is signal** (a small file queue with a size and age limit, no position in any event), only after the
   architect's reading; check the same gap on Android and write it down (ROADMAP), do not fix Android here.

## Owner and state

Not registered to a builder session yet: opening one needs Pini's word in the manager session, after the architect's reading and
the canvas. Row in `docs/STATUS.md`: "Dayrec: iPhone cut recordings (R34)".
