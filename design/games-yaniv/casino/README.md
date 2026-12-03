# Yaniv: a second card style, "the card room" (3.12.2026)

Pini (3.12.2026): "maybe also another card design, with a casino vibe". This is that: a **second, optional** style the player picks in the settings.
The first design ("ink on cloth and paper", `../DESIGN-LANGUAGE.md`) is untouched and stays the default. Design only; nothing under `site/`, `app/` or `server/` changed. Waiting for Pini.

- **Playable test copy:** https://claude.ai/artifact/7LgocFNe7icVT5s8grcXmY (private). It opens in the new style so it is seen first; the switch `סגנון קלפים` is on the first screen and in the pause sheet. Source `../prototype-casino/`, built by `python3 design/games-yaniv/casino/tools/build_proto.py`.
- **Stills:** https://claude.ai/artifact/XdXVp5ztJ6vUFeuBMgW4RK (private; the page is `board.html`, captions in Hebrew for Pini). Files `stills/` (25), one sheet to glance at in `previews/card-room.jpg`.
- **The deck as files:** `faces/` (54 faces and `back.svg`, vector, no font needed), `faces/four/` (diamonds and clubs in the four-colour option).
- **Motion and sound:** `MOTION.md`, `SOUND.md` (only what differs from `../MOTION.md` and `../SOUND.md`; haptics do not change).

## The idea in one line

**A private card room: deep green felt inside a dark wood rail, one brass lamp, a real club deck, and the two shouted words on brass and enamel plates.**
The first design is a guesthouse table; this one is the back room where the serious players sit. The game, the rules, the words Yaniv and Assaf, the lift bots, the score route and every gesture are the same. Only what the eye and the ear meet changes.

It breaks one rule of the first language on purpose: `DESIGN-LANGUAGE.md` bans green felt and gold. That ban holds for the default; this style exists because Pini asked for it, and it is opt-in.

## Hard limits (kept)

Points only. In this style there is **no** chip, coin, money symbol, bet, stake, pot, payout, roulette, slot, die, dealer's shoe, neon or bulb sign, and no line of text about winning anything. The word "casino" appears nowhere in the product: the style is called `חדר קלפים` / `Card room` / `Клуб` / `კლუბი`. (The folder name and the artifact's working title carry the word; neither is product text.)

## Store age-rating note (plainly)

**Nothing in this style changes an answer in either questionnaire.** The style is a look; the questionnaires ask about what the player does.

