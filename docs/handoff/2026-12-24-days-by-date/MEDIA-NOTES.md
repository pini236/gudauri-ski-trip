# Film, story and share of a merged day: rules (Android, L15)

Built on `claude/days-by-date-media-android`, behind `DaysByDate.ENABLED = false`. Mock data, not on a phone. The iPhone port should take the same rules; a shared fixture does not exist yet and is worth making before that port. Code: `redesign/DateStory.kt`, `redesign/DateMedia.kt`, `DateDay.film`, `DateDay.story`. No new strings.

A date with one recording takes today's path as a branch. `day-media-golden.txt` (made by the code of `main` before this work) holds its film and story.

## When

Film, story and share are offered only when every recording of the date is analysed and none is running (`DateDay.ready`). With no saved moments for one analysed recording (for example cut and not closed yet) there is no story and no share, and the film is still offered.

## Film

`DayPaint.film(..., skip)`: unrecorded time (the seams) has no weight, so the clock goes from the last moment of one recording to the first of the next and is never inside a seam. No line joins two recordings. The length is today's minute for any number of recordings. Six recordings share one day's point budget.

## Story

Chosen when it is shown, from the items saved in each `.moments.json`, then by the engine's own selection (`Moments.choose`, `Moments.theme`). Nothing is written and no counter runs (guard test, and the emulator scene compares the saved files before and after).

| Saved item | Over the date |
|---|---|
| `fall`, `offpiste` | all |
| `all_color` | once per colour |
| `fastest` | the recording that holds the date's top speed; its number among the descents is counted over the date |
| `longest_descent`, `steepest`, `queue` | the greatest; the queue's total and count are summed over the date |
| `first_color` | the earliest per colour |
| `new_runs` | one item, the union of the runs, the greatest `done` |
| `record` | only top speed and longest descent, the greatest value against the oldest "before" |
| `record` of a day's sum (drop, descents, distance) | not told: it was one recording's, not the date's; it still counts for the theme |
| `vs_day`, `flow` | not told: they compare one recording with another, possibly of the same date |
| `drop_compare`, `time_split`, `favorite` | made again from the results, over the date |
| `queue_pattern`, `early_lift` | only when all the queues are in one recording |
| `tomorrow` | the last one, if it is still true of the date |
| `trip` | the latest that has it, once |

These are my choices where the board says only "a best of the day moment appears once". The three to look at: day-sum records and `vs_day` are left out, not recomputed.

## Checks and memory

- Unit tests: `android` 51716679330 green on `08de93b5`. Emulator: `android-qa` part `bydate` 51717745964 green on it (1465 s, 68 shots, SwiftShader); it was 937 s on `main` without this scene.
- All 13 shots of `day_media` were looked at. Right: the film in the first and in the second recording, the film of six, the story and the share picture (Hebrew by day, English at night), the ridge with its share button, no buttons while a recording is read. NOT shown by them: the mountain in `media-wait`, `film-before` and `film-en-night` (blank sky, the shot came before the surface was drawn again) and the night story's small pictures (still the placeholder). The scene waits for them now; not run again yet.
- Found in the shots and fixed after that run (not seen yet): with the app at night and the film at a day hour, the seam and the cursor were almost invisible on the light strip.
- Not covered: the one-minute video of a date, large text, Russian and Georgian, a phone.

Native heap (allocated, MB, `dumpsys meminfo`), one process, never restarted:

| Moment | MB |
|---|---|
| before the date with six was opened (after 18 minutes of other scenes) | 1056 |
| six open | 1067 |
| first film of six, middle / end | 1099 / 1106 |
| second film of six, middle / end | 1112 / 1117 |
| six closed | 1153 |
| sample day open | 1164 |
| film of the sample day, middle / end | 1170 / 1173 |
| sample closed | 1197 |

From opening the six to the end of the second film: 50 MB, and the second film added 11 MB to the first. The sample day's film added 9 MB. So a film of six costs about what a film of one day costs; the first film's 32 MB up to its middle has no single-day twin here (the sample was played after it).

**A lead for ROADMAP item 30:** the heap follows the times the mountain's surface is made again (each time the app comes back, `redesign live textures ok`), not the film: 545 MB over 44 of them and 394 MB over 33, about 12 MB each, and the same on `main` (537 over 44, run 51709085080). While a film runs with none, 3 to 7 MB per half. A correlation on an emulator, whose software GPU may count its textures in this heap; not proven, not looked for in the code.

## Red run 51723452356 (25.12.2026, slow emulator)

