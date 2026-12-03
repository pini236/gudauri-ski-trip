# The explaining game (`תסביר`) and the evening hub: the design (3.12.2026)

Design only (decisions 94 and 95). Nothing under `site/`, `app/` or `server/` changed. Waiting for Pini.
Brief: `docs/handoff/2026-12-03-games-evening-design/COMMON.md` and `EXPLAIN.md`. Builder notes: `HANDOFF.md` here.

- **Canvas "Gudi: תסביר":** https://claude.ai/artifact/GAzNBDZ1Ls1nLm7S7yEbXa (source `design/games-explain/project/`)
- **Playable prototype (the reference the builders match):** https://claude.ai/artifact/Nw1oE13dV4Uc1Em4ArcNCy (source `design/games-explain/prototype/`)
- Content: `design/games-explain/content/packs.json` (475 sample words, seven packs), `content/night.json` (25 forfeits, 11 titles, 3 names).
- Shared sound and haptic rules: `design/games-yaniv/SOUND-HAPTICS-PRINCIPLES.md` (the Yaniv session's; this game follows it).

## 1. The idea in one paragraph

The phone is a sign on a cable. A word hangs on a white sign over the app's painted mountain; a correct word is stamped and rides the cable up to become a lit lantern, a skipped word drops into the snow. The clock is the day ending: the sun crosses the sky and sets behind the real ridge while the mountain's light goes from afternoon to sunset, and when the horn sounds it is the blue hour. Between rounds the teams' cabins climb the real chain of lifts Pirveli, Soliko, Kudebi at night, from the village (1,993 m) to the top of Kudebi (2,985 m). The lower third of the screen is one surface in the team's colour: `נכון`.

## 2. Screens and states (all on the canvas, all in the prototype unless marked)

| Screen | What is on it | States drawn |
|---|---|---|
| Hub `הערב` | The evening games: `תסביר`, `יניב`, the trip board, the forfeits, a quiet dashed slot for the next game. The existing solo games stay below it under their own heading (not redrawn here) | default; other languages (the word game is absent) |
| Setup | The first screen is the start. Mode (`מעבירים טלפון` / `על המצח`), teams (four tokens, 1 to 4 on), packs, clock (30, 45, 60, 90), skip (−1, 3 free, free), climb (15, 30, 45), `מתחילים`. Everything remembered | default (2 teams, 60 s, −1, 30); four teams; forehead |
| Packs | A shelf: name, three words as a taste, how many words and how many are left before the pack repeats, a switch. The later pack `אסור להגיד` with its card | default |
| Handover | The team's colour floods the screen from the bottom, the shape drops in, the name, one line, `מוכנים`. Count-in 3, 2, 1 on the colour, so nobody sees the word early | a team; the black team; `מילה לכולם`; `בלי מילים`; `מילה מכריעה`; the count |
| Round | Pause, team, counters (correct, skips); the sun with the seconds inside it; the cable with ten lanterns; the sign; skip (small, far side); streak; `נכון` (27% of the height, full width) | start; middle; the stamp; a streak with snow; a long phrase; a short word; the last five seconds; black team; three free skips; left-handed; large text; no-words round; open word |
| Who guessed | The last word stays on the sign; team buttons (colour, shape, name) and `אף אחד` | two teams; four; one team (`ניחשתם?` yes / no) |
| Review | Every word of the round with its result; tap to fix; the total; `לרכבל` | default |
| Cable | The night mountain, the lit chain, cabins, the scoreboard, the two stations, the message, the next step | a move; four teams; the last lap |
| Winner | The lanterns light from the village to the summit in the team's colour, the sign drops, three numbers, confetti | default |
| The losers' sign | A signpost that flips through the list and lands; `עשינו`, `עוד אחת` (once); edit the list | landed; the editor |
| Trip board | This phone's records, the titles of the trip (both games), the nights | default |
| Pause | `עצרנו`; after an interruption `השעון חיכה. המילה הוחלפה.` | manual; after a call |
| Settings | Sound, haptics, left hand, large text, less motion, start the words again | default |
| Forehead | Landscape: `על המצח` with a ring that fills when the phone is upright, count-in, the word across the whole screen, a flash for each result, the recap | place; word; correct; skip; recap |

There is no loading screen: the packs and the four pictures ship with the app; the first screen is ready when it appears. There is no error screen: nothing is fetched. Storage failure (the remembered settings or the used-words list cannot be saved) is silent: the game plays with defaults and may repeat words sooner.

## 3. The rules as designed (working defaults; all are settings)

- 60 seconds; correct +1; skip −1 (or three free skips then −1, or free); a team's score never goes below 0.
- When the horn sounds the word on the sign is open to every team: whoever guessed gets +1 (the explaining team too).
- The climb is 30 points (15 short, 45 long). Stations at one third and two thirds. **Station 1, `מילה לכולם`:** the team that arrives explains one word to the whole table, 30 seconds, +2 to the team that guesses. **Station 2, `בלי מילים`:** that team's next round is acted without speaking: 45 seconds, verbs only, every word is worth 2.
- Every team plays the same number of rounds: when a team reaches the summit the lap is finished (`סיבוב אחרון`); the highest score wins; a tie is settled by `מילה מכריעה` between the tied teams, explained by the youngest at the table (the app does not judge; it keeps the pace).
- One team only: the same game with no opponents; the result is the number of rounds to the summit.
- No word repeats until its pack is used up; the order is remembered on the phone per pack.
- Forehead: the same packs, the same clock; tilt down for correct, up for skip; the site and any phone without the sensor tap the right half for correct and the left for skip (swapped for left-handed). No teams and no cable: each turn has a score; the best is kept on the trip board.

## 4. Motion spec

Easing names: **out** = `cubic-bezier(.2,.8,.25,1)`, **spring** = `cubic-bezier(.2,.9,.3,1.2)` (one small overshoot), **in** = `cubic-bezier(.5,0,.8,.4)`, **smooth** = smoothstep. What stays still is as important: the `נכון` surface, the skip button and the counters never move during a round.

| Moment | What moves, in order | Time | Easing |
|---|---|---|---|
| Any screen change | The mountain slides vertically to the new framing; the light crossfades | 700 ms; light 400 to 900 ms | smooth |
| A sheet opens | From 60% below, with the dim | 240 to 320 ms | out |
| The team arrives | 1 colour floods as a circle from the bottom centre; 2 the shape drops and settles (from −70 px, 0.4 scale, −40°); 3 the name rises 30 px; 4 the line fades; 5 the button rises | 460; 520 (+140); 320 (+300); 300 (+460); 320 (+520) | smooth; out; out; linear; spring |
| Count-in | Each digit: 1.7 to 1 scale and in, hold, out to 0.8 | 640 ms each, 650 apart | linear |
| The first word | The colour fades; the sign drops on its rods from above and settles 1.5° | 360; 420 | out |
| The next word | Slides in along the cable from the far side, swings 5°, −2.2°, 0 about the cable | 340 ms | out |
| Correct | 1 a ripple from the finger on the surface; 2 the stamp lands (2.8 to 0.92 to 1, −24° to −12°); 3 the sign dips 5 px, shrinks to 6% and flies to its lantern, which lights on arrival; 4 ten snow puffs at the stamp; the next word is already sliding in (parallel, never waits) | 420; 120; 330; about 400 | out; in-out; in |
| A streak | From three: the count pops (1.35 to 1). At 3, 5 and 8 the snowfall thickens; at 8 the lanterns turn white | 220 ms | spring |
| Skip | The sign unhooks on one rod (−13°), falls 560 px turning to −36° and fades; the lanterns go out at once; a costly skip flashes the skip counter red | 380; 320 | in |
| The clock | The sun moves every frame (252 px across, down to the ridge); its glow grows to 1.9 times; the light blends afternoon to sunset | the whole round | linear |
| The last five seconds | The sun's lower edge touches the ridge at exactly five; each second a large digit pops (1.5 to 1) and a red vignette pulses, stronger for the last three | 260; 900 | spring; linear |
| Time is up | The stage shakes 7 px; the sign swings 7°, −5°, 3°, −1.5°, 0; the light falls to the blue hour; the surface is replaced by the team buttons rising 120 px | 460; 900; 900; 340 (+520) | linear; out; smooth; spring |
| Review | The sheet rises 40%; rows arrive one by one from 18 px | 320; 200 each, 45 apart | out |
| The cabin climbs | The light falls to night; the cabin moves along the real lift line, its score card grows 8%; the cable's lanterns light up to the leader; arriving at a station: a gold puff | 700; 340 + 150 per point | smooth |
| The winner | 1 the cable's lanterns light from the village to the summit, 22 ms apart, in the team's colour; 2 the sign drops and settles (−4° to 1.5° to 0); 3 confetti from the summit, then from the middle; 4 the buttons rise | 1.3 s; 620 (+200); at 0.9 and 1.4 s; 320 (+1100) | linear; out |
| The losers' sign | 18 to 23 flips about the top edge, each 40 to 160 ms, the gaps growing from 55 to 475 ms (power 2.6); the landing: 1.22 to 0.97 to 1 with a 5 px shake and 18 puffs | about 4.5 s; 320 | out |
| Forehead | The word rises 40 px and grows from 0.9; a full-screen flash holds half its time then fades | 200; 420 | spring |

**Reduced motion** (the phone's setting or the game's switch): every move becomes a fade of at most 120 ms; no shake, no particles, no snowfall, no camera move; the flood is a cut; the cabin jumps to its place and the score counts; the light cuts between its four states; the sun still moves (it is the clock) and the last five seconds still show digits without the pulse.

**Budget (60 frames per second on a mid-range phone).** Cheap: transforms and opacity on at most three elements at once; the crossfade of two full-screen pictures; one particle canvas (at most about 120 small circles or rectangles; it stops when empty). Not cheap, with the fallback: background blur behind glass on older Android (use the solid glass colour); the "screen" blend of the sun's glow (use a plain radial gradient with alpha); decoding four pictures of 780 x 1688 (decode once at launch of the game, keep them; about 5 MB each in memory). Nothing animates layout; the sign's text size is computed once per word.

**Hard spots per platform.** Compose: the sun behind the ridge is a `Path` from `ridge` in `scene.json` used with `clipPath`; the sign's pendulum needs `graphicsLayer` with `transformOrigin` above the sign; particles in one `Canvas` with `withFrameNanos`. SwiftUI: the same with a `Shape` mask, `rotationEffect(anchor:)` and a `TimelineView` + `Canvas`; the flood is a `Circle` scaled from the bottom. The site: as in the prototype (WAAPI, one canvas). The split-flap feel of the losers' sign is a `rotation3DEffect` about the top edge on iPhone and `rotationX` with `cameraDistance` in Compose; if it stutters, a vertical squash (`scaleY` 0.1 to 1) reads the same.

## 5. Sound, event by event

Follows the family principles: paper (a word moved), wood (decided), steel and cable (the score moved), horn (look up); D major pentatonic; good rises, bad falls, neutral has no pitch; three sizes. The prototype synthesises all of it (`prototype/src/sound.js`).

| Event (shared class) | Character | Length | Pitch and layers | Must not play |
|---|---|---|---|---|
| A tap on a control (`touch.pick`) | Paper tick | 30 ms | Noise band at 2.6 kHz | On `נכון` and skip (they have their own) |
| A chip or switch (`touch.drop`) | Small wood | 30 ms | Band 780 Hz + 220 Hz body | |
| The team arrives (air) | A rising whoosh | 300 ms | Noise sweep 320 Hz to 1.9 kHz | With reduced motion it stays (it is information) |
| Count-in 3, 2, 1 (`clock.tick`) | Wood with a low note | 90 ms | Wood + D4 triangle | |
| Go | The same wood, open | 400 ms | Wood + D5 | |
| The next word (`sign.in`) | Paper slide | 90 ms | Noise sweep 1.7 to 3.4 kHz | For the first word of a round (the drop is silent under the go note) |
| Correct (`good.small`) | Wood, then a struck note | 420 ms | Wood on the contact frame; A5; in a streak the note climbs A5, B5, D6, E6, F#6, A6 and stays | Within 260 ms of the last tap (the input is locked) |
| Streak at 3, 5, 8 | Two soft high notes | 700 ms | D6 then A6, quiet | |
| Skip, free (`pass`) | A low puff and one soft wood | 150 ms | Low-passed noise 520 Hz; no pitch | |
| Skip that costs (`pass`) | The same and a second wood 90 ms later | 240 ms | No pitch | |
| The last five seconds (`clock.last`) | A dry wood tick on A4 each second; the last three louder | 50 ms | 1.25 kHz click + A4 | When paused |
| Time is up (`clock.end`) | A lift-station horn, then a drum and a fall | 1.7 s | Horn on D3 + A3 (four detuned saws, low-passed) 1.15 s; frame drum; D3 falling to A1 0.6 s. Lowers everything else by 12 dB | More than once per turn |
| Who guessed, a team (`move.put`) | Wood and a note | 400 ms | Wood + D5 | |
| Nobody; a fix in the review | Small wood | 30 ms | No pitch | |
| The cabin runs (`cable.run`) | A steel hum for the length of the move, a click for each point that rises with the score | 0.5 to 2.5 s | 58 Hz saw low-passed with a 13 Hz flutter; clicks from 1.3 kHz | When the score did not change |
| The cabin stops (`cable.stop`) | A clunk | 150 ms | Band 700 Hz + 110 Hz | |
| A station | The clunk and two bell notes | 1.3 s | D5 then F#5, long tail | |
| The score goes down (`cable.back`) | A falling zip | 300 ms | Sweep 1.4 kHz to 500 Hz | |
| The winner (`good.big`) | A drum, three rising notes, a fourth, a shimmer and two short horn calls | 2.2 s | Drum; D5, F#5, A5, 150 ms apart; D6; horn 0.22 s and 0.5 s | |
| The losers' sign turning | Wood ticks that slow down | about 4.5 s | Five rotating pitches of wood, unpitched to the ear | |
| The losers' sign lands (`turn.over`) | A heavy wood slam and the drum | 0.6 s | Lowers everything else | |
| Forehead correct | Wood and two rising notes | 500 ms | D5 then A5 (told from skip with eyes closed, in a loud room) | |
| Forehead skip | Two low woods and a puff | 300 ms | No pitch | |

Rules that hold everywhere: no sound on app start, in the hub, in settings or on the trip board (only taps); the phone's silent mode silences everything and haptics still play; the first sound of a session is never a full-level moment; one switch for sound and one for haptics, shared with Yaniv, in the hub's settings and the pause sheet.

**What a real sound set needs beyond the synthesis.** The synthesised paper is a hiss and the horn is a buzzy chord; they prove timing, size and meaning, not material. The shipping set is the family's (about 45 one-shots for both games, see the principles file); this game needs from it: paper slide (3 variants), wood soft and hard (3 each), sign slam, a tuned struck note sampled on the six ladder notes (a kalimba-like or struck-metal tone), a recorded lift-station or alpine horn (one long, one short), a frame drum, a cable run loop of 1.2 s and a clunk. A sound designer for two to three days (shared with Yaniv) or a licensed library; **flagged for Pini**. An optional recorded Hebrew shout at the horn (a friend's dry "זמן!") follows the family's voice rules; the game is complete without it.

