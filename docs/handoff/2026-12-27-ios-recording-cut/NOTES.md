# R34 builder notes: iPhone recordings cut in the middle of a day (28.12.2026)

Branch `claude/ios-recording-cut`, from `main` `0164aca`. Not merged. **Not compiled as an app yet**: the cloud has no iOS SDK, so the app files
were only checked for syntax. The logic is tested on Linux (750 tests, 0 failures, in a local Swift 6.0.3 container). Not on a simulator or a device.
**Why the four recordings were cut is still not proven**; nothing here claims to stop it.

## What changed, by the report's order

| # | Item | State |
|---|---|---|
| 1 | How the last run ended, and an event for going on | NOT built: `PROPOSALS.md` A, for the architect. Closing a cut day now sends `dayrec_stop` with `crash_recovery` and minutes: the contract already has it and Android already sends it |
| 2 | "Keep recording" | the hour without moving really starts again (`DayRecorder.keepRecording`); before, the button only hid the notice and the day still stopped |
| 3 | Permission lost in the middle | the day stays open and the readings are asked for again when it is given back; "Go on" without the permission, or without precise location, leaves the cut day as it is (it was closed and a second file began). Saying so on the screen waits for the canvas (`PROPOSALS.md` D); the flag `noPermission` is ready |
| 4 | Old first reading; stop after a hole | a reading older than the start (up to a minute) is dropped; of a hole at most 2 minutes count as standing still, so a day never stops at the first reading after a hole, nor without the notice first |
| 5 | Old Live Activity | ended when the app starts, and again when a recording begins |
| 6 | Only the new part of the day | partly, see below |

### Item 6

The analysis itself still runs over the whole day: its final pass smooths backwards from the last reading, so every new reading can change the
whole result. Working on the new part only means another algorithm on both platforms, and could not be proven equal to the fixtures. Skipped. Instead:
- the open journal is read only from where the last read ended (`DayJournal.Tail`). Same answer as a full read for every shared journal and at every byte
  of a damaged one (`JournalTailTests`). 8 h day, Linux debug build: 0.62 s for all of it, 0.001 s for 30 new readings;
- one analysis serves both the numbers and the painted day (there were two);
- nothing is worked out or painted again when no reading was added;
- with the app in the background the numbers are worked out every 5 minutes, not every 30 s.

So with the recording page open and new readings coming, the whole day is **still analysed every 5 s** (off the main thread; about 1.1 s for an 8 h day on
Linux, debug), and every 30 s with the page closed. A longer interval late in the day is possible, but the painted line would lag; not done.

## Files outside the three named in the brief

`DayLive.swift` (5), `RecordStart.swift` (3: the location card before going on, an existing card), `ShellDayLive.swift` (2: the button),
`DayRecScreens.swift` and `DayPaintLayer.swift` (6: `DayEngine`, `LivePaint.refresh` only). No text, no new screen, no shared fixture.

## Tests

- Changed with the fix: `testTodayAHole...` is now `testAHoleDoesNotStopTheDay`, `testTodayAnOldFirst...` is `testAnOldFirstReadingDoesNotStopTheDay`.
  Two older tests fed one reading every few minutes, which is now a hole, so they feed one a minute.
- New on Linux: the hour starting again, no stop without the notice, old readings, a cut day's minutes, the four `JournalTail` tests.
- New for the Mac (`RecordingCheckTests`), never run yet: the old first reading, "Keep recording", going on without the permission (skipped if the
  simulator allows location), the engine reading the new part.
- Still pinned as today: the stuck and weak GPS, and the two old-cut-day tests (`PROPOSALS.md` B and E).

## Found, not changed

- **Painting the live day** is probably the main-thread cost that grows: by reading and arithmetic, not measured, every segment is stroked on its own, twice, 20 times a second:
  about 38,000 strokes a second after 1 h and 275,000 after 8 h (`PROPOSALS.md` F).
- A full journal (10 MB) sends `user`; the contract and Android say `full`.
- The stop notice is only on the open screen: with the phone in a pocket nobody sees it.
- Android's `IdleWatch` has no rule for a hole, so there a day can stop at the first reading after one (by reading).
- `Telemetry`: a batch with no signal is lost (`PROPOSALS.md` C).
