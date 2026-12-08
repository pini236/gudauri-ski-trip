# Yaniv: the score display, final proposal "the number wheels" (8.12.2026)

Design only (decisions 94, 95, 98, 99). Nothing under `site/`, `app/` or `server/` changed. Waiting for Pini.
Brief: `docs/handoff/2026-12-08-games-page-and-score/SCORE.md`. Branch `claude/games-yaniv-score-final` (from `claude/games-score-redesign`, not merged).

- **Playable copy (default Yaniv, the new display first, the older ones behind the switch):** https://claude.ai/artifact/3z4DcvvggdZD2EhJnoa3xs (private). Source `../prototype-score/`, built by `python3 design/games-yaniv/score/tools/build_proto.py`. The switch is in the pause sheet (`תצוגת ניקוד`) and on the round-end screen; `סיבוב בדיקה` on the setup screen plays the fixed test.
- **Stills (Hebrew captions, the four questions at the end):** https://claude.ai/artifact/UWXmLtxTwAhRJaACrfwU4L (private). Page `board.html`, pictures `stills/` (26).
- **אליאס with the same wheel:** https://claude.ai/artifact/AZyadYg4rGs9jfTfrGXNot (private). Source `design/games-explain/prototype-progress/` (display `wheels`), built by `python3 design/games-explain/progress/tools/build_proto.py`.

## What Pini asked and what this is

Pini (8.12.2026): the route line cannot show, in real time, how many points I have and how many the others have; he remembers "a spiral of numbers that rotates, and you hear ticks when a number changes for people".

**The number wheels (`drum`, `גלגלי מספרים`):** every seat has one paper window with its total in ink, as large as the band allows. Behind the window are three wheels of numerals (hundreds, tens, units) on a drum. When the score changes the last wheel turns one numeral per point and clicks once per point; the wheel before it moves only while the last passes from 9 to 0, as in a counter. Up turns one way, down the other.

**Against the flip board (`flip`) of the earlier test copy.** It is not the same thing, and the flip board is not what he described: its plates flap, they do not rotate; the hinge line cuts every numeral through the middle; the plates stand apart, so 133 reads as three objects; up and down look the same. The wheels keep the numeral whole, show direction, and the turning itself is the count. In the strip the numerals are set at 29 px against 15 px (five seats). Recommendation: the wheels replace both the route and the flip board. The flip board stays in the switch only for the comparison.

It stays inside "ink on cloth and paper": a paper drum printed in ink, warm paper shade at the top and bottom (not metal), no glass, no glow. It is a counter, not a slot reel: one number per seat, no symbols, nothing spins for chance, points only.

## The display at its three sizes

| Size | Where | What it shows |
|---|---|---|
| Strip | the top band in play (replaces the route, same slot, 314 x 70 pt) | all seats in seat order, me first; over each window the seat's shape and name (mine is a cream label `אני`); under it a 4 pt line of the way to the limit, the last 50 hatched |
| Full | the round-end moment, the round table sheet | the same windows in a grid (2 or 3 columns), a place number in the head, the round's change under the window |
| Final | the end of the game | the full view; seats that are out are grey |

Numeral size in the strip: 34 pt for 2 and 3 seats, 32 for 4, 29 for 5, 24 for 6. In the full view 47 pt for 5 seats, up to 70 for 2.

Marks, none by colour alone: **leader** = the eight-point star and an amber frame (ties share it); **the last 50 points** = hatched bands inside the window, top and bottom, and the hatched end of the line; **out** = grey paper and the word `בחוץ`; **me** = the cream label; **a caught caller** = a red frame while the thirty is added and a red `+35`; **an exact landing** = ochre numerals and a small ring before the change (`○ −68`).
A short number shows a pale zero in the empty wheels (`047`), so every number sits in the same place and the window reads as wheels (question 2).

**Names (decision 100: names can be typed by the player).** A name is one line, never wraps, and is cut with an ellipsis at its end, in the name's own direction (`dir="auto"`: a Hebrew name is cut on the left, a Latin one on the right). Assumed limit for a typed name: **12 characters**. What shows before the cut, measured with typed Hebrew and Latin names on six seats: the strip about 6 letters at six seats (40 pt), 7 to 8 at five (48 pt), the whole 12 at two to four; the full view about 7 letters at five and six seats (51 pt), the whole name at two to four. The shape and colour stay beside every name, so a cut name is still told apart. An empty name leaves the shape alone. Names are never sent anywhere by this display.

"What just changed": at the round end the change is written under every window; when the next round is dealt it stays under the strip's numbers for 7 seconds, then the line to the limit returns.

## Motion (all numbers are the prototype's)