## 6. Haptics, event by event

Names are the family's five (tick, thump, double, slam, rise); the Android and iPhone calls are in the principles file. The site has none; the prototype uses `navigator.vibrate` only to show the timing.

| Event | Haptic | Prototype pattern (ms) |
|---|---|---|
| A chip, a switch, a fix in the review, each count-in digit, each of the last five seconds, each point of the cabin, every second flip of the losers' sign | tick | 8 |
| The team arrives; correct; who guessed; the cabin stops; a team token in setup; forehead correct; the forehead ring completes | thump | 18 |
| A skip that costs; forehead skip | double | 14, 90, 14 |
| A free skip | tick | 8 |
| Time is up; the losers' sign lands | slam (once per turn) | 60, 40, 220 |
| The winner | rise | 10, 100, 16, 100, 24 |

## 7. Accessibility

- **Never colour alone.** A team is a colour, a shape (red triangle, blue square, green circle, black diamond) and its name, everywhere a team appears. Correct and skip differ by place, size, icon and sound. The black team's surface is near-black with a light outline where it sits on dark glass.
- **Contrast.** White on each team colour, computed from the hex values: red 4.7:1, blue 4.8:1, black 18:1, green 4.4:1. Green is under 4.5:1, so only large bold text (21 px and up) sits on it, which needs 3:1; if small text is ever placed on a team colour, darken the green. The gold of `מילה לכולם` carries dark ink at 10:1. Controls over the picture sit on dark glass, because the picture runs from bright afternoon snow to night.
- **Large text.** The game's switch (and the phone's setting) scales labels by 1.22; the sign's text is fitted to the sign, so it does not grow; the surface, the skip and the counters keep their places.
- **Reduced motion:** section 4. **Sound off, haptics off:** the digits, the vignette, the lanterns, the stamp, the flash and the shake carry every event.
- **Left-handed:** the skip and the streak swap sides; the forehead's tap halves swap.
- **Screen reader order, round:** team, seconds left (announced at 30, 10 and each of the last five; never continuously), the word, `נכון`, `דלג` with its cost, pause, the counters. **Who guessed:** the heading, each team by name, `אף אחד`. **Review:** each row reads the word and its result and says that a double tap changes it; then the total and `לרכבל`. **Cable:** each team's score in order, the message, the next step. Events are announced as short lines ("נכון, 4 ברצף", "הזמן נגמר"). A blind explainer needs an earphone so the word is not read to the table; noted, not solved here.
- **Touch targets:** `נכון` is the lower 27% of the screen; skip is 52 px high and at least 96 px wide; everything else at least 44 px.