- **Apple** defines "Simulated Gambling" as "betting or wagering without using real money or in-game currency that can be exchanged for real money" (App Store Connect help, age ratings, as returned by a web search on 3.12.2026; the questions were updated in 2025, so the person who fills them reads the live wording). Yaniv has no bet and no wager in either style, so the answer stays **None**; "Gambling" stays **No**.
- **Google Play (IARC)**: the questionnaire's gambling questions are about betting, and Google's own examples of simulated gambling are social casino apps and virtual slot machines. A card game scored in points with nothing staked answers **No**. I could not open the questionnaire itself (it lives in Play Console), so the person who fills it reads the exact wording once; the legal gate confirms.
- **What was removed or never drawn, to keep it that way:** round score tokens (on felt they read as chips; they are small square ivory place cards with the seat's shape), anything stacked like chips, a pot in the middle, printed table text of the "pays" kind, a dealer button or shoe, coins or a shower of gold when someone wins (the win is a brass plate and a little dust), marquee bulbs and neon, and the word itself in all four languages. The flying "+30" is a paper slip; in this copy its code name is `pts`.
- **What is left that reminds of a card room:** green felt, a red and black deck with gold, brass. Solitaire and bridge apps rated for everyone look the same.
- **One caution:** store screenshots. If a screenshot in this style is used in a listing, a reviewer sees felt and gold before reading a word. Recommended: listing pictures stay in the default cloth style, and the listing text never uses the word.

## Colour

| Token | Value | Use |
|---|---|---|
| `felt` | `#0F4A38` (deep `#0A3327`, edge `#051B14`) | the table; a fine nap over it |
| `night` | `#030C09` | beyond the table; the dim of the reveal |
| `rail` | `#5A2E1A` to `#24100A` | the wood rail, top and bottom, with a brass line under it |
| `ivory` | `#FFFDF6` (shade `#F1EAD6`) | card faces, slips, primary buttons |
| `ink` | `#15110F` | spades and clubs, text on ivory |
| `red` | `#C4161C` (deep `#8E0F14`) | hearts and diamonds, the card back, Assaf, a switch that is on |
| `brass` | `#8A6A2A`, `#C99A3C`, `#F6E3A6`, `#FFF2C4` as one moving gradient | plates, the card's gilt edge, the lamp, hairlines |
| `gold ink` | `#A97F2B` (light `#D2AE57`) | the fine print on a card face |
| four-colour option | diamonds `#1D4FB8`, clubs `#0E7A45` | a switch under the style, off by default |
| seats | unchanged | a seat is always a colour and a shape |

Text is ivory on felt (8.8:1 where the lamp is brightest, 12:1 elsewhere) or ink on ivory (18:1); secondary text at 70 percent stays above 5:1. Gold is for lines, rims and the foil of the shouts, never for running text.

## Type

| Role | Face | Where |
|---|---|---|
| Card numerals and court letters | **Abril Fatface**, as outlines | drawn into the faces: no font ships for the cards |
| The shouts, Hebrew | **Frank Ruhl Libre** 900 | `יניב`, `אסף!`, `הדבק!`, `ניצחת`; only on a plate |
| The shouts, English / Russian / Georgian | Abril Fatface / Playfair Display 900 / Noto Serif Georgian 900 | the same plates |
| Everything else | Rubik, as in the first design | buttons, labels, sums |

All four are free Google fonts (SIL Open Font License; the legal gate confirms with the first design's fonts). In a build the plates can be pictures per language, as the stamps are, and then none of the shout faces ships.

## The cards (`faces/`)

- 68 x 100 points, corner radius 6.5, ivory with a **gilt edge**: a 1.3 point rim in the brass gradient. A card that is lifted, arrives or may be slapped gets one **foil glint** across it (620 ms).
- **Indices that read across the table:** a numeral 17.5 points high with its suit under it, top left, and again turned over, bottom right. In a seven-card hand and in the reveal rows the index is all the eye needs.
- **Number cards** carry the classic pip layouts, two to ten, the lower pips turned over. **Aces** carry one large suit; the ace of spades is larger, with an inner line, a small star and the word YANIV under it, as a maker's mark.
- **Courts are typographic monograms**: a framed panel, the letter two ways up, a small gold crown above it that differs for each (a lily for J, a coronet with pearls for Q, a crown for K), and the suit on the middle band. They are readable and they are honest about what they are. **Drawn court figures need an illustrator** (twelve figures, two ways up, in one hand: four to six days); they are the single thing that would lift this deck from good to memorable.
- **Jokers:** a seal with its worth, `0`, in a ring of rays, and the word JOKER down the corner. One red, one black.
- **Suits are never told apart by colour alone:** four shapes in two colours, as on every real deck, and a **four-colour switch** (blue diamonds, green clubs) for players who want hearts and diamonds apart at a glance. Card names for the screen reader are unchanged.
- **The back:** deep red, a fine gold lattice, a gold frame and an oval seal with an eight-point star; the same either way up, with the white margin of a club deck.

## The table

- Felt with a fine nap, a hairline gold oval near the edge, a gold ring where the deck and the throws meet with the four suits at its four points, and an outline where the deck lies.
- A dark wood rail across the top and the bottom with a brass line under it.
- **One brass lamp** hangs over the top of the table and lights the hand. It is the same single light as in the first design, now with its shade in view; when Assaf lands, the shade and its light swing together.
- Small controls are dark lacquer with a brass hairline. The number in the hand turns to brass when a call is possible. Buttons stay ivory: the only brass thing under the thumb is the call.
- The score route keeps the village and the pass and becomes a brass line; each seat's marker is a small square ivory place card with the seat's shape.

## The plates (the shouted words)

A fresh sign shape, nothing from the old site: a **plate with cut corners**, a brass rim, a hairline inside it, a small lozenge each side of the word, the word in foil that catches the light every few seconds.

- **Yaniv** under the thumb: solid brass, engraved black letters. Called: black lacquer with gold letters.
- **Assaf:** red enamel with gold letters. The only filled red shape, and it always lands **on top of** the Yaniv plate.
- **Slapdown** and the winner: brass.

## The hand

Five, seven and three cards, left hand and large text all work as in the first design (stills 01, 09, 10, 11, 12, 21). A lifted card tilts 2.5 degrees and glints.

## Accessibility

Suits by shape, with the four-colour option; seats by colour and shape; reduced motion drops the riffle's movement, the spin of the deal, the hop, the swing, the glints and the particles and keeps the order and the pauses (still 20); large text grows the words and leaves the cards; every sound has a visual twin and nothing depends on sound; contrast as above.

## Files

| Path | What |
|---|---|
| `faces/*.svg`, `faces/four/*.svg` | the deck, written by `tools/export_faces.js` |
| `stills/01` to `25` | hand, table, throw, call, reveal, Assaf, back, face sheet, hand of 7 and 3, left hand, large text, riffle, deal, take, first screen, settings, scored, won, reduced motion, large-text reveal, English, real-cards scoreboard, six players, four colours |
| `../prototype-casino/src/deck-club.js` | the generator of the faces and the back (the prototype and the export share it) |
| `../prototype-casino/src/glyphs-club.js` | the numeral outlines, written by `tools/glyphs.py` |
| `../prototype-casino/src/club.css` | the whole look, switched by one class on the page |
| `../prototype-casino/src/game.js`, `audio.js`, `text.js`, `style.css` | copies of the prototype's files with the switch, the motion and the sounds of the new style; with the style set to cloth they behave as the originals |
| `tools/build_proto.py` | builds `../prototype-casino/index.html` (the engine is read from `../engine/`, unchanged) |
| `tools/play.js` | `node design/games-yaniv/casino/tools/play.js games 4 club` (or `cloth`): whole games at speed, fails on a console error |
| `tools/shots.js`, `tools/scenes-club.js` | `node design/games-yaniv/casino/tools/shots.js <dir> club|cloth|club4 <scene ...>`: stills, from the first design's scenes plus eight of this style's |

## What is real and what is a stand-in

Real: the 54 faces and the back, the table, the plates, every motion length and curve, the sound events and their timing, the switch. Checked: six whole games by script in both styles with no console error; the cloth style in this copy renders as the original does.
Stand-ins: the sounds (synthesised; `SOUND.md` says what to record); the felt, the wood and the brass (gradients and one noise filter; painted or photographed textures would be richer); the lamp (a small vector drawing).
Not done: nobody has held it on a phone, and the motion was checked by script and in stills, not watched by a person; the Russian and Georgian style names are drafts; the Hebrew style name `חדר קלפים` is a proposal for Pini.

## What would lift it (said, not compromised)

1. **An illustrator** for the twelve court figures, the ace of spades and the jokers (four to six days).
2. **A texture pass** on felt, wood and brass by a designer or an image tool (one to two days); it also settles how the lamp is drawn.
3. **A recorded sound set** (a coated deck, felt, a brass plate, a vibraphone, an upright bass): one session, shared with the first design's set.
4. **A phone in a hand**: the foil, the glints and the riffle are tuned by eye on a desktop.

## For the builders, when Pini approves

The style is a skin over stage 1: the same screens, states and fixtures. Faces are 55 vector files (or the generator); the table is three layers (felt tile, rail strip, print) and one lamp layer that rotates; plates are pictures per language; the motion differences are the eight rows of `MOTION.md`; the sound differences are a second set of the same events. Rough extra effort: site 2, Android 3, iPhone 3 builder-days, after the first design is built. The architect's conditions for stage 1 apply unchanged (no new data, nothing sent).

## Questions for Pini

1. Is this the direction you meant, and does it go in as a second style in the settings?
2. The style's name in Hebrew: `חדר קלפים`?
3. Courts: monograms as drawn, or an illustrator for real figures?
4. Four colours: a switch (off by default) as drawn, or on by default in this style?
