# Group live location, canvas round 3: Pini's comments on page `grp`

Date: 17.12.2026. Owner: the manager session. Designer: a fresh Opus session (the round 2 designer `session_017QrNw7TgPCBmpiSW2qs49W` is past 400K tokens and is replaced, per CLAUDE.md rule 12).
Design only. No app code, no strings file change in the app, no merge to `main` of anything but docs. Nothing is built until Pini approves the canvas (rule 7).

## Start here

1. Read `docs/STATUS.md` (top table and the 17.12 log lines), then `design/handoff/2026-12-15-group-location/README.md`, especially the section "Round 2" (the structure, the text, the strings, the architect's five conditions).
2. Check out branch `claude/group-location-design-2` (head `d3d6c130`, canvas page `grp`, version 35, boards `GL20` to `GL36` on top, round 1 `GL00` to `GL19` below). Work on a new branch `claude/group-location-design-3` from it. The board sources are `design/redesign/tools/gl_boards.py` (round 1) and `gl2_boards.py` (round 2). The live canvas is https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2.
3. Read Pini's eight comments on the canvas (below, translated; you can also read them with the comments tool on that artifact). They are from the owner.

## What Pini said (8 threads, all on 17.12.2026)

The common thread: **every text must say plainly that this is about sharing LOCATION.** He already said the same in earlier rounds ("join the map" is unclear, the idea is that I share my location with the group I am in), and the comments show the old round 1 boards still carry the old wording.

1. **`GL1` (group sheet, the box for someone who said "not now"):** he did not like the wording "join the map". It is about locations, sharing a location and the like. Find better wording.
2. **`GL3` (stop, one press on the edge):** the text `השיתוף עצור` says nothing about location. It is not clear enough that this is what it is about.
3. **`GL5` (on the mountain, the strip and the members appear by themselves):** he did not like `משותף עם גודאורי 2027`. Here too it must be clearer that it is a location.
4. **`GL6` (new member, one line on the strip):** `בקבוצה עכשיו גם תמר אברהם` is also not clear enough that the location is being shared.
5. **`GL12` (group sheet, while I am on the map):** the role label `מנהל` does not look good in that spot. Fix the layout so it looks good both when it says `מנהל` and when it says something else (member, creator, other words, the four languages).
6. **`GL13` (edge cases):** the wordings must be clearer and fit location sharing, in the spirit of all his comments.
7. **`GL28` (the link in the group sheet that opens the choice of groups):** he did not like the opening line (`בחירת קבוצות · משותף עם 2 מתוך 4 קבוצות`). It must be clearer and better worded. His own ideas, which he says do not sound fully good either: `מיקום חברי הקבוצה`, `צפייה במיקום חברי הקבוצה`. Or something else, **maybe something visual** (for example a small icon or mini map with member dots).
8. **`GL24` (option A, choose the groups, marked "not recommended"):** he chose this one, **but with every group selected by default.** So the card has a check per group, all checked when it opens, the main button names the count and updates, unchecking a group removes it, the button is dead at zero. In effect it is B with checks instead of `להוציא`. The architect is being asked whether pre-selected checks are allowed (see "Architect" below); draw it as Pini chose, and keep the architect's conditions visible on the board.

## What to do

- **Replace the wording on every board of page `grp` that shows a text about this feature** (round 1 `GL00` to `GL19` and round 2 `GL20` to `GL36`), not only on the eight boards he marked. The same unclear words appear in many places. Do not leave two vocabularies on the canvas. If a round 1 board is no longer true (the old card `GL4`, the old three signs), mark it clearly as the old version or remove it.
- Use one vocabulary built on the word `מיקום` (for example: sharing my location with the group, the group's location, location sharing paused). Propose it as a short table: old text, new text, which board, which key. Keep it plain native Hebrew, short, not poetic, no explanatory lines where the design can do the work (CLAUDE.md).
- **Check against the shipped strings** in `i18n/strings.json` (keys `app.loc_*`, reworded once already on 16.12 by the Android builder): list every key whose text must change. The Android builder owns the shared strings, so the list goes into the handoff as a change table; you do not edit `i18n/strings.json`.
- Four languages: he, en, ru, ka for every changed text (ru and ka are read by no speaker yet; say so).
- `GL12`: show the role label slot with at least `מנהל`, `חבר`, and a long case in each language; measure it with the app's font so nothing is cut or wraps badly.
- `GL28`: give Pini two or three entry options, one of them visual, recommend one.
- `GL24`: update the board and the recommendation line on `GL20` (the question list) to match his choice and answers; say what changed for the architect's conditions.
- Keep the no-go lines of the feature visible where relevant (see the round 2 handoff): no sharing on by default without the card, nobody can switch someone else on, no sending in the background, the pill always visible, only the Gudauri area.

## Architect

The manager asks the architect (`session_01JUxNys6FzfkFTAFyHbYdCe`) whether pre-selected group checks on the consent card are allowed under the five conditions of 17.12. Until he answers, draw it as Pini chose and mark the question on the board. If he says no, the manager brings you his reasoning and you draw the nearest allowed version.

## Deliver

- Canvas page `grp` updated in place (a new version), with a short "what changed" board at the top (old vs new wording, and the three entry options for `GL28`).
- Handoff: add a section "Round 3" to `design/handoff/2026-12-15-group-location/README.md` with the change table (keys, four languages) and what code changes per platform.
- Branch `claude/group-location-design-3` pushed. Do not merge to `main`. Update your row in `docs/STATUS.md` on `main` (docs only, `git pull --ff-only` first) when you start and when you finish. A STATUS log line of at most three lines.
- Report to the manager (`session_01SJ69hvPgsv988fpVSzFq8z`) when done, in at most ten lines, with the canvas link and the questions Pini still has to answer (at most three). Pini reads Hebrew only for his answers: put the questions on the first board in Hebrew.