## 8. Interruptions and edge cases

| Case | What happens |
|---|---|
| A call, an app switch, the screen turning off | The clock stops at once. On return: `עצרנו` with `השעון חיכה. המילה הוחלפה.`; `ממשיכים` brings a new word; no point is lost. The screen is kept awake during a round |
| A manual pause | The word is hidden behind the sheet and comes back on `ממשיכים` (nobody thinks during a pause, nothing is lost) |
| Leaving a game | From the pause sheet or the small pause button on the handover: `לסיים משחק`. No confirmation dialog; the sheet is the confirmation |
| One team only | Section 3; "who guessed" becomes `ניחשתם?` |
| A very long phrase; a one-syllable word | The text is fitted between 22 and 76 px on up to three balanced lines (the algorithm is in `HANDOFF.md`); both are drawn |
| A place name; a person's name | Places are in the packs (marked `maybe`); packs have no names of people and no brands; a word in Latin letters is not used |
| A double tap by mistake | The input is locked for 260 ms after each tap (420 ms on the forehead); the review fixes the rest |
| A disputed word; a table that argues | The review lets any row be changed before the cabin moves; after that the app moves on |
| A tie at the summit | `מילה מכריעה` |
| Every word of a pack was used | The pack is shuffled again, silently; the shelf shows how many are left |
| A phone with no tilt sensor, or the site | Forehead mode with taps; the hint line on the screen says which side is which, for the room to read |

