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

See the log line in `docs/STATUS.md` for the runs.
