# Games, round 2 of design: the common brief (3.12.2026, evening)

**Pini, after seeing the first card-room style and the scoring cable (3.12.2026, in Hebrew; translation below):**
"לא אהבתי את העיצוב של סגנון קזינו, זה לא נראה מספיק אמיתי וסאונדים לא של קזינו. משהו משותף לכל העיצובים, הרכבל שמראה ניקוד של כל אחד זה רעיון נחמד לחבר לאווירת סקי אבל לא רואים כמה ניקוד יש לכל אחד כי כולם עומדים במקום, אז אפשר לחשוב על רעיונות בסגנון הזה שיתאימו לסקי אבל אולי עדיף לעשות משהו ברור יותר, וגם אני רוצה שיחשבו על פתרון שמתאים לאווירה של עיצוב המשחק ולא בהכרח לסקי. נראה שהעיצוב לא הצליח עם מודלים חלשים, תפעיל מודלים חזקים יותר, ואני רוצה קלפים יותר יפים ותחשוב על עוד סגנון עיצוב אחד של קלפים."

Translation: (1) the casino style does not look real enough and its sounds are not casino sounds; (2) in every design the score cable is a nice tie to the ski mood, but you cannot see how many points each player has because everyone stands still; think of ideas in that style that suit ski, but clearer may be better, and also think of a solution that fits the atmosphere of the game's own design and is not necessarily ski; (3) the design did not succeed with weak models, use stronger ones; (4) he wants more beautiful cards, and one more card style.

## The bar for this round

"Spectacular in every respect" (`CLAUDE.md`). Last round's work was competent and Pini said it was not enough. So:

- **Model and effort:** Fable 5.2 at maximum effort. This is the strongest model we have, and the previous sessions already ran on it at lower effort, so the lift has to come from effort and method, not from hoping. **Method: draw, render, look at your own render, name what a real photograph or a top studio's work would have that yours lacks, fix it, repeat.** Never ship the first pass. Look at the stills you render (only the screens that changed).
- If something would lift the result and we do not have it (a recorded sound set, a human illustrator, a device test, an image model), **say so plainly with a name and a price or effort, do not compromise silently.** Pini decides.
- **Honesty:** what you checked by script and what a person has not held in a hand. Say it in the report.

## Constraints that stay (do not reopen)

- Design only (decisions 94, 95): no code under `site/`, `app/` or `server/`, no deploy. Canvas and prototypes first, Pini approves, then architect, then builders.
- Games have their own design language (decision 96): `design/games-yaniv/DESIGN-LANGUAGE.md` (default Yaniv) and `design/games-explain/DESIGN-LANGUAGE.md`. Read them; the default prototype stays untouched until Pini approves a change.
- **Points only: no chips, coins, money symbols, bets, stakes, pots, payouts, slot machines, roulette, dice, neon or bulb signs, and the word "casino" never appears in product text** (store age rating "simulated gambling"; Pini's earlier rule). A real card room has all of these; the style takes only the room, the table, the deck and the handling sounds.
- Decision 55: no names of friends or group members inside games (seat colour and shape; optionally the member's own group name at a table of their group).
- Four languages for Yaniv (he, en, ru, ka), Hebrew first and right to left; cards and numbers left to right. Accessibility: nothing by colour alone, reduced motion, large text, left-handed, sound-off and haptics-off play, 60 frames per second on a mid-range phone in Compose, SwiftUI and a browser (say what is cheap and what is not, and give the cheaper equivalent).
- Fonts: open licences only (OFL), self-hosted. Nothing copied from a commercial deck, a boxed game or a real casino's trade dress.
- No explanatory lines in the UI when the UI is good; native Hebrew, short.

## How to work

- Your folder, branch, prototype and links are in your own brief. **Do not edit `docs/STATUS.md`, `docs/ROADMAP.md`, `docs/DECISIONS.md`; do not merge to `main`** (the manager does). Put `[skip ci]` in every commit message (design only). Do not touch another session's folder.
- When the first playable link or still page exists, send the manager (`session_01SJ69hvPgsv988fpVSzFq8z`) **one line with the link** (Pini wants to feel it early), then continue. Otherwise report at the end only: at most ten lines, paths, links, open questions for Pini (at most four, each with a recommendation), what lifts it further.
- Publish artifacts as private pages; update an existing link in place where your brief says so (read it first).
- Not your gates (list them): legal check of names, fonts and store text; a human listen to the sounds; a real-phone test; the architect's review before builders.