| Event | Motion | Length |
|---|---|---|
| A seat's own points | the unit lifts (scale 1.045, cream frame); the wheels turn, fast first and slow at the end, so the last points are seen one by one; the wheel passes its stop by a fifth of a numeral and falls back | 300 + 18 ms per point, at most 1,000; settle 70 + 150 |
| The thirty of an Assaf | after the caller's own cards, a pause of 190 ms; a red frame; three full turns of the last wheel at an even pace; the unit dips 4 pt on every tenth point | 31 ms per point (930 for 30) |
| An exact landing | the bell and the burst (unchanged), then the drum runs free backward; a wheel that turns faster than 26 numerals a second shows streaks instead of numerals | 500 + 5 ms per point, at most 1,100 |
| Passing the limit | the window shakes 3 pt once and turns grey | 220 |
| The leader changes | the star pops on the new leader, an amber ring opens from the window | 320 to 500 |
| A zero round | an amber ring from the window (as today) | 500 |

Geometry of a drum: four numerals per wheel placed on a cylinder, 0.85 rad between two numerals; a numeral at angle a is moved by sin(a)/0.85 of its height, squeezed to cos(a) and faded to 0.2 + 0.8 cos²(a). The window is 1.12 numerals high in the strip (the neighbours are hidden at rest) and 1.56 in the full view (a third of each neighbour shows, in the shade).

**Reduced motion:** nothing turns; the number changes in place with one click (one heavy knock for an Assaf), the frame and the written change stay. **Sound off:** the frame of the seat being counted, the written change, the ochre numerals and the star carry everything; nothing depends on hearing. **Large text:** names and changes grow; the numerals are already at the size the band allows.

## Sound and haptics (stand-ins, synthesised; names are for the sound set)

| Event | Sound | Haptic |
|---|---|---|
| `wheel.tick`: a point goes up | a dry paper click, 12 ms noise above 3 kHz with a 700 to 480 Hz tap; rises 7 Hz per click; never closer than 38 ms | my wheel only: tick, never closer than 64 ms |
| `wheel.tok`: every tenth point, the next wheel moves | a lower knock, 330 to 190 Hz, 50 ms | |
| `wheel.down`: a point goes down (landing) | a softer click that falls in pitch with every step | |
| `wheel.stop`: the wheel seats | a knock 215 to 96 Hz with a small second click 70 ms later | my wheel: thump |
| `wheel.ten`: each ten of the Assaf thirty | a heavy low knock, 150 to 58 Hz, louder each time; ducks the small sounds | thump on the third, for any seat |
| `wheel.lock`: a seat passes the limit | a dull double knock, then the existing dark tone | slam if it is me (unchanged) |
| An exact landing | the existing bell first, then `wheel.down` clicks, then `wheel.stop` | double (unchanged) |

Up and down are told apart by ear (pitch rises or falls) and by eye (direction). A count of ten is heard as nine clicks and a knock, so a listener hears roughly how much was added.

## The fixed test

Five seats 47 (me), 133, 12, 168, 48, limit 200; Kudebi calls and is caught (5 + 30 = 168); Sadzele gets 32, lands exactly on 200 and goes to 100; two seats change places. Stills: `stills/strip-5.jpg` (in play), `round-1.jpg` to `round-8.jpg` (the change, in order), `after.jpg`. Two seats and six: `strip-2.jpg`, `strip-6.jpg`, `two.jpg`, `six.jpg`. Also `out.jpg`, `over.jpg`, `sheet.jpg`, `xl.jpg`, `ltr.jpg`, `strip-next.jpg`.
Render again: `node design/games-yaniv/score/tools/shots.js <dir> [scene ...] --c drum`; frames of the animation: `node design/games-yaniv/score/tools/film.js <dir> drum 110 60`; whole games: `node design/games-yaniv/score/tools/play.js games 7` (two games played clean in this session, the `drum` one and the `flip` one).

## אליאס

The team climb has the same problem. The wheel alone is too little there (a score of 0 to 45 with two stations needs the stations in view), so it joins the best of the earlier progress concepts, the stamp card: **a card per team with a box per word, the two station boxes and the summit box marked at the row ends, and the team's number on the same paper drum, framed in the team's colour.** A word won = the wheel turns one numeral with its click and a stamp lands in the next box. Display `wheels` (`גלגל וחותמות`) in `design/games-explain/prototype-progress/`, first in its switch. Stills `stills/alias-*.jpg`: three teams at 2, 9 and 10 of 12 (stations at 4 and 8), after the turn, four teams to 30. The snowball clock and the game's cards are untouched.
Not done for אליאס: its own README (`design/games-explain/progress/`) and a film of the change; its fixed test plays in the copy (`סיבוב בדיקה`).

