# Designer brief: the days list by date (A1 and A2), canvas first (24.12.2026)

Owner: the designer session (Opus 5.6, Pini's choice for this change), branch `claude/days-by-date-design`, design only, **no app code, no `i18n/strings.json` edit**. Pini approves the canvas before any builder starts (rule 7). He wants it by the morning of 25.12 (Israel); aim for a first full version in a few hours and send it to the manager (`session_01SJ69hvPgsv988fpVSzFq8z`) as soon as it is on the canvas. Read first: `docs/handoff/2026-12-24-dayrec-never-delete/DECISIONS.md` (decisions D5 to D8, sections 6 and 8).

## What Pini decided (his words, translated)
- A **day is a calendar date** and holds all its recordings. A recording is never a day by itself. There is no "day without descents".
- A recording that spans dates belongs to the date it **started** (start date in the recording's header time zone, default Asia/Tbilisi; the same rule as the server row).
- **A day shows only recordings made in Gudauri that have a run recorded.** Everything else is kept (the app never deletes by itself) behind **one entry at the bottom of the list**, where the user can view the recordings without descents or outside Gudauri, each with date, length and where it was, or "no location received". A descent with no GPS reception stays in its day (detection is being built in parallel, `docs/handoff/2026-12-24-dayrec-gap/BRIEF.md`).
- Records "biggest day" will be per date later; **do not draw records changes now**, but do not break their tile.

## Two stages to draw (builders may ship them one after the other)
- **A1** groups by date and shows **every** recording inside its date, nothing hidden. A2 is the same list with the hiding rule and the bottom entry. Draw both states so Pini can approve A1 now and A2 after.

## Boards to build (use only what the shipped app really looks like)
Build every board from the shipped app: the Android days list (`app/android/.../redesign/DayList.kt`, card and trip card) and the iPhone list (`app/ios/Gudi/DayRec/MyDaysV2.swift`), their real CI screenshots (`android-qa` and `ios.yml` artifacts) and the app tokens. A previous design was rejected because it used a look that is not in the app. Existing cards show: date, hours, descents, drop, km (Android) or max speed (iPhone), a record tag and a cut tag, a trip card with days, descents, drop, km, a drop bar per recording.
1. The list with date cards (one recording; two or three recordings; a date with a cut recording and a record). What a date card shows (sums over its recordings; first start to last end; tags) and how the recordings inside it appear (inline expansion or an inside view: your recommendation with the reason).
2. The trip card: "days" counts distinct dates.
3. A2: the list with the hiding rule and the bottom entry; the screen behind it listing every kept recording: date, length, and location text for each of: in Gudauri with no descent, outside Gudauri, no location received (no GPS at all).
4. Opening a kept recording: it opens today's per-recording day screen in its no-descent state. Where the user's own delete lives for one recording (iPhone has no reachable delete today; the app never deletes by itself, only the user): confirm step, wording.
5. States: empty list, large text (font scale 1.3 and 2), dark, Hebrew right to left, English, Russian, Georgian (long labels), a very long day (six recordings), a recording that crossed midnight (listed under its start date, a small hint is optional).
6. What the end-of-day screen shows after Stop for a recording with no descent (today the iPhone does not open it at all).
Also: the Android list today shows every recording, so A2 HIDES things Android shows now; say so in the handoff.

## Rules
- Text: a native Hebrew speaker's Hebrew, short, plain, not poetic; no explanatory sentences where the design can carry it (CLAUDE.md). All four languages for every new string, in a strings table in the handoff (ru and ka unread by a speaker).
- **No place-name service.** "Where it was" is only: inside Gudauri / outside Gudauri / no location received, and at most the nearest known resort from our own data. A geocoding or map service would be a new external service and needs the architect first (rule 11).
- Nothing about sharing, film, records or the server changes in these boards.
- Touch targets 44 px, no sideways scroll, light and dark, the app's fonts and tokens.

## Deliverables
Canvas page `days` (boards `DD00` and up) on https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2 (pattern: `design/handoff/2026-12-15-group-location/README.md` and the board tools in `design/redesign/tools/`); handoff `design/handoff/2026-12-24-days-by-date/README.md`: states, the strings table, what each platform's builder changes (list of screens), three or fewer questions for Pini in plain Hebrew on the first board, and a risk list for the builders. Report to the manager: the canvas link, what to look at first, open questions.


## Added 24.12.2026 19:47Z (Pini, via the manager)

Step B is wanted BEFORE the trip (`docs/handoff/2026-12-24-dayrec-never-delete/DECISIONS.md` D16). Show ONE design for approval, not two: the list (A1, A2) AND the unified day screen that a date card opens, merging all recordings of that date (film, story, share, counters). Rules: a date with ONE recording must look and read exactly like today's day screen; nothing recorded is rewritten; sensitive area, so draw the states that could hide a regression (one recording, several recordings, a recording that crosses midnight, a kept recording with no descent, a recording outside Gudauri). Raise as a question on the first board: user delete inside a merged day, one recording or the whole day (the iPhone has no reachable per-day delete today). No place-name service (architect first). Pini has NOT decided when "biggest day" per date enters: do not design it as final.
