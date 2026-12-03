# `אליאס` in the evening games' language (3.12.2026)

**Asked by Pini (3.12.2026):** nothing of the app's old design language may appear; the game does not have to follow the app's design language at all; it needs a design language that fits the atmosphere of the game and suits games of this kind, and it has to be beautiful.

The answer is one language for both evening games, so that a night of Yaniv and `אליאס` is one table: **"ink on cloth and paper"**, written by the Yaniv session in `design/games-yaniv/DESIGN-LANGUAGE.md` (branch `claude/games-yaniv-design`): a table in a guesthouse at night, a blue block-printed tablecloth, one warm lamp, printed paper, and words pressed in ink. This file is the chapter for the word game: what it takes from the family unchanged, and what it adds. Status: a proposal, shown in the prototype and the canvas; waiting for Pini.

## Taken unchanged from the family

Colour tokens (cloth `#1A2A6C`, deep cloth `#0F1A49`, night `#050818`, paper `#FBF5E6`, shaded paper `#EFE5CC`, cream `#F7EFD9`, ink `#1A1B25`, red `#E2472F` only for a switch that is on, amber `#FFC27A` for the lamp and what it points at). Type (Rubik for everything, Suez One only inside a stamp and on the one surface that is pressed like a stamp). The cloth pattern, its two borders, the medallion, the lamp and its swing, the vignette. The stamp (thick outer line, thin inner line, tilted, uneven edge). The cream button with a 3 point shadow that closes when pressed; the dark small control with a hairline frame; the deep sheet; the corner scale 8, 10 to 14, 16, 24. The rules: text is cream on cloth or ink on paper; nothing is glass, nothing glows like a screen, no pills, no road signs, no casino.

## What is banned here (checked against the prototype)

Nothing from the old site (arrow signs, sign posts, the yellow sign, Karantina, snow on signs, straight-cornered chips). Nothing from the app (glass over the painted mountain, the violet accent, Heebo, full pills, the mountain picture, the cable, piste colours as team colours). The first round of this design used several of these; all were removed.

## What this game adds

| Thing | What it is | Rule |
|---|---|---|
| **The word card** | One large paper card under the lamp (342 points wide, as tall as the screen allows, corner radius 14, a hairline frame 7 points inside, a 5 point shaded paper edge below). The word in ink, Rubik 800, fitted to the card | One card on the table at a time. It lies at a small random tilt (within 1.2°), like a card put down by hand |
| **The verdicts** | Correct: a square stamp with a check, in the team's darker ink, lands on the card. Skip: no stamp; the card slides off the table | Only correct gets a stamp. Red is not used (it is Assaf's) |
| **`נכון`** | The one large surface: a block in the team's colour with a hairline inner frame, the word in Suez One, a 6 point shadow that closes under the thumb | It is the stamp's handle: pressing it is what brings the stamp down |
| **Teams** | The family's seat colours and shapes: orange circle `#FF9A3D`, blue square `#62B5FF`, green pentagon `#55D694`, violet diamond `#C9A8FF`. Each has a darker ink for printing on paper (`#C9610F`, `#2456C9`, `#17824F`, `#6E46C8`) | A team is always colour, shape and name. Text on a team colour is ink |
| **The team's stamp** | At the handover and at the win the team's name is a filled stamp in its colour, with its shape, that lands with the family's full landing (shake, ink, lamp swing) | The two heaviest moments of a turn are both stamps |
| **The pile and the lamp** | Won cards gather in a small fanned pile by the skip; the lamp's second layer brightens with the streak | A streak is shown by things on the table, never by a number alone |
| **The clock** | A small printed scene in a band above the card: a skier's line with five gates (recommended), a paper lift pass that is punched, or a snowball. Cream line work on the cloth; amber only for the last five seconds | It never needs a number, never overlaps the card, and its last five seconds look different |
| **The route** | The family's stitched cream line from a small house to a small peak, drawn large and winding up the screen, with a ring at each of the two stations and a round token per team | The score is a place on the route; the travelled part is a solid line |
| **Paper bubbles** | Short labels on the cloth (a station's name, the route's message, the no-words round) are small paper bubbles, as a lift's line is in Yaniv | One at a time, a few words |
| **The hub** | The table before anyone sits: each game is a small stack of its own printed thing with its name stamped on it | No tiles, no pictures |
| **The losers' card** | A paper card that flips through the forfeits and is sealed with the losers' stamp | The end of the night is paper and a stamp, like everything else |
| **Titles** | On the trip board a title is a small outlined cream stamp | |

## Sizes on a 390 point screen

The word 22 to 84 (fitted); `נכון` 46 in Suez One; team stamps 58; the name stamp 54 on setup and 32 on the hub's pile; count-in digits 130 in a ring of 190; buttons 18; labels 13 to 16; counters 15. The `נכון` surface is 27% of the height (170 to 236); the clock band is 110 (92 on short screens).

## Buildability

Everything is vector and CSS: the prototype is 108 KB with no pictures. In the apps: the cloth is the family's tiled image, borders and medallion; cards and controls are composed views; big stamps are bitmaps per string (the uneven edge is drawn once); the clocks are one `Path` each. No blur, no shader, no blend mode.

## Honest limits

- The cloth, the stamps and the clocks are drawn by a model in code. They are clean; an illustrator or print designer would make them memorable (the family's own flag, repeated here).
- The three clocks were judged in stills and by script, not at a table. Which one reads best across a real table in a noisy room is a five-minute test with a phone and three friends.
- Pini had not reacted to the family language when this was written; if it changes, this chapter changes with it.
