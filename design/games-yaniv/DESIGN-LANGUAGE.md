# Evening games: the design language "ink on cloth and paper" (3.12.2026)

Owner: the Yaniv design session. For both evening games (Yaniv, the explaining game) and the screen that holds them.
Status: a proposal, shown in the playable prototype (https://claude.ai/artifact/DgN528b6mzD4bVizDykZys); waiting for Pini.

**Why it exists (Pini, 3.12.2026, on the first stills):** the first prototype carried the old site's look (the yellow arrow sign above all) and the app's glass over the painted mountain. He ruled: nothing of the old design language; the games do **not** have to follow the app's design language; they need a language of their own that fits the atmosphere of the game and suits games of this kind, and it has to be beautiful. This replaces the line "the look is the app's" in `docs/handoff/2026-12-03-games-evening-design/COMMON.md`.

## The idea in one line

**A table in a guesthouse at night: a blue block-printed tablecloth, one warm lamp, a real deck of cards, and words that are pressed in ink.**
Everything on the screen is one of three printed things: the **cloth** (printed with a wooden block), the **cards** (printed paper), the **stamps** (the shouted words, pressed in ink). Nothing is glass, nothing glows like a screen, nothing is a road sign.

Why this and not another: Yaniv is the game of Israeli travellers, played on whatever table the hostel has. The table this trip offers is a Georgian one, and the blue printed tablecloth is the most recognisable thing on a Georgian table. A stamp is what a traveller collects, and it is also the exact physical gesture of the game's two big moments: something heavy comes down on the table, once.

## What is banned

- The old site's language: the arrow sign shape, sign posts, the yellow piste sign, Karantina, chips with straight corners, snow on signs.
- The app's language inside a game: glass sheets over the painted mountain, the alpenglow violet accent, Heebo, full pills. (The app's own screens that lead to the games keep the app's language; the change happens when a game opens.)
- Casino: green felt, gold, chips, coins, neon, a dealer's fan of chips. Points only (the store ratings depend on it).
- Yellow as the colour of a call. The only warm light is the lamp.

## Colour

| Token | Value | Use |
|---|---|---|
| `cloth` | `#1A2A6C` | the tablecloth where the lamp reaches it |
| `cloth-deep` | `#0F1A49` | the tablecloth in shade; sheets |
| `night` | `#050818` | beyond the table; the dim of the reveal |
| `paper` | `#FBF5E6` | card faces, bubbles, the pressed side of buttons |
| `paper-2` | `#EFE5CC` | the shaded edge of a card |
| `cream` | `#F7EFD9` | the print on the cloth, text on the cloth, the Yaniv stamp, primary buttons |
| `ink` | `#1A1B25` | text on paper; spades |
| `red` | `#E2472F` (deep `#B32C1B`) | Assaf, card backs, a switch that is on. Nothing else. |
| `amber` | `#FFC27A` | the lamp, and the two things the lamp points at: the card you may take, the number that won |
| suits | spades `#1A1B25`, hearts `#D63A2B`, diamonds `#2456C9`, clubs `#17824F`, joker `#B8770B` | four colours and four shapes, never colour alone |
| seats | circle `#FF9A3D`, triangle `#FF6B57`, square `#62B5FF`, diamond `#C9A8FF`, pentagon `#55D694`, hexagon `#35D0C8` | a seat is always a colour and a shape |

Rules: the cloth is always dark and blue; paper is always light and warm. Text is cream on cloth or ink on paper, never anything else (both pass 7:1). Red is rare on purpose: when the screen turns red, someone was caught.

## Type

| Role | Face | Where |
|---|---|---|
| The shouts | **Suez One** (Hebrew and Latin), 400 | `יניב`, `אסף!`, `הדבק!`, the winner; only inside a stamp |
| Everything else | **Rubik** 400 to 900 (Hebrew, Latin, Cyrillic) | card numerals (800), buttons (800), labels (700), sums (800, tabular) |
| Georgian | **Noto Sans Georgian** 700 and 800 | all roles; a Georgian display face for the stamps is an open item |
| Russian shouts | Rubik 900 | Suez One has no Cyrillic |

Sizes on a 390 point screen: stamps 38 (button), 62 (Yaniv called), 74 (Assaf), 80 (title); card numerals 27; sums 27; buttons 18; labels 13 to 16. Numbers are always left to right, tabular.

## The three printed things

### 1. The cloth
- A field of small four-petal flowers and dots, cream at 8 percent, on a 52 point grid. Two printed borders (a zigzag between two lines) 6 points from the top and bottom edges. One round medallion (330 points) where the deck and the throws meet: it is the "middle of the table" and replaces any drawn table edge.
- One lamp: a warm ellipse of light on the lower middle of the cloth, where the hand is. A vignette darkens the corners. Sixteen dust motes drift up through the light.
- The pattern is **our own drawing** in the spirit of the Georgian blue tablecloth, kept geometric on purpose. No fish, deer or figures copied from real cloths. A Georgian eye should look at it before it ships (a gate).

### 2. The cards
- 68 x 100 points in the hand, corner radius 8, warm paper with a hairline frame 3 points inside the edge.
- Number cards: the numeral and a small suit in the top left corner, one large suit bottom right. The ace: one large suit in the middle.
- Court cards: the lower half is a field of the suit's ink with the suit in paper colour; the letter stays in the corner; one, two or three small diamonds mark J, Q, K. Readable from the corner alone when fanned. (Drawn court figures in a block-print style would lift this; that needs an illustrator. Flagged, not assumed.)
- The joker: an eight-point star in ochre, and a small `0`, because that is what it is worth.
- The back: red with a cream lattice, a cream frame and an eight-point rosette. Red on the blue cloth is the picture a player remembers.
- A card has weight: it casts a short shadow when it lies, a long one when lifted, it overshoots a little when it lands, and it never moves in a straight line at constant speed.

### 3. The stamps
- A stamp is a rounded rectangle with a thick outer line and a thin inner line, a word in Suez One, tilted 3 to 6 degrees, with a slightly uneven inked edge. Never level, never perfectly sharp.
- **Yaniv**: cream ink. As the button under the thumb it is a filled cream block with ink letters (it must read as something to press); once called, it is an outlined stamp on the dark cloth.
- **Assaf**: a solid red block with cream letters. It is the only filled red shape in the game and it always lands **on top of** the Yaniv stamp.
- **Slapdown** (`הדבק!`): a filled cream stamp over the hand with a 2.5 second bar under it.
- The winner's name or `ניצחת`: a stamp.
- In the build a stamp is a bitmap per language (the uneven edge is drawn once), not a live filter.

## Everything else is quiet

- **Buttons**: a cream block, corner radius 16, ink text, a 3 point shadow below that closes when pressed (it is pressed like a stamp). One primary button per screen. Secondary actions are plain cream text.
- **Small controls** (pause, sort, the number in the hand): a dark square with a hairline cream frame, corner radius 14 to 16. The number in the hand turns into a cream block when a call is possible.
- **Seats**: a dark label with a hairline frame, the seat's shape in its colour, the name. The seat whose turn it is gets a breathing ring in its colour. Opponents' hands are small red backs under the label.
- **The route** (the score): a stitched cream line across the top, from a small house (0) to a small peak (the limit), with a ring at every 50. Every seat is a round token in its colour. An exact landing sends the token sliding back; a seat that passes the limit stops at the peak and turns grey. This keeps the village-to-pass idea of the research and drops the drawn cable and cabins, which belonged to the app.
- **Sheets** (pause, rules, the round table): deep cloth colour, a hairline top edge, corner radius 24. Switches are red when on. Segmented choices are a cream block on the chosen option.
- **Speech**: a lift's line is a small paper bubble. One line per round at most.
- **Corner radius scale**: 8 cards, 10 to 14 labels and small controls, 16 buttons, 24 sheets. No full pills, no sharp corners.

## Light and motion carry the drama

- **The lamp is the camera.** In play it lights the hand. At a call the room goes dark and only the middle column stays lit; the hands come up into that light one at a time.
- **A stamp lands, it does not appear.** It comes from above (or from the player's own side when they are the one who caught the caller), accelerates into the table, and on the frame it lands: the screen shakes once, red and cream ink flies, the phone gives its heaviest pulse, and the lamp swings on its cord for a second and a half. That swing is the afterglow of the moment and it is free (one gradient layer rotating).
- Paper moves on curves with a little overshoot; the cloth never moves; the stamps only ever come down.
- Reduced motion: no shake, no swing, no particles, cards cross-fade to their new place; the order and the pauses of the reveal stay, because the pauses are the drama.

## What stays from before, because it is function and not style

Four-colour suits with four shapes; seats as a colour and a shape (decision 55); the lift bots and their lines; every rule, gesture, timing, sound and haptic of the game design; Hebrew right to left with cards and numbers left to right.

## For the explaining game and the hub (the sibling session decides; this is the offer)

- The same cloth, lamp, paper and stamp. A word to explain is a large **paper card** under the lamp; "correct" is a cream stamp coming down on it, "skip" is the card sliding away.
- Team colours can stay the piste colours as inks (green, blue, red, black) with their shapes; a team's place is a token on the same stitched route.
- The hub is the table before anyone sits: the cloth, the lamp, and each game as a small stack of its own printed thing (a deck for Yaniv, a pile of word cards for the explaining game).
- The loser's forfeit is a stamp too: it comes down on the loser's token.

## Buildability

- **Site**: all of it is CSS and inline SVG (the prototype is 121 KB with no pictures). The uneven stamp edge uses an SVG filter in the prototype; ship bitmaps instead.
- **Android (Compose)** and **iPhone (SwiftUI)**: the cloth is one tiled image plus two border strips and a medallion (vector drawables or PDFs, drawn once); the lamp is a radial gradient layer; cards are composed views (text and vector suits) or 54 pre-rendered images, the builder's choice; stamps are images per language. Nothing needs a shader or a blur. The lamp swing is a rotation of one layer.
- Cost of the look on a mid-range phone: one static background, at most 54 small card layers of which about 15 move at once, one particle canvas with at most 90 circles. No real-time blur, no backdrop filter anywhere (the first prototype used them; this one does not).

## Honest limits

- The cloth pattern, the court cards and the stamps are drawn by a model in code. An illustrator or a print designer (two to three days) would give the cloth a real block-print irregularity and the courts real figures. It is good now; it could be memorable. Pini decides.
- Suez One and Rubik are free Google fonts (licence to confirm by the legal gate with the names). No Georgian display face was chosen.
- The look was checked in a desktop browser at phone size, in stills; nobody has held it on a phone yet.
