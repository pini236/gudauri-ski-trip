# Yaniv: a clear entry label and the names of the other players (8.12.2026)

Read `COMMON.md` first. Design only. Owner: the games-page session (it drew E1 to E5); the Yaniv score session (`session_017QrNw9jC62NQ1tknTvSGig`) is told so the score display fits.

## What Pini said (8.12.2026, after seeing the entry boards)

"I did not understand what 'against the lifts' is; it is not clear what it means. Just make it clearer. Or let us choose a genre of names automatically, but not written like that: written in a sensible way. Or let us edit the names to the names we want."

Today the first mode is called `מול הרכבלים` and the opponents are called by lift names (Kudebi, Soliko, Sadzele, Pirveli, Shino; `docs/handoff/2026-12-03-games-yaniv-design/CONTENT.md`). A player who does not know the lifts does not understand either.

## What to design (boards on the existing canvas https://claude.ai/artifact/YNE5drsF8igwHKjGpsR3Kv, an update of E1 and E2 plus one new board `N1`)

1. **The mode label.** Three plain wordings for "play against the phone's players", each shown on the entry switch, with a recommendation. The meaning must be clear at a glance without knowing the game or the resort. The other mode (`קלפים אמיתיים, אנחנו סופרים`) is checked in the same way. No explanatory sentence under it (CLAUDE.md: no explanatory lines when the UI is good).
2. **Name sets, chosen automatically.** A small picker with four or five sets, each with a plain Hebrew name that says what it is (not "lifts"), for example Gudauri lifts, Georgian names, Israeli names, ski nicknames, and "my own names". A default is chosen, so nobody has to open the picker. Say what each set looks like at five seats, and in en, ru and ka (the set names and the names themselves; mark every Russian or Georgian string as a draft nobody has read).
3. **Editing.** Tap a name at the table's setup to rename it, for each opponent; the edit is remembered on the phone. Show the field, the length limit (one line, narrow seats on the score wheels), right to left, long names, and what happens with an empty name (the set's name returns).
4. **Where the name shows:** the seat, the score display, the reveal, the end screen, the screen reader. Check the longest name on six seats.
5. **A real-cards table (people):** the same edit applies to the seats' names in the real-cards scoreboard.
6. Keep each opponent's colour and shape (seats stay identifiable without a name). Bots never hold titles.

## Rules that hold

- Decision 55 (no friends' names packaged in the app) stays: the sets ship **no names of the group or friends**. Names the player types stay on the phone, are not sent, and are not part of any measurement event (`docs/GROWTH.md`). Say this in one line in the README.
- Hebrew names: plain and short, a native read is a gate (list it).
- At most three questions for Pini, each with a recommendation.

## Deliverables

Updated boards E1 and E2, a new board `N1`, the README of `design/games-page/` updated, the changes to the Yaniv handoff (`docs/handoff/2026-12-03-games-yaniv-design/`: DESIGN.md setup and seats, CONTENT.md the names) listed in `PAGE-HANDOFF.md`, branch `claude/games-page-six`. Report: one line to the manager when the canvas is ready.