## 9. Hebrew only, and the other three languages

Every text of this game is Hebrew and is marked `he` only in the strings plan (`HANDOFF.md`). In English, Russian and Georgian the hub shows `יניב`'s tile (translated), the trip board and the forfeits, and **the explaining game's tile is absent** (the same mechanism that hides Gudauri-only features on other resorts: a capability `has('wordgames')`, true only when the app language is Hebrew). The trip board keeps and shows the word game's records if they exist, with the title names untranslated. No translated screens were designed.

## 10. The hub, the trip board and the losers' sign (owned here for both games)

- **Hub.** Title `הערב`. Two picture tiles (the sign on the cable for this game; a neutral fan of cards as a placeholder until the Yaniv session supplies its motif and status line), two glass buttons (`הלוח של הטיול`, `משימות`), a dashed slot `בקרוב: עוד משחק לשולחן`. The four existing games move below under `לבד` and are not redrawn here.
- **Trip board.** Three parts: this phone's records for the word game (games, words, best streak), the titles of the trip (eleven, in `content/night.json`; five from Yaniv, four from this game, two shared), the nights (date, game, result, the forfeit that was drawn). A holder is a seat: colour and shape by default; the group name is the open question (decision 55). **In this game the teams are colours, so its titles belong to the table and the night's team, not to a person.** Nothing leaves the phone.
- **What Yaniv feeds the board** (proposed to the Yaniv session by message; its corrections are folded in when they arrive): per finished game and per seat: games played and won, rounds won, Yaniv calls, Assafs caught and suffered, exact landings, the longest losing streak, the lowest winning call, slapdowns, first out, a win from last place; the game's loser seat; the date. Bots never hold titles or draw forfeits.
- **The losers' sign.** One shared screen after either game: the losers' colour and shape, a signpost whose sign flips through the group's list and lands; `עשינו` records it on the board for that night; `עוד אחת` is allowed once; the list is edited on the phone (25 seeds; add and delete).

