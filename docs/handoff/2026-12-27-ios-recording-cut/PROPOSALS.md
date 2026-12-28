# R34 proposals (28.12.2026)

**Answered (architect, 28.12.2026, follow-up 29 in `docs/ARCHITECTURE.md`): A, B and C, and built by that answer, not by the text below.** Main differences: MetricKit goes to
Sentry and not to PostHog, other properties in `dayrec_cut`, 60 minutes and not 90, three times a date, no relaunch with nobody opening the app, 500 events.
**Still open:** D for the canvas and Pini; E for Pini; F for the manager.
"Read" means read in Apple's pages or in our code. "Not verified" means I could not check it from here.

## A. How the last run ended (architect: `docs/GROWTH.md`)

**Context.** Four recordings ended with the app starting from zero. No crash report matches. Memory, a hang, and the person closing the app cannot be told apart.

**Decision asked.**
1. A small file on the phone while a day records, rewritten at most once a minute and when the app moves between front and back: front or back,
   time of the last write, app build, iOS version, time the phone was started, memory in use, whether iOS warned about memory, whether the app was told it is closing.
   No position. Deleted at the stop.
2. At the next launch, if the file is there, one event **`dayrec_cut`**: `cause`: `crash` (Sentry says the last run crashed), `update` (another build or iOS version),
   `restart` (the phone was restarted), `closed` (the app was told it is closing), `front`, `back` (gone with no word, in front or in the background);
   `minutes` (start to last write); `gap_min` (last write to this launch); `memory_mb` (rounded to 50); `memory_warning` (yes or no).
3. One event **`dayrec_resume`** when a cut day goes on: `minutes`, `gap_min`, `by`: `user`, and `auto` if B is approved.
4. MetricKit's counts of exits (memory, watchdog, CPU, crash, normal) as **`app_exits`**, at most once a day, only counts above zero.

**Limits.** A close by the person in the app switcher has no count of its own: Apple counts it as a normal exit (read), and the app is generally not told, though it may be
when it runs in the background (read). So `front` and `back` keep a mix of memory, a hang and the person; `memory_warning` and MetricKit are what separates them.
MetricKit arrives up to a day later and is per day, not per recording. `MXAppExitMetric` is deprecated from iOS 27.3 in favour of new types (read).
**Alternatives.** Sentry's own detection of memory and hang ends: not verified whether it is on with our settings (sessions are off), and it does not know that a day was recording. MetricKit alone: no link to a recording.
**Consequences.** Three new events, iPhone first; Android has its own system reasons for exits (`ApplicationExitInfo`), a later parity row. No stored position.
The privacy text already says usage statistics and crash reports; the architect decides whether that covers it.
**How we know it works.** Linux tests of the sorting rule; on a phone: close from the switcher, restart, update, each gives its cause. Then a week of real days.

## B. Going on by itself (architect, by Pini's word: "just record")

**Context.** Today a cut day goes on only when the person opens the app and presses the button. The architect's rule for the ski day (m-8, condition 2) is that a recording starts only from a tap.

**Decision asked.** When the app opens and the last day was cut, go on at once with no question if **all** hold:
- the last reading is at most **90 minutes** old (all four cuts were reopened from zero within 70 minutes of the last time the app was seen open; when their last reading came is not known);
- the same date in Gudauri, and the last reading is inside the resort's area;
- it is a day, not one timed descent;
- the location permission and precise location are still given, and the recording card was already answered;
- the app was not told that it is closing (`closed` in A), so a person who closed it on purpose is asked, as far as iOS tells us.
Otherwise today's sheet, unchanged. The time in between stays a hole, as now. The recording screen shows it, and stopping is as today.

**A second step, on its own yes or no: relaunch with no one opening the app.** `CLBackgroundActivitySession` (iOS 17): by Apple's talk (WWDC23, 10180) the system launches
the app in the background when readings are available, if the app starts its updates again at launch. This is the only thing that saves a phone that stays in a pocket.
Not verified: whether it also happens after a close by the person, and how it behaves with our older location calls. Needs a real phone before it is trusted.
**Alternatives.** Significant location changes: need "always" permission, which m-8 rules out. A longer window: a day closed on purpose comes back hours later.
**Consequences.** Condition 2 gets an exception: going on with a day that began with a tap. Android asks today, so a parity row.
**How we know it works.** Linux tests of the rule at each limit; `dayrec_resume` with `auto`; on a phone: stop it from Xcode in the middle, reopen.

## C. Usage events wait for signal (architect; Pini if `/privacy` changes)

**Context.** Events are kept in memory, at most 100, one try. With no signal on the mountain they are lost. So part of the "no end" recordings may simply be lost events: we cannot tell.

**Decision asked.** A file on the phone: the last **200** events, at most **7 days** old, not in the phone's backup. An event leaves the file only after the server accepted it; tried again
at the usual times, never in a loop. Each event carries a random `uuid` and its own time, so a repeat is counted once (PostHog's removal of repeats by `uuid`: to check).
Turning the switch off deletes the file. **A phone set to Europe keeps no stored id (m-5): there the queue stays in memory as today**, or is written without the id; my recommendation is as today.
**Alternatives.** Keep only `dayrec_*` events (smaller, enough for this question): a good first step if the architect prefers. PostHog's library: a new dependency.
**Consequences.** The events are the same ones; only when they are sent changes. Whether `/privacy` needs a line: the architect.
Android uses PostHog's library, which I believe keeps its own queue on the phone: not verified.
**How we know it works.** Linux tests of the file (limits, a damaged file, the switch); on a phone: airplane mode, record and stop, then signal.

## D. Canvas (Pini approves before code)

1. **Permission taken away while recording.** Today the page says "Recording", the last speed and "Weak GPS signal". Needed: say that location is off and the day waits, and a button to Settings. The flag exists.
2. **Precise location turned off while recording.** The same place, its own words.
3. **The stop notice with the phone in a pocket.** A notification with "Keep recording", or none. Android's notice is in its recording notification.

## E. Weak and stuck GPS (Pini decides)

| Case | Today | Proposal |
|---|---|---|
| Stuck: the same place is reported again and again | stops after 60 minutes, as if the person sat | the same, but not while the phone's motion sensor shows movement. Needs the sensor's level from real days first |
| Weak: jumps of more than 30 m while standing | every jump starts the hour again, so the day may never stop | a reading counts as moving only if the jump is larger than its own stated error. Shared with Android |

Recommendation: do the weak rule, on both apps, after a look at real days; leave the stuck one as it is. A day that stops late costs battery, a day that stops early is lost.

## F. Painting the live day (manager)

Draw the day as one path for its outline and one path for each stretch of the same colour, not one stroke for each second. The picture stays the same apart from the joins, so the
screenshots must be compared. It is the likely load behind a stuck main thread on a long day (arithmetic, not measured). Small, only `DayPaintLayer.swift`; I can do it on your word.