- App defect (step B, flag off), fixed: `rememberSaveable(file.path)` does not check its input when a value is restored. A day page whose activity started again but which was closed before it came back left its date in the saved state, and the next day page took it: the date had no other recordings there, so a date of two opened as one recording. The kept date now carries its recording (`DateDay.savedDate`, tested).
- The same pattern holds `ridge`, `story` and `shareOnly` in `DayMountain.kt` (today's page, in the store). By reading only: the ridge or the story of a closed page could open over the next day. Not changed here.
- Script, fixed: a drag over the list landed as a touch and opened a day; `bydate:off` was sent before the list was on the screen, so the switch stayed on for the next scene; a cut recording was copied before the app had started again, and its question covered the delete.

## Proposal: a shared fixture before the iPhone port

Not built. `tools/fixtures/day-media.json` with the reference rules in `tools/dayrec/daymedia.py`, made the way `day-screen.json` and `dayscreen.py` are. Today the rules exist only in Kotlin (`DateStory.of`, `DayPaint.film`), so the Python has to be written from the rules here and checked against Kotlin, and an architect should look at the shape first (two platforms).

**Shape.** `{schema, about, tol, cases: [{name, recordings, results, saved, want}]}`. `recordings` and `results` as in `day-screen.json`. `saved`: recording id to the content of its `.moments.json`, or null when there is none. Written by hand, not by the counters, so that a case says one thing. `want`: `{ready, film, story}`.

- `film`: null, or `{length_ms, at: [[film ms, time]], of: [[time, film ms]]}`, a few points and not the whole table. Its input is only the times of the descents, the time of the top speed, and the seams.
- `story`: null, or `{items, story, share, theme}`, as a `.moments.json` has them without the history. `seed` is made of the key and the time, so a moment whose time moves to the end of the date gets a new one.

**Film rules, in order**

1. The clock runs over whole seconds from the first point of the date to the last. A second of a descent weighs 1, any other 0.25, the 6 seconds on each side of the date's top speed 3.
2. A second that touches a seam weighs 0, after all the others. A pause under a minute is not a seam and keeps its weight.
3. The weights are scaled to 60 seconds, whatever the number of recordings.

**Story rules.** The table above, then: items by time, then the engine's own choice of the story and of the shared moment, then the theme. The theme also sees the day-sum records that are not told.

**Cases**

| # | Case | What it holds |
|---|---|---|
| F1 | two recordings, a break of 35 minutes | no film moment is inside the break; the moment after the first recording's end is in the second |
| F2 | six recordings, pairs that overlap | two seams, the same length as one recording |
| F3 | a pause of 59 seconds, and one of 60 | no seam and time in the film; a seam and none |
| F4 | the top speed 3 seconds before a seam | the slow part stops at the seam and does not go on in the next recording |
| S1 | one recording not analysed; one running | `ready` false, film and story null |
| S2 | one recording without saved moments | film there, story null |
| S3 | a `fastest` in each, the greater in the second | one, the second's; `nth` and `of` over the date, `when` made again |
| S4 | the same top speed in both | the earlier one |
| S5 | `longest_descent`, `steepest`, `queue` in both | the greatest of each; the queue's total and count summed; `ever` true if an equal angle has it |
| S6 | the first red in both | one, the earliest; `first_ever` if any has it, `n` summed, `day_n` the least |
| S7 | `new_runs` in both, one run in both | one item, each run once, the greatest `done` |
| S8 | a speed record in both (60 to 65, then 65 to 70) | one: 70, before 60 |
| S9 | `record` of drop, `vs_day` and `flow` in the second | none is told; the theme is still `endurance` |
| S10 | `drop_compare` in both, the sum in reach of another reference | one, with the date's reference and number; a second case with no reference in reach: none |
| S11 | `time_split` in both | one, from the sums |
| S12 | a favourite in the first that is under the share over the date | none; a second case where it holds: counted over the date |
| S13 | `queue_pattern` and `early_lift`, queues in one recording and then in both | told; not told |
| S14 | `tomorrow` names a run that was skied in the other recording | none |
| S15 | `trip` in both; then the later recording is deleted | one; then the earlier one's |
| S16 | a `fall` and two `offpiste` | all kept; the `fall` is never the shared moment |
| S17 | nothing left to tell | items empty, no shared moment, the theme by the descents |

A date with one recording is not a case: it never comes here. The deletes (S15) are run as in `day-screen.json`, by leaving a recording out.

**Open before writing it:** S17 has no agreed screen: by reading, Android then opens a story page with no moments (not seen; the page of one recording would do the same). And whether the iPhone analysis gives the same saved moments for the same recordings is what `dayrec-moments.json` holds, not this file.
