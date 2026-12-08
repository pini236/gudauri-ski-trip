# `אליאס` (the explaining game) and the evening hub: the design (3.12.2026)

> **Superseded in part by decision 98 (Pini, 8.12.2026): the evening hub is not built; Yaniv and אליאס are two ordinary games in the existing games list. The trip board and the losers' card are parked.** Everything else in this document stands.

Design only (decisions 94 and 95). Nothing under `site/`, `app/` or `server/` changed. Waiting for Pini.
Brief: `docs/handoff/2026-12-03-games-evening-design/COMMON.md` and `EXPLAIN.md`. Builder notes: `HANDOFF.md` here.

- **Canvas "Gudi: אליאס":** https://claude.ai/artifact/GAzNBDZ1Ls1nLm7S7yEbXa (source `design/games-explain/project/`, 57 boards)
- **Playable prototype (the reference the builders match):** https://claude.ai/artifact/Nw1oE13dV4Uc1Em4ArcNCy (source `design/games-explain/prototype/`)
- The look: the evening games' own language, `design/games-yaniv/DESIGN-LANGUAGE.md` (the Yaniv session's, branch `claude/games-yaniv-design`), and how this game speaks it: `design/games-explain/DESIGN-LANGUAGE.md`.
- Content: `design/games-explain/content/packs.json` (475 sample words, seven packs), `content/night.json` (25 forfeits, 11 titles, fallback names).
- Sound and haptic rules: `design/games-yaniv/SOUND-HAPTICS-PRINCIPLES.md`.

**Two rounds in one day.** The first round (the app's glass over the painted mountain, the cable, the sunset as the clock, the name `תסביר`) was replaced after Pini's three rulings of 3.12.2026: the game is called `אליאס`; the sun is not the clock (three clock concepts, a switch in the prototype); and nothing of the app's or the old site's design language: the games get their own. The first round is in the branch history only.

## 1. The idea in one paragraph

A table in a guesthouse at night. A word is a paper card under the lamp. The lower third of the screen is one surface in the team's colour: `נכון`. Pressing it brings a stamp down on the card in the team's ink, and the card flies to a small pile of won cards; a streak grows the pile and brightens the lamp. A skipped card slides off the table. Above the card a small clock runs that needs no number. When the horn sounds the word on the table is open to everyone. Between rounds the teams' tokens move along a stitched route from the village to the summit.

## 2. Screens and states (all on the canvas, all in the prototype)

| Screen | What is on it | States drawn |
|---|---|---|
| Hub `הערב` | The table before anyone sits: a pile of word cards with the stamp `אליאס`, a red deck with the stamp `יניב`, the trip board, the forfeits, a dashed place for the next game | Hebrew; other languages (the word game is absent, a schematic) |
| Setup | The first screen is the start. The name as a stamp; mode (`מעבירים טלפון` / `על המצח`), teams (four tokens, 1 to 4 on), packs (one scrolling row), clock (30, 45, 60, 90), the clock's look (prototype only, for Pini's choice), skip (−1, 3 free, free), climb (15, 30, 45), `מתחילים`. Everything remembered | default; four teams; forehead |
| Packs | A sheet: name, three words as a taste, how many words and how many are left before the pack repeats, a switch. The later pack `אסור להגיד` with its card | default |
| Handover | The room dims and the team's stamp lands (shape and name, in the team's colour); one line; `מוכנים`. Count-in 3, 2, 1 on an empty table, so nobody sees the word early | a team; the violet team; `מילה לכולם`; `בלי מילים`; `מילה מכריעה`; the count |
| Round | Pause, team, counters; the clock; the word card; skip (small, far side); the pile and the streak; `נכון` (27% of the height, full width) | each clock at mid-round and in the last five seconds; the stamp; a streak of nine; a long phrase; a short word; three free skips; left-handed; large text; the no-words round; the open word |
| Who guessed | The last word stays on the table; team buttons (colour, shape, name) and `אף אחד` | two teams; four; one team (`ניחשתם?`) |
| Review | Every word of the round with its result; tap to fix; the total; `לדרך` | default |
| The route | The stitched line, tokens, the scoreboard, the two stations, a message, the next step | a move; four teams; the last lap |
| Winner | The room dims and the winners' stamp lands; a paper card with three numbers | default |
| The losers' card | A card flips through the group's list, lands, and is sealed with the losers' stamp; `עשינו`, `עוד אחת` (once); edit the list | landed; the editor |
| Trip board | This phone's records, the titles of the trip as small stamps (both games), the nights | default |
| Pause | `עצרנו`; after an interruption `השעון חיכה. המילה הוחלפה.`; in the prototype also the clock switch | manual; after a call |
| Settings | Sound, haptics, left hand, large text, less motion, start the words again | default |
| Forehead | Landscape: `על המצח` with a ring that fills when the phone is upright, count-in, the word on a card across the screen, a flash for each result, the recap | place; word; correct; skip; recap |

