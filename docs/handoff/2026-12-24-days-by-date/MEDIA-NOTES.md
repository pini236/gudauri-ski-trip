# Film, story and share of a merged day: rules (Android, L15)

Built on `claude/days-by-date-media-android`, behind `DaysByDate.ENABLED = false`. Mock data, not on a phone. **The rules are written in the head of `tools/dayrec/daymedia.py`, and the iPhone port reads its cases, `tools/fixtures/day-media.json`; where this file and that head differ, that head is right.** Code: `redesign/DateStory.kt` and `redesign/DateFilm.kt` (the rules), `redesign/DateMedia.kt` (the panel), `DateDay.film`, `DateDay.story`. No new strings.

A date with one recording takes today's path as a branch. `day-media-golden.txt` (made by the code of `main` before this work) holds its film and story.

## When

Film, story and share are offered only when every recording of the date is analysed or failed: one that waits for its analysis or is being recorded holds them, a failed one holds nothing (`DateStory.ready`). With no saved moments for one analysed recording (for example cut and not closed yet) there is no story and no share, and the film is still offered.

## Film

`DateFilm.of` (whole milliseconds; `DayPaint.film` of one recording is as on `main`): unrecorded time (the seams) has no weight, so the clock goes from the last moment of one recording to the first of the next and is never inside a seam. No line joins two recordings. The length is today's minute for any number of recordings. Six recordings share one day's point budget.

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
| `tomorrow` | the last one, if it is still true of the date: no recording of it skied the run, and the lift it names is still the one ridden most (the text says so) |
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

## The shared fixture (architect follow-up 16)

`tools/fixtures/day-media.json`, written by `tools/dayrec/daymedia.py --write`. The rules, the fields and the rounding are in the head of the Python file. Owner: the Android media builder; the iPhone reads both and writes neither.

- **Pure.** `media(recordings, results, saved, M)`: the files are read outside it (Android: `DateStory.saved`, `DateStory.rules`). The Kotlin test runs every case again on a phone of another time zone and language, and checks that nothing given was changed.
- **The film in whole milliseconds.** The follow-up asked for half-up with the remainder in the last second. The place of each second is rounded (60000 * weight before it / all the weight, half up), not each second's length, so the last place is 60000 and there is no remainder. With rounded lengths a day of 12 hours, whose plain second is about 1 to 2 ms, would leave seconds of film for its last second.
- **A small change on Android:** the film's clock is made from the analysis (descents, holes, gaps) and not from the drawn lines, so the two phones do not depend on how each thins a line. One recording keeps today's clock.
- **Ties.** Every "greatest" and "earliest" has a case where two are equal: `fastest`, `longest_descent`, `steepest`, `queue`, `first_color`, `new_runs`, `record`, `favorite`. "The last that said it" (`tomorrow`, `trip`) goes by the recordings' order (start, then id) and cannot tie.
- **One recording is unchanged.** The selection moved out of `Moments.moments` on both sides of the port (`Moments.choose`, `Moments.theme`; `moments.choose`, `moments.theme`). Held by `MomentsTest.everyCaseGivesTheSameMoments` and `theDaysInARowGiveTheSameMomentsAndHistory` on `dayrec-moments.json`, `DateDayTest.oneRecordingHasTheSameFilmAndStory` on `day-media-golden.txt` (compared as text), and in Python `build.py --check` (the file is made again and compared byte for byte) and `test_daymedia.py`.
- **Nothing to tell** gives a story with no items, as one recording with none does. By reading, both then open a story page without moments. Not seen, not changed; if it is an empty page it is a question for Pini on both pages.
