# Evening games, design stage: the common brief (3.12.2026)

> **Superseded in part by decision 98 (Pini, 8.12.2026): the evening hub is not built; Yaniv and אליאס are two ordinary games in the existing games list. The trip board and the losers' card are parked.** Everything else in this document stands.

**Asked by Pini (3.12.2026), after the round 3 research and mock:** he loved Yaniv with Assaf. "It is mandatory, mandatory, that the implementation and execution are perfect and spectacular, with effects, motion, full design and sounds for everything needed." And the explaining game (Pini, 3.12.2026: "Alias, that is the name you call it!!"; the working name is **`אליאס`**) "can be really cool too: apply everything I said about Yaniv and Assaf to it as well."
Decision 95 records this. **Model: the strongest available (Fable 5.2), high effort, for both sessions.**

Read first, do not redo: `research/games-israeli.md` (the choice, the rules as Israelis play them, the implementation comparison, the experience design, the content plan, the risks) and the mock `research/games-israeli-mock.html` (artifact https://claude.ai/artifact/GfH1otcvYuMbdBjKshYo11; a sketch, not the target). Pini's taste signal across all rounds: games the group already knows and plays at a table, fun in the first minute, **user experience first**, brilliant and complete, not a skin on a skill game.

## The bar

"Judged against the best card game and the best party word game on the store." Concretely, every game gets all of these, designed and shown, not described:

1. **Motion for every state change**, with a motion spec (durations, easing curves, what moves first, what stays still). Nothing appears or disappears without a transition. 60 frames per second on a mid-range phone is the budget: say what is cheap and what is not.
2. **Effects**: the big moments get a real effect (a slam, a shake, particles, light, a camera move), the small moments a small one. Always with a reduced-motion version.
3. **Sound design for every event**, as a table: event, character of the sound, length, pitch, layers, when it must not play. A prototype that plays them (WebAudio synthesis is fine for the prototype; say honestly what a real sound set would need beyond it).
4. **Haptics for every event** (a table, with the Android and iPhone patterns named; the site has none).
5. **Every screen, every state**: first launch, empty, one player, full table, error, interrupted, loading (there should be none to see), settings, end of game, end of night. Phone first, 390 x 844, Hebrew right to left; a large-text version; left-handed; dark and light where the app has both.
6. **A high-fidelity playable prototype** of the real interaction (a private artifact Pini can open on his phone and feel), not a sketch: the real deal, the real rules, the real motion and sound. The look and feel in the prototype is what the builders must reach.
7. **Accessibility that is part of the design**: suits and team colours never by colour alone, a reduced-motion mode, large text, a screen-reader order for the main screens, sound-off and haptics-off play that still reads well.
8. **Content that makes it feel full** (see each game's brief), written, not promised.
9. **A builder handoff** per platform (site, Android, iPhone; no shared code), with the shared fixtures file spec so three engines give the same result, and an honest effort estimate in builder-days.

## Constraints that stay (do not reopen)

- **Design only (decision 94).** No code under `site/`, `app/` or `server/`, no server change, no deploy. Canvas first, Pini approves, then an architect check where needed (`CLAUDE.md` rules 7 and 11), then builders.
- **Decision 55:** no names of friends or group members inside games. The working assumption for design (Pini has not answered): bots are lifts; people at a table are a **seat colour and shape**; and **optionally**, at a table of the person's own group, the name that member already uses in the group may replace the colour. Design the seat so both variants look right, and mark it as an open question for Pini.
- Decision 81: no technique feedback. Decisions 32 and 76: no speed tables, no personal data sent. Nothing that encourages dangerous skiing. **No real-money look**: points only, no chips, coins, bets or casino styling; the store age ratings depend on it.
- Native on three platforms, no shared code: the design must be buildable in Compose, SwiftUI and a browser. Say where a motion is hard in one of them and give the cheaper equivalent.
- Offline first. Yaniv in four languages (he, en, ru, ka) for the few words it has; the word games are Hebrew only at launch and hidden in the other languages.
- App text: plain native Hebrew, short, no explanatory lines when the UI is good. Names: Pini named the explaining game `אליאס` and that is its working name in the canvas and the prototype. **"Alias" is a boxed game's trademark**, so the name of the product in the stores is a legal gate that is not yours: build the name as one string in one place so a change costs nothing, and never copy the boxed game's look, art, logo or word lists. "Taki", "Rummikub", "Taboo" and "Scattergories" are not used. A legal check of names and store text is a gate that is not yours.
- **Direction change by Pini (3.12.2026, 19:12Z, said to the Yaniv session after seeing its first stills; supersedes the next bullet):** nothing from the OLD design language may appear (his example: the yellow Yaniv sign), and the games need not follow the app's design language at all: they get **a new, beautiful design language that fits the games' atmosphere**, written by the Yaniv session in `design/games-yaniv/DESIGN-LANGUAGE.md` and shared by both games so they stay one family. Do not reuse tokens or components of `design/games-redesign/` or the old app signs unless the new language adopts them on purpose.
- (Superseded, kept for the record) The look is the app's: the painted mountain in its light, sign shapes, piste colours, the cable. No green felt, no stock casino art. Read `design/redesign/`, `design/README.md` and `design/games-redesign/` (a finished games canvas with tokens in `project/g.css`, a stills renderer, a prototype builder and a README that explains the publishing call) and reuse what fits.

## One family

The two games and the screen that holds them must feel like one family: the same surface and type, the same sign and cable motifs, the same sound and haptic character, the same way a night is remembered. **The Yaniv session owns** the shared sound and haptic principles and the card-table feel; **the explaining-game session owns** the games hub (where the evening games are listed and chosen), the trip board and the end-of-night ritual (a list of forfeits the group edits), because both games feed them. Settle shared pieces by message between the two sessions (ids are in your kickoff message); do not wait idle for each other, and do not edit each other's folders.

## How to work

- Create your own canvas from the Design artifact type (`Artifact` quickstart, intent `design`; the finished example is `design/games-redesign/README.md`). Folder `design/games-<game>/`, branch `claude/games-<game>-design`, handoff docs in `docs/handoff/2026-12-03-games-<game>-design/`. Do not edit `docs/STATUS.md`, `docs/ROADMAP.md` or `docs/DECISIONS.md` (the manager does); do not merge to `main` (the manager merges after review).
- Push to your branch as you go. When the **first playable prototype link** exists, send the manager (`session_01SJ69hvPgsv988fpVSzFq8z`) one line with the link, so Pini can feel it early; then continue. Otherwise report at the end only: at most ten lines, the paths, the canvas and prototype links, the open questions for Pini.
- Check your own prototype in a real browser by script (full rounds, no console errors) and look at the screenshots of what changed only.
- **If a stronger model or a tool we lack would lift the result** (recorded voice, a real sound library, illustration of court cards or characters, a device test) **say so and name it; do not compromise silently.** Pini decides.
- Open questions for Pini: at most six per game, each with your recommendation; everything not decided uses the working defaults below and is flagged as such.

## Working defaults (the research's recommendations; Pini has not confirmed them)

Yaniv: 54 cards (two jokers), five cards each, calling Yaniv at 7 or less, Assaf costs the caller 30 and the lowest hand scores 0, play to 200 (100 for a short game), exactly 100 goes to 50 and exactly 200 goes to 100, slapdown on. All are settings; defaults are changed only if Pini says. Stage 1 is bots offline plus a real-cards scoreboard; stage 2 is rooms on separate phones (design the screens, mark them as gated by the architect and a contract). The explaining game: one phone passed between explainers, 60 seconds, a skip costs a point, play on a cable to a target, phone-on-forehead as a second way to play the same packs.

## Gates that are not yours (list them in your report)

Legal check of names and store text; a rules check of Yaniv with people who play it (the sources could not be opened in the research); a native Hebrew read of every word pack and bot line by Pini or a friend; recorded voices for the shouts (or the players' own recordings, a design decision); the architect's review of stage 2 rooms (hidden hands need a server referee: a contract and permissions change); Pini's approval of the canvas.