No loading screen (nothing is fetched; the whole look is CSS and vector) and no error screen. If storage fails, the game plays with defaults and may repeat words sooner.

## 3. The rules as designed (working defaults; all are settings)

- 60 seconds; correct +1; skip −1 (or three free skips then −1, or free); a team's score never goes below 0.
- When the horn sounds the word on the table is open to every team: whoever guessed gets +1 (the explaining team too).
- The climb is 30 points (15 short, 45 long). Stations at one third and two thirds. **Station 1, `מילה לכולם`:** the team that arrives explains one word to the whole table, 30 seconds, +2 to the team that guesses. **Station 2, `בלי מילים`:** that team's next round is acted without speaking: 45 seconds, verbs only, every word is worth 2.
- Every team plays the same number of rounds: when a team reaches the summit the lap is finished (`סיבוב אחרון`); the highest score wins; a tie is settled by `מילה מכריעה`, explained by the youngest at the table (the app does not judge; it keeps the pace).
- One team only: the same game with no opponents; the result is the number of rounds to the summit.
- No word repeats until its pack is used up; the order is remembered on the phone per pack.
- Forehead: the same packs and clock length; tilt down for correct, up for skip; the site and any phone without the sensor tap the right half for correct and the left for skip (swapped for left-handed). No teams and no route: each turn has a score; the best is kept on the trip board.

## 4. The clock: three concepts, one recommendation

Pini: "I do not like the sun as the time; I want something more beautiful, designed and experiential, that could also suit a ski app." All three sit in the same band (342 x 110) above the card, read without a number, change character in the last five seconds, end unmistakably, never touch the word, and cost almost nothing to draw. The prototype switches between them in setup (`איך השעון נראה`) and in the pause sheet, mid-round. **The switch is for choosing; the product ships one clock.**

| | `הירידה` (the run) | `הכרטיס` (the lift pass) | `כדור השלג` (the snowball) |
|---|---|---|---|
| What it is | A skier carves down a slope in turns; the drawn line stays behind them | A paper lift pass; a box is punched every five seconds | A snowball rolls down a slope and grows |
| How it reads at a glance | How much of the slope is behind the skier | How many boxes are still whole | Where the ball is and how big |
| The last five seconds | The last 40% of the course: a sprint through five slalom gates, one a second; the line turns amber; the skier moves four times faster | The last box has five dots, punched one a second; the pass takes the lamp's colour and jolts with each punch | The steep last pitch (amber); the ball swells from 22 to 37 points and shudders each second |
| The end | Crosses the finish gate, ink flies, the horn | The pass is torn off and falls, the horn | It bursts; snow stays on top of the word card through "who guessed" |
| Reduced motion | The skier still moves; no jolt | Boxes fill; no jolt, no tear motion | Grows without rolling; disappears without the burst |
| Sound of its own | The second tick lands on a gate | A small punch click every five seconds; a rip at the end | A low burst at the end |
| Cost | One path, one circle | A dozen rectangles | One circle, about 50 particles for under a second |
| Weakness | The first 55 seconds use 60% of the picture (deliberate) | The least "ski" of the three; the quietest | Mid-round it is the hardest to read exactly |

**Recommendation: `הירידה`.** It is the only one that tells a ski story, and the gates give the last five seconds a shape that is seen from across the table. `הכרטיס` is the second choice: it is the closest to the language of paper and stamps. Considered and dropped: a chair riding a cable (it reads as the score route), snow filling a glass (not skiing), a fuse along a ridge (not a table).

