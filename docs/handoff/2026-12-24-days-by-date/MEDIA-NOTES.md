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
