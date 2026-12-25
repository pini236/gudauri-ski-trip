# iPhone day screen: the mountain picture (design only, register R8)

Pini, 25.12.2026 14:58 Israel (12:58:35Z): "yes" to starting NOW, in parallel with the round, ONLY the design of the mountain picture on the iPhone day screen. Delivered to the manager at 13:02:42Z with his Allow on a card. The BUILD keeps the order he set (after the round, DECISIONS 20); nothing is built before he approves the boards (CLAUDE.md rule 7).

## The gap

The Android day screen shows the painted mountain picture (the day on the mountain); the iPhone day screen shows the chart and the timeline and no mountain window (DECISIONS 20, A20, ROADMAP "Right after the current round of fixes", item 2). Pini has not said whether the picture sits before or after the flight on that screen: draw the placement as one recommendation with the reason, he approves.

## What to draw (canvas page `days`, boards continue after `DD97`)

1. The iPhone one-recording day screen with the mountain picture, as the Android one, adapted to the iPhone look (see the shipped iPhone day screen and `design/handoff/2026-12-24-days-by-date/README.md`). Day, night, large text (AX2), RTL.
2. The merged date screen (`DateDay`) with it, if Android's date screen has one (check `DateDayUi.kt` `DateRidge` and boards `DD2x` to `DD5x`).
3. States: loading, a day with no descents, a day with a no-signal descent (dotted, as `DD63`), a cut day.
4. Behaviour in one line each: what a tap does, whether it pans, how it relates to the timeline selection.
5. A short note of what the iPhone already has that can be reused (`MountainWindow`, `DayMapCard`) and what is new, so the builder can size it. No code.

## Rules

- Design only: files under `design/` and the canvas. Branch `claude/iphone-day-mountain-design` from `main`; do not touch `app/`, `i18n/strings.json` (list any new text as a proposal, native short Hebrew, four languages, no explanatory lines), `server/` or shared fixtures.
- Scope question you cannot settle from the code: ask the manager (not Pini).
- Report at the end in at most ten lines: boards, the canvas link, the recommendation on placement, open questions. The manager takes it to Pini for approval.
- Models: this is design, no Fable needed; the days designer session (Opus 5.6) already holds the days canvas context.