Timing is exact in all three: the time left maps to position by `p < 1 − 5/T ? 0.6·p/(1 − 5/T) : 0.6 + 0.4·(p − (1 − 5/T))/(5/T)` for the run, by five-second boxes for the pass, and by the two slope segments for the ball; all three accept 30, 45, 60 and 90 seconds.

## 5. Motion spec

Easing names are the family's: **out** `cubic-bezier(.2,.8,.2,1)`, **land** `cubic-bezier(.2,1.25,.35,1)` (one small overshoot), **in** `cubic-bezier(.6,0,.9,.4)`. Paper moves on curves and overshoots a little; a stamp only ever comes down; the cloth never moves; the `נכון` surface, the skip and the counters never move during a round.

| Moment | What moves, in order | Time | Easing |
|---|---|---|---|
| Any screen change | The lamp (and the medallion under it) slides to the new centre; the room dims to the screen's level | 600 ms; 450 ms | out |
| A sheet opens | From 60% below | 260 to 320 ms | out |
| The team arrives | 1 the stamp comes down from 60 px above at 2.5 scale and 9° over-rotated; 2 on the landing frame: the stage shakes 7 px once, 22 ink drops fly (cream and the team's colour), the lamp swings on its cord (3.4°, −2.5°, 1.6°, −0.8°, 0.3°, 0); 3 the line fades in; 4 the button rises | 170 (+160); 380 and 1.7 s; 260 (+420); 300 (+480) | in; linear; land |
| Count-in | Each digit in a ring: 1.8 to 0.96 to 1 scale, hold, out to 0.9 | 640 ms each, 650 apart | linear |
| The next word | The card slides in from the side (440 px, 16° over-rotated), passes its place by 6 px and settles at its own small tilt (±1.2°) | 300 ms (380 for the first) | out |
| Correct | 1 a ripple from the finger on the surface; 2 the stamp lands on the card (2.8 to 0.92 to 1, −22° to −9°); 3 the card dips 4 px, shrinks to 7% and flies to the pile; 4 nine ink drops in the team's print colour; the next card is already sliding in (never waits) | 420; 120; 330 | out; in; in |
| A streak | The pile grows a card at a time (six shown); the count appears from three; the lamp's second layer brightens with the streak (full at eight) | 500 ms for the light | linear |
| Skip | The card slides off to the far side (470 px, −17°) and fades; the pile and the extra light go at once; a costly skip pops the skip counter | 300; 300 | in |
| The last five seconds | By the clock (section 4); each second the clock jolts once | 220 to 300 ms | linear |
| Time is up | The stage shakes 7 px; the lamp swings; the room dims a little; the clock's own ending; the surface is replaced by the team buttons rising 120 px | 460; 1.7 s; 450; 340 (+520) | linear; land |
| Review | The sheet rises 40%; rows arrive one by one from 18 px | 320; 200 each, 45 apart | out |
| The route | The token moves along the stitched line, its score label grows 7%; the line behind the leader becomes solid; at a station 16 amber ink drops | 300 + 170 per point | smoothstep |
| The winner | The room dims; the winners' stamp lands (as "the team arrives", 60 drops, 9 px shake); the line; a paper card rises and settles at 1.2°; the buttons | 170 (+260); 260 (+620); 340 (+760); 320 (+1050) | in; land |
| The losers' card | 16 to 21 flips about the top edge, each 40 to 160 ms, the gaps growing from 55 to 475 ms (power 2.6); the card settles; a small stamp with the losers' shape seals it | about 4.5 s; 300; 170 (+340) | out; in |
| Forehead | The word comes in from the side; a full-screen flash holds half its time then fades | 220; 420 | land |

**Reduced motion** (the phone's setting or the game's switch): every move becomes a fade of at most 120 ms; no shake, no lamp swing, no ink; tokens jump and the score counts; the clock still runs (section 4).

**Budget (60 frames per second on a mid-range phone).** The background is static (one tiled pattern, two border strips, a medallion, two gradient layers). At most three elements move at once, by transform and opacity only. One particle canvas, at most about 60 circles, alive for under a second at a time. No blur, no backdrop filter, no blend modes, no pictures to decode. The uneven edge of the big stamps is an SVG filter in the prototype; the builds ship a bitmap per stamp (the family's rule).

**Hard spots per platform.** Compose: the stamp landing is `Animatable` scale, rotation and alpha with a callback on the landing frame; the lamp swing is a `rotate` about the top centre of one gradient layer; the run's line is a `Path` with `PathMeasure` and a `PathEffect.dashPathEffect` for the drawn part. SwiftUI: `keyframeAnimator` (or two chained `withAnimation`), `rotationEffect(anchor: .top)`, `Path.trimmedPath(from:to:)`. The site: as in the prototype (WAAPI, `stroke-dashoffset`). The losers' card flip is `rotation3DEffect` about the top edge on iPhone and `rotationX` with `cameraDistance` in Compose; if it stutters, a vertical squash reads the same.

## 6. Sound, event by event

Follows the family principles: paper (a word moved), wood (decided; the route's tokens), the horn (look up); D major pentatonic; good rises, bad falls, neutral has no pitch; three sizes (touch, move, moment). The prototype synthesises all of it (`prototype/src/sound.js`).

| Event (shared class) | Character | Length | Pitch and layers | Must not play |
|---|---|---|---|---|
| A tap on a control (`touch.pick`) | Paper tick | 30 ms | Noise band at 2.6 kHz | On `נכון` and skip (they have their own) |
| A chip or switch (`touch.drop`) | Small wood | 30 ms | Band 780 Hz + 220 Hz body | |
| The team's stamp lands | Heavy wood and a frame drum | 0.5 s | Lowers everything else | |
| Count-in 3, 2, 1 (`clock.tick`); go | Wood with a low note; the same, open | 90 ms; 400 ms | Wood + D4; wood + D5 | |
| The next word (`sign.in`) | Paper slide | 90 ms | Noise sweep 1.7 to 3.4 kHz | |
| Correct (`good.small`) | Wood on the landing frame, then a struck note | 420 ms | A5; in a streak the note climbs A5, B5, D6, E6, F#6, A6 and stays | Within 260 ms of the last tap |
| Streak at 3, 5, 8 | Two soft high notes | 700 ms | D6 then A6, quiet | |
| Skip, free; skip that costs (`pass`) | A low puff and one soft wood; the same and a second wood 90 ms later | 150 ms; 240 ms | No pitch | |
| The pass is punched | A small metal click with paper | 30 ms | 3.1 kHz click | When paused |
| The last five seconds (`clock.last`) | A dry wood tick on A4 each second; the last three louder | 50 ms | 1.25 kHz click + A4 | When paused |
| Time is up (`clock.end`) | A lift-station horn, then a drum and a fall; with the pass a rip, with the ball a low burst | 1.7 s | Horn on D3 + A3, 1.15 s; frame drum; D3 falling to A1 | More than once per turn |
| Who guessed, a team (`move.put`); nobody; a fix in the review | Wood and a note; small wood | 400 ms; 30 ms | Wood + D5; no pitch | |
| A token moves (the route) | A wooden tick for each point; a soft knock when it stops | 35 ms each; 150 ms | Rotating wood pitches, unpitched to the ear | When the score did not change |
| A station | Two bell notes | 1.3 s | D5 then F#5, long tail | |
| The score goes down | A falling zip | 300 ms | Sweep 1.4 kHz to 500 Hz | |
| The winner (`good.big`) | A drum, three rising notes, a fourth, a shimmer and two short horn calls | 2.2 s | D5, F#5, A5, 150 ms apart; D6 | |
| The losers' card | Paper flips and wood ticks that slow down, a knock, then the seal (wood and drum) | about 5 s | No pitch | |
| Forehead correct; forehead skip | Wood and two rising notes; two low woods and a puff | 500 ms; 300 ms | D5 then A5; no pitch (told apart with eyes closed) | |

No sound on app start, in the hub, in settings or on the trip board (only taps); the phone's silent mode silences everything and haptics still play; one switch for sound and one for haptics, shared with Yaniv.

**What a real sound set needs beyond the synthesis.** The synthesised paper is a hiss and the horn is a buzzy chord; they prove timing, size and meaning, not material. From the family's shipping set (about 45 one-shots for both games) this game needs: paper slide and flip (3 variants each), wood soft and hard (3 each), a stamp slam, a tuned struck note sampled on the six ladder notes, a recorded lift-station or alpine horn (long and short), a frame drum, a paper punch and a paper rip. A sound designer for two to three days (shared with Yaniv) or a licensed library; **flagged for Pini**. An optional recorded Hebrew shout at the horn follows the family's voice rules; the game is complete without it.

## 7. Haptics, event by event

The family's five (tick, thump, double, slam, rise); the Android and iPhone calls are in the principles file. The site has none; the prototype uses `navigator.vibrate` only to show the timing.

| Event | Haptic | Prototype pattern (ms) |
|---|---|---|
| A chip, a switch, a fix in the review, each count-in digit, each of the last five seconds, each point of a token, every second flip of the losers' card, a free skip | tick | 8 |
| Correct; who guessed; a token stops; a team token in setup; forehead correct; the forehead ring completes | thump | 18 |
| A skip that costs; forehead skip | double | 14, 90, 14 |
| The team's stamp lands; time is up; the losers' card is sealed | slam (never twice in a turn) | 60, 40, 220 |
| The winner | rise | 10, 100, 16, 100, 24 |

## 8. Accessibility

- **Never colour alone.** A team is a colour, a shape and its name everywhere: orange circle, blue square, green pentagon, violet diamond (the family's seat colours and shapes, so a seat in Yaniv and a team here look alike). Correct and skip differ by place, size, icon and sound.
- **Contrast.** Two pairs only, as the family rules: cream on the cloth and ink on paper or on a team's colour. Computed from the hex values: ink on orange 8.1:1, on blue 7.8:1, on green 9.3:1, on violet 8.6:1; cream on the cloth 11.5:1; ink on paper 15.7:1. The "correct" stamp printed on the card in a team's darker ink is a large shape, not text (orange 3.7:1, green 4.4:1, violet 5.7:1, blue 5.9:1 on paper).
- **Large text.** The game's switch (and the phone's setting) scales labels by 1.2; the word is always fitted to its card, so it does not grow.
- **Reduced motion:** section 5. **Sound off, haptics off:** the clock, the stamp, the pile, the lamp and the shake carry every event.
- **Left-handed:** the skip and the pile swap sides; the forehead's tap halves swap.
- **Screen reader order, round:** team, time left (announced at 30, 10 and each of the last five seconds; never continuously; the clock has the timer role), the word, `נכון`, `דלג` with its cost, pause, the counters. **Who guessed:** the heading, each team by name, `אף אחד`. **Review:** each row reads the word and its result; a double tap changes it; then the total and `לדרך`. **The route:** each team's score, the message, the next step. A blind explainer needs an earphone so the word is not read to the table; noted, not solved here.
- **Touch targets:** `נכון` is the lower 27% of the screen; skip is 52 px high; everything else at least 44 px.

## 9. Interruptions and edge cases

| Case | What happens |
|---|---|
| A call, an app switch, the screen turning off | The clock stops at once. On return: `עצרנו` with `השעון חיכה. המילה הוחלפה.`; `ממשיכים` brings a new word; no point is lost. The screen is kept awake during a round |
| A manual pause | The card is hidden behind the sheet and comes back on `ממשיכים` |
| Leaving a game | From the pause sheet or the small pause control on the handover: `לסיים משחק`. The sheet is the confirmation |
| One team only | Section 3; "who guessed" becomes `ניחשתם?` |
| A very long phrase; a one-syllable word | The text is fitted between 22 and 84 px on up to three balanced lines (the algorithm is in `HANDOFF.md`); both are drawn |
| A place name; a person's name | Places are in the packs (marked `maybe`); no names of people and no brands; no word in Latin letters |
| A double tap by mistake | The input is locked for 260 ms after each tap (420 ms on the forehead); the review fixes the rest |
| A disputed word | The review lets any row be changed before the tokens move; after that the app moves on |
| A tie at the summit | `מילה מכריעה` |
| Every word of a pack was used | The pack is shuffled again, silently; the shelf shows how many are left |
| No tilt sensor, or the site | Forehead mode with taps; the hint line on the card says which side is which, for the room to read |

## 10. Hebrew only, and the other three languages

Every text of this game is Hebrew and is marked Hebrew-only in the strings plan (`HANDOFF.md`). In English, Russian and Georgian the hub shows Yaniv's deck, the trip board and the forfeits, and **this game's pile is absent** (the same mechanism that hides Gudauri-only features on other resorts: a capability true only when the app language is Hebrew). The trip board keeps and shows the word game's records if they exist. No translated screens were designed.

## 11. The hub, the trip board and the losers' card (owned here for both games)

- **Hub.** Title `הערב`. The cloth, the lamp and the medallion; each game is a small stack of its own printed thing with its name as a stamp (the family language's own offer): word cards for `אליאס`, a red-backed deck for `יניב`. Under each, one quiet line. Two dark controls (`הלוח של הטיול`, `משימות`) and a dashed place `בקרוב: עוד משחק לשולחן`. The four existing solo games are not part of this table and are not redrawn here; they stay where they are in the app until their own redesign.
- **What the hub needs from Yaniv** (agreed by message): the tile is its deck with the `יניב` stamp; the status line is `משחק באמצע · סיבוב 4` or last night's result; its two entries are `מול הרכבלים` and `קלפים אמיתיים, אנחנו סופרים` (opened from Yaniv's own first screen).
- **Trip board.** Three parts: this phone's records for `אליאס` (games, words, best streak); the titles of the trip, each a small stamp with its holder and number (eleven in `content/night.json`: five from Yaniv, four from this game, two shared); the nights (date, game, result, the forfeit drawn). A holder is a seat: colour and shape by default; a group name is the open question (decision 55). **In this game the teams are colours, so its titles belong to the table and the night's team, not to a person.** Everything is kept on the phone; nothing is sent (the architect's early condition: on-phone first, and any sharing goes through a review).
- **What Yaniv feeds the board** (agreed by message; its own list is the last section of `docs/handoff/2026-12-03-games-yaniv-design/CONTENT.md`): per game the per-round list (caller, hand sums, gains, landings, who went out), from which games won, rounds won, Yaniv calls, Assafs caught and suffered, exact landings, the longest losing streak, the lowest winning call and a win from last place are computed; the loser is the first seat knocked out (people only), else the highest total. Six seats by shape: circle (the phone's owner), triangle, square, diamond, pentagon, hexagon. Bots never hold titles or draw forfeits.
- **The losers' card.** One shared screen after either game (Yaniv opens it from a secondary button on its end screen, only at a table of people): the losers' colour and shape, a card that flips through the group's list and lands, sealed with the losers' stamp; `עשינו` records it on the board for that night; `עוד אחת` is allowed once; the list is edited on the phone (25 seeds; add and delete).
- **Measurement** (the architect's early condition): game events carry no names and no word contents; nothing here adds an event.

## 12. Names

The game's name in the canvas and the prototype is **`אליאס`** (Pini, 3.12.2026), one constant in one place (`NAME` in `prototype/src/app.js`). It is a boxed game's trademark, so the name in the stores waits for the legal check; the look, the art and every word are our own. Fallback names for that check, in `content/night.json`: **`נו כבר`** (what the team shouts at the explainer; gender-neutral; recommended if another name is needed), **`תסביר`** (says what to do), **`מה שמו`** (what everyone says when the word escapes them). None is close to a boxed game's name as far as is known from memory; no register was checked.

## 13. What is an example, and what was not checked

Example: every score, streak and record on the boards; the Yaniv numbers on the trip board. Not checked: every word, forfeit and title (no native reader yet); the cloth pattern by a Georgian eye (the family's gate); the haptic API names; fonts' licences (Rubik and Suez One are free Google fonts; the legal gate confirms).

## 14. Limits met

- The prototype was played by script in a phone-sized browser with each of the three clocks (two full games, four teams, one team, pause, the forfeit, the board, a forehead turn; no errors). **It was not played on a real phone**, and nothing was heard on a phone speaker or felt as a haptic.
- Tilt is implemented from the standard orientation angles and was not tried on a device; inside the artifact viewer the sensor may be refused, and then the taps are used.
- No model limit was met. Tools we lack: recorded sound (section 6), a device test, a native Hebrew reader, and (as the family language says of itself) an illustrator or print designer who would give the cloth and the stamps a real block-print irregularity.
- Pini had not yet reacted to the family language when this was written. If it changes in the Yaniv session, this game follows.