## For the builders

The games are built for Android and iPhone only (decision 102, 8.12.2026); the browser copy is the reference, not a client. One component, `NumberWheels(value: Float, wheels: 3)`, used at two sizes; the strip and the full view are ordinary rows and grids around it. Reference code: `prototype-score/src/score.js` (`roll`, `turn`, `C.drum`, about 110 lines) and `score.css` (about 60 lines), transforms and opacity only.

| | How | Cost against the route |
|---|---|---|
| Android (Compose) | one `Animatable<Float>` per seat; a `Canvas` that draws four measured numerals per wheel with `translate` and `scale(1f, cos)` inside a rounded clip, and one vertical gradient over it; clicks from the `SoundPool` already used for the reveal's ticks; haptic `HapticFeedbackConstants.CLOCK_TICK` (or `VibrationEffect.Composition.PRIMITIVE_TICK` on API 30+) | +1 day |
| iPhone (SwiftUI) | a view with `animatableData` = the value (or `TimelineView(.animation)` while turning); `Canvas` with the ten numerals resolved once; haptic `UISelectionFeedbackGenerator.selectionChanged()` per click, `prepare()` when the score comes on stage. **Not** `.contentTransition(.numericText)`: it slides digits, it has no drum, no neighbours and no carry | +1 day |

Cheap everywhere: no picture, no shader, no blur, no blend mode; 12 text draws per drum; one drum turns at a time. What disappears with the route: the path, the tokens and their overlap rules, the slide of the route into the stage at the round end.
Stage 1 effort becomes Android 17 to 18 and iPhone 18 builder-days (from 16 to 17 and 17).

### Lines to change when Pini approves

- `design/games-yaniv/DESIGN-LANGUAGE.md` line 79, "The route": replace with the number wheels (the first three sections of this file).
- `design/games-yaniv/MOTION.md` lines 19, 71, 72 (the route line never moves; the route slides down; "the points ride"): the motion table above.
- `design/games-yaniv/SOUND.md` lines 28 to 30 (`route.run`, `route.stop`, `route.back`): the sound table above (`wheel.tick`, `wheel.tok`, `wheel.down`, `wheel.stop`, `wheel.ten`, `wheel.lock`).
- `design/games-yaniv/HAPTICS.md` lines 23 and 30 ("my token stops on the route"; the real-cards rule): "my wheel stops" plus the tick per point on my wheel.
- `docs/handoff/2026-12-03-games-yaniv-design/DESIGN.md` lines 20, 26, 68 and 74 (the table's route with tokens; the sheet opens by a tap on the route; the screen reader's "route summary"; the note on tokens instead of the cable).
- `docs/handoff/2026-12-03-games-yaniv-design/HANDOFF.md` line 69: "The call, the reveal, Assaf, the route | 3 | 3 | 2" becomes "... the number wheels | 4 | 4", and the totals (the site column goes with decision 102).
- `docs/handoff/2026-12-03-games-yaniv-build/ANDROID.md` line 9 and `IOS.md` line 9: the effort figures above.
- אליאס, `docs/handoff/2026-12-03-games-explain-design/HANDOFF.md` lines 18 (the route as a path), 47 (a token's place on the route) and 77 (the route's 1.5 days: the card and the wheel are about the same); `DESIGN.md` lines 31, 87 and 116.
- `docs/PARITY.md` sections 27 and 28: no row names the route, nothing to change.

## Questions for Pini (four, on the stills page too)

1. Is this what you remembered? **Recommended: yes; the number wheels replace the route, the flip board is dropped.**
2. The pale zero before a short number (`047`). **Recommended: keep; every number sits in the same place.**
3. The small grey total under each opponent's cards repeats the strip. **Recommended: remove it; the number appears once, large, on top.** (Still shown in the copy.)
4. אליאס: the wheel on the stamp card. **Recommended: yes.**

## Real, example, stand-in, known

Real: the rules and scoring (the shared engine, unchanged), every length and curve above, the order of the round end.
Example: the names and scores in the stills. Stand-in: every sound (synthesised; the recorded set is an open gate of the Yaniv design).
Known: checked in a desktop browser at phone size, by script and in stills; nobody has held it on a phone, so the haptic tick per point was never felt. The strip is in seat order, me first, so an opponent's window is not exactly above that opponent's cards; the shape and the name tie them. A sound designer would lift the click and the heavy knock from good to memorable; nothing else here needs a stronger model or a tool we lack.
The other displays of the earlier session (`pad`, `rank`, `snow`, `lift`) are still in the switch, unchanged and without a README of their own.