## 11. Names

Three proposals for the legal check and for Pini, in `content/night.json`: **`תסביר`** (the working name; says what to do; recommended), **`נו כבר`** (what the team shouts; gender-neutral; the alternative if a neutral name is wanted), **`מה שמו`** (what everyone says when the word escapes them; dry, ours, a little less clear as an invitation). None is close to a boxed game's name as far as is known from memory; no register was checked.

## 12. What is real and what is an example

Real: the mountain picture and its four lights (the app's own `peak.py`), the ridge the sun sets behind (the picture's own skyline), the three lift lines and the altitudes 1,993, 2,148, 2,690 and 2,985 m (the elevation model), the piste colours. Example: every score, streak and record on the boards; the Yaniv numbers on the trip board; the Yaniv tile. Unchecked: every word, forfeit and title (no native reader yet); contrast figures; haptic API names.

## 13. Limits met

- The prototype was played by script in a phone-sized browser (two full games, four teams, one team, pause, the forfeit, the board, a forehead turn; no errors). **It was not played on a real phone**, and nothing was heard on a phone speaker or felt as a haptic.
- Tilt is implemented from the standard orientation angles and was not tried on a device; inside the artifact viewer the sensor may be refused, and then the taps are used.
- No model limit was met. Tools we lack: recorded sound (section 5), a device test, and a native Hebrew reader.
