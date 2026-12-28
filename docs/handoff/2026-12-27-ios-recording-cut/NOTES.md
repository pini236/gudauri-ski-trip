# R34 builder notes: iPhone recordings cut in the middle of a day (28.12.2026)

Branch `claude/ios-recording-cut`. Not merged. On `877c10d` the app was built and its 27 app tests passed on a simulator (run 52237181124); the code after it
(no `rebooted`; follow-ups 31 and 32) passed on Linux only. Not on a device.
**Why the four recordings were cut is still not proven.** The next version will tell more (item 1); nothing here claims to stop it.
The architect's answer is follow-up 29 in `docs/ARCHITECTURE.md`; `PROPOSALS.md` is what I asked, with what was decided.

## What changed

| # | Item | What it does now |
|---|---|---|
| 1 | How the last run ended | `dayrec_cut` once for each cut, `dayrec_resume` when a day goes on, `dayrec_stop` with `crash_recovery` when a cut day is closed (`docs/GROWTH.md`). The app keeps a small mark in its settings while a day records (front or back, told to close, version), no position. The recording's events carry what the phone allows for location and whether it saves power, `dayrec_perm` tells a change in the middle, `perm_lost` on the cut and the stop says that it went down at some time, and every event carries the phone model and system version (follow-up 31). Sentry: MetricKit reports of hangs, CPU and disk writes on |
| 2 | "Keep recording" | the hour without moving really starts again; before, the button only hid the notice |
| 3 | Permission lost in the middle | the day stays open and the readings are asked for again when it is given back; "Go on" without it leaves the cut day as it is. Saying so on the screen waits for the canvas (`PROPOSALS.md` D); the flag `noPermission` is ready |
| 4 | Old first reading; stop after a hole | a reading older than the start (up to a minute) is dropped; of a hole at most 2 minutes count, the whole two-minute notice is always left after it, and a hole of an hour or more starts the time again |
| 5 | Old Live Activity | ended when the app starts, and again when a recording begins |
| 6 | Only the new part of the day | partly, see below |
| 7 | Going on by itself | when the person opens the app and the rule of `DayRec.CutDay` holds; the sheet does not flash before it. Otherwise today's sheet with its two buttons, unchanged |
| 8 | Events with no signal | kept in a file until the server took them (`EventQueue`), tried again when the app or the network is back, with growing waits |

### My choices inside the architect's answer (answered in follow-up 30: the first two confirmed)

- A timed single descent does not go on by itself: the sheet asks. His list does not mention it.
- On a phone set to Europe the events wait in memory only, as before: each carries the id, and there it is not stored (m-5).
- `rebooted` was dropped (follow-up 30): Apple's reason 35F9.1 forbids sending what comes from the phone's start time, so our code does not read it.
  A restart in the middle of a day therefore looks like any other cut.
- "Go on" only for a day of today (`CutDay.today`) is written and tested but not connected: taking the button away waits for Pini.

### What Sentry can and cannot say (read in version 9.35.0, the one in `project.yml`)

Its detection of an end with no crash is on by default and does not need sessions (that 1.3.2 carried this same version was not checked). It counts only an app that was **in front**, and skips an update, a restart and a
close that iOS told the app about. So a cut in the pocket never shows there; `last_state` in `dayrec_cut` does. Memory reports by MetricKit need iOS 27 and a newer Xcode than ours.

### Telling the causes apart in the data

- **Permission lost, app alive:** `dayrec_perm` with `denied`, then a normal `dayrec_stop` with `perm_lost`, or nothing yet.
- **App closed:** `dayrec_cut`. With `perm_lost`, or `location_auth` `denied`, the permission is the first suspect. `terminated` is a weak hint only, and no proof of a swipe by the user
  nor of a close by the system (follow-up 32, corrected): Apple says the call is generally not made for an app that works in the background, and may be made when the system closes a running one.
  So `terminated` false proves nothing, and true does not prove a swipe; to be tried on a phone. iOS's own exit counts would tell better: not in this version (follow-up 32, ROADMAP).
- **Lost message:** a start with no stop and no cut, from an id that sends later events. With no later event it cannot be told from an app never opened again.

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
`DayRecScreens.swift` and `DayPaintLayer.swift` (6: `DayEngine`, `LivePaint.refresh` only), `GudiApp.swift` (1, 7, 8: the app comes to the front or leaves),
`ShellView.swift` (7: the sheet waits for the decision). No text, no new screen, no shared fixture.

## Tests

- Linux: `CutDayTests` (each limit of the rule from both sides, and the report), `LocationAccessTests` (the words, each change once), `EventQueueTests` (limits, a week, a broken file, off), `JournalTailTests`, and more in
  `IdleWatchTests` and `RecordingStressTests`. The `testToday...` tests of the old first reading and the hole changed with the fix.
- Mac (`RecordingCheckTests`), passed on `877c10d` (the last one is newer and never ran: the mark of the last run): the old first reading, "Keep recording", going on without the permission, the engine reading the new part, a recent cut
  day going on three times and asking the fourth, a cut day without the permission.
- Still pinned as today: the stuck and weak GPS (`PROPOSALS.md` E), and the two tests of an old cut day.
- `RecordingCheckUITests` (by hand only) taps "Go on" after a kill. With the permission given the day now goes on before that, so those lines will say the button was not found.

**On a phone, before a store version:** record in Gudauri or with a simulated place, close the app from the switcher, open it: it records on. Take the location away
and give it back. Airplane mode for a whole recording, then signal: the events arrive in PostHog once, with their own times.

## Found, not changed

- **Painting the live day** is probably the main-thread cost that grows: by reading and arithmetic, not measured, every segment is stroked on its own, twice, 20 times a second:
  about 38,000 strokes a second after 1 h and 275,000 after 8 h (`PROPOSALS.md` F).
- A full journal (10 MB) sends `user`; the contract and Android say `full`.
- The stop notice is only on the open screen: with the phone in a pocket nobody sees it.
- Android has the same two reading bugs, by reading (`docs/ROADMAP.md`).
