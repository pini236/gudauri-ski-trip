# iPhone list by date: A1 leftovers before the flip (build brief, written 25.12.2026; the session opens only on Pini's Allow card)

You are an Opus 5.6 builder. Two small leftovers of A1 iPhone (`DaysByDate.enabled` stays `false`; nothing here flips it, and nothing goes to any store). They were first recorded at the A1 iPhone merge (ROADMAP, line starting "25.12.2026, A1 iPhone merge"), handed to the A2 and quiet-gap iPhone briefs as "if still visible", and **nobody has closed them**: neither `DatesList.swift` nor `MyDaysV2.swift` has any `lineLimit`, `minimumScaleFactor` or `allowsTightening` rule (checked 25.12.2026), and the ROADMAP entry still stands open.

## Task
1. **Russian stat labels break inside a word at text size `xxxl`** ("спуско/в", "макси/мум") on the date cards. Fix the layout, not the words: a label may wrap only between words; if one word is wider than its column at the largest sizes, the stats stack (one per line) at accessibility sizes, or the label scales down to a floor you state. Do not edit `i18n/strings.json`. The look at normal sizes (he, en, ru, ka) must not change.
2. **Night shots of the date cards showed empty mountain windows and no speed strips** (probably taken before the picture painted; not proved). Re-take them: wait for the painted window and the strips as `DatesQA.swift` allows, then look. If they are still empty after the wait, that is an app defect: say so first, then fix it if it lives in the list files.

## Read first
`docs/STATUS.md` (rules), `docs/handoff/2026-12-24-days-by-date/A1-IOS-BRIEF.md` and `A2-IOS-BRIEF.md` (what was built), `design/handoff/2026-12-24-days-by-date/README.md` (the date card, large-text and night boards), canvas page `days` (`https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2`). Compare against the boards; do not redesign (rule 7: a different look goes to the canvas first).

## Files
Yours: `app/ios/Gudi/DayRec/DatesList.swift`, `MyDaysV2.swift` (the muted label rows of the cards, near `fixedSize`), `DatesQA.swift`, `app/ios/qa/shots/bydate.txt` (shot `bd-cards-ru-xxxl` is the ru one; the night shots are the `night` entries of the same list), a `docs/PARITY.md` line if the row text changes.
Not yours: recorder, analysis, upload and checkpoint files, `i18n/strings.json`, shared fixtures, `DeleteAll.swift` and `DeleteEverything.swift` (merged, leave as they are), and the R6 branch files `DateChart.swift`, `ReplayScreen.swift`, `ShareScene.swift`. Branch `claude/ios-list-leftovers` from `main`.

## Mac runner
At most two iPhone branches: the other one is the R6 second head (`claude/days-by-date-media-ios-2`). Linux tests and gates run on your push; **no manual `shots=` run until you ask the manager**, who dispatches ONE run `shots=bydate` for you (the Mac queue is often empty-handed: a Mac job waits up to 15 minutes and is then cancelled, so the manager decides when to dispatch).

## Proof you owe
`iOS` push run green incl. App build; before and after shots of the ru card at `xxxl` (and one he and one en at normal size to show nothing moved); the night shots in he, looked at by you; what you saw and what you did not see. Report in at most ten lines: head SHA, runs, what changed. Branch only; the manager merges.
