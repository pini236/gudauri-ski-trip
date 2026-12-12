# The friends' descent, redesigned: critique and the new experience (3.12.2026)

Design only. Nothing under `site/`, `app/` or `server/` changed. Waiting for Pini (rule 7).
Canvas: https://claude.ai/artifact/8ALs2VCjVg8fka18a2ECUE ("Gudi: משחקים"), source in `design/games-redesign/`.
Builder notes: `HANDOFF.md` beside this file.
Playable prototype, for feel only: https://claude.ai/artifact/CusPJ6pgmEEYPRmCdM5DiE (source `design/games-redesign/prototype/`).

## 1. Critique of today's game

Read from `site/games/descent/game.js` (496 lines) and played in a browser at 390 x 844, by hand-driven script and a bot that pops every lip.

**Good, and it survives**

- The level is the run's real profile (`PROFILES`, 5 m samples from the elevation model), with the real altitude ticking down and the real lift at the bottom. Nothing else in the stores has Gudauri's own runs.
- One finger: hold to crouch, let go to jump, with a narrow "perfect" window at the lip. A real skill on one input.
- The crew. Friends wait along the run, join the line, and replay every jump and flip in your tracks a beat later. This is the game's heart and its name.
- The ghost of your best time on each run.
- Khachapuri as coins and the Gudauri dog.
- Squash and stretch, the slow-motion beat on a landed flip, offline, tiny.

**Flat, confusing or cheap**

1. **A manual before the first run.** The start screen has about 20 controls and 9 blocks of explanation: a paragraph, six coats, five runs, two toggles, two "how to" boxes, a six-item legend, and a data disclaimer. The player chooses a coat, a run, the avalanche and the ghost before knowing what any of them is.
2. **The first minute punishes.** The avalanche is on by default. The bot that pops every lip was caught on the default run (Tatra 2) after 33 seconds: "782 m of 2,270", zero stars, a full result card. A new player gets there sooner.
3. **You cannot see the hero.** The skier is about 45 px tall on an 844 px screen, the bottom half of the screen is empty snow, and the pines in front of the piste cover the skier and what is coming. Only two friends of the line fit behind the leader.
4. **One input, two meanings in conflict.** Holding is both "tuck for speed" and "load the jump", and letting go always jumps (1.5 to 4.3 m high). You cannot tuck without jumping at the end, including in the wind zones that ask you to hold.
5. **Words instead of feedback.** An 84 px button bar whose label changes all the time ("jump", "release!", "flip", each with a second line), plus coach tips, banners and signs. The app's rule is no explanatory lines.
6. **Too many numbers.** Time, speed, altitude, gap to the ghost, combo, coins, crew dots and a mini map. The speed reads 91 km/h on a real blue run.
7. **The threat is invisible.** The avalanche is a white gradient on white snow.
8. **Falls spiral, and there is no way out.** A fall loses the last friend for the rest of the run, so the second star is gone at the first fall. There is no pause, no restart and no exit during a run; a retry is two taps and a three-second countdown.
9. **The world is not Gudauri.** Pines (the resort is above the tree line), rocks on groomed pistes, a gully with water, and a snowcat driving up an open run that the game asks you to jump over. The footer admits they are invented.
10. **Five runs, one level.** Same light, same obstacles, same beats every 170 m; only the length and the density change. Everything is open from the start, so there is no reason to move on.
11. **Three rewards that compete.** Time (the record and the ghost), points (the group table) and stars, with four numbers and three goals on the result card.
12. **An old look.** Karantina signs and orange banners from the site's first language, one fixed bright day, a low-resolution mirrored panorama, sound off behind an emoji.

## 2. The idea

**One day in Gudauri, six real runs, one line of friends.** The runs are played in the order of a ski day, each at its own hour in the light of the app's painted mountain: morning on Pirveli, noon on Kikilo 1, afternoon on Tatra 2, sunset on Sadzele 3, the blue hour and a storm on Sadzele 1, and Pirveli again at night under its lamps (the only lit run in the data). The story is told by the light, without a word.

The side view stays, because it is the honest view: the only thing we truly know about a run is its profile, the same profile the run card shows. No piste width, trees or rocks are invented.

## 3. Core loop and feel

- **Input: one finger, anywhere on the screen.** On snow: finger down = crouch (less drag, loads the jump over 0.32 s); finger up = extend. At a lip (3.4 m window, drawn as a dye line) the extension is a real jump, bigger with a full load; anywhere else it is a small hop (62% of the pop), so tucking for speed no longer ends in a big jump. In the air: finger down = spin (backflip), finger up = level out. The rest of the physics is today's (drag, friction, gravity shaping, spin rate, landing tolerances), which is tuned and tested on three platforms; the prototype's pop is `5.2 + 3.6k` m/s against today's `5.4 + 3.8k`, and the build should keep today's.
- **The dye line is the tutorial and the button.** The take-off zone is painted on the snow like a park lip. While the finger is down near it, the line fills white; released when full, it flashes. No pad, no labels.
- **Camera.** The skiers are about one and a half times bigger (65 to 80 px tall), the line is tighter (3.0 m apart, 4.2 today), and the leader sits 30% from the trailing edge and moves forward as the line grows, so all six are in frame. The action sits at 60% of the height, under a big sky.
- **The wave.** Every friend repeats each scored move (perfect pop, clean landing, flip) a beat later and scores it again: "+100" pops over each of them in their coat colour. Each friend has a note of a pentatonic chord, so a full line landing is an arpeggio. This replaces the combo counter and the "x(1+crew)" multiplier: the multiplier is the line, and you watch it work.
- **Falls.** A fall costs a second, the wave, and the last friend drops out of the line. He is not lost: he chases (visible, puffing) and rejoins after 6 s without another fall. A second fall while he is still behind sends him home for this run. One fall is forgiven, two in a row cost a friend.
- **No hard fail.** Every run ends at the lift. Mastery is stars, the record and the score.
- **Onboarding.** The first launch opens on the snow at the top of Pirveli with a ring where the thumb rests; a touch starts. The first three lips slow time slightly while the line fills. Friends join by themselves. The run select appears only after the first finish. The coat is chosen later, from the avatar on the select screen.
- **Retry.** Pause has "from the start"; after a fall a "from the start" chip shows for 3 s. Restart is 0.5 s, no countdown.

## 4. The six runs

All profiles are the ones the game ships today (after the same trim). `kickers` are placed by rule in the prototype; the build gets hand-tuned layouts (handoff).

| # | Run | Light | Adds | Third star |
|---|---|---|---|---|
| 1 | Pirveli, green, 1.1 km, 159 m | morning | the pop on the line; small jumps; cannot fail | 5 pops on the line |
| 2 | Kikilo 1, blue, 1.2 km, 316 m | noon | bigger jumps, flips, deep powder that slows | 3 flips |
| 3 | Tatra 2, blue, 2.3 km, 495 m | afternoon | the long one: ice, the dog asleep on the piste (hop over, it joins) | reach the last chair in time (par 1:58) |
| 4 | Sadzele 3, red, 1.3 km, 347 m, from 3,242 m | sunset | ridge wind (hold to tuck), a fog bank where only poles and coats show | no falls |
| 5 | Sadzele 1, black, 2.0 km, 455 m | blue hour | the storm front behind; everything together | stay ahead of the storm |
| 6 | Pirveli at night | night | the lit run: more jumps, the score run | 6,000 points |

Stars on every run: reach the lift; the whole crew arrives; the run's own challenge. 18 stars. Runs open in order, one star (finishing) opens the next; the night run opens at 10 stars.

**The storm replaces the avalanche.** Only on Sadzele 1, and it is the level, not a toggle. A wall of cloud rolls down behind (same chase curve as the avalanche). When it passes you the run does not end: the screen goes white, a headwind slows you, and you ski by the poles and the coats until you outrun it. Reasons: the avalanche ends a beginner's first run, it is white on white, and an avalanche on a named real piste of a real resort is a poor joke for the resort's own app. Question 1 for Pini.

**Removed:** rocks, the gully, the snowcat as an obstacle, pines, the speed readout, the coin counter, the combo box, banners, coach text, the copy-result paragraph.

## 5. Scoring, records and contracts

Unchanged contracts: `game_start {game, level}`, `game_end {game, level, score, seconds, completed, best}`, `score` = the points shown at the end, `best` = a faster time on that run, device records and stars per run, the ghost per run, the best score to the group table through the existing queue.

- Points: perfect pop 40, clean landing 20, flip 100 each, repeated per friend in the line; khachapuri 10; friend joined 150; at the lift: 200 per friend plus `max(0, 600 - 3 * seconds)`. The same scale as today (a strong run is 5,000 to 8,500).
- `level` gains a sixth value for the night run. `completed` is true for every run that reaches the lift (always, unless the player leaves).
- Records already saved (stars, best times, ghosts, group scores) stay valid; see the architect questions in the handoff.

## 6. Screens (canvas pages "המסכים" and "שפות וטקסט גדול")

| Board | What |
|---|---|
| `S01` | the tile on the games page: a live picture, stars 7 of 18, "continue" |
| `S02`, `S03` | first launch on the snow; the first lip with the filled thumb ring |
| `S04`, `S05` | run select on the app's painted mountain: the five lines, the chosen one lit, the run card (real profile, three goals, record, ghost switch) |
| `S06` | coat and hat sheet |
| `P1` | the play HUD: pause, the run's real profile with the friends still waiting, score and time, the third star's progress and the altitude |
| `P2`, `P3` | the line filling under the crouch; the wave at sunset |
| `P4`, `P5` | the storm behind; inside it |
| `P6` | Pirveli at night |
| `P7`, `P8` | a fall with the "from the start" chip; the friend catching up |
| `P9` | pause: continue, from the start, sound, haptics, exit |
| `P10` | the ghost, with the gap in seconds |
| `F1`, `F2` | result: stars, score, time and record, group place, next run; dark theme without a record |
| `E1`, `E2` | loading keeps the frame (site); records cannot be saved (private browsing) |
| `L1` to `L3`, `B1` | English play (left to right), Russian select, Georgian result, big text |

Rules that the boards imply:

- **Direction.** The world scrolls in reading direction: right to left in Hebrew, left to right in English, Russian and Georgian, matching the mirrored run profile of the run card (IP9). The camera looks across the run from the other side, so the skyline and the sun are the real ones for that side: in Hebrew the Sadzele runs look west, into the sunset.
- **Chrome follows the phone's theme, the world follows the run's hour.** Glass sheets and cards are day or night by the app theme; the HUD is dark glass with white text on every light.
- **Haptics.** Proposed beyond iPhone rule IP3: a light tick on a perfect pop (it is an end of hold), a soft impact on a landing, one tick per friend in the wave, the error pattern on a fall. Off with the setting. Question 5 for Pini.
- **Sound.** Follows the app's sound setting from the first run (today it is off until tapped): ski hiss by speed, wind, the pop, the landing, the wave's notes, khachapuri blips, one bark, a cheer at the lift. No music.
- **Reduced motion.** No slow motion, no screen shake, no zoom kick, no speckles; cuts instead of sheet springs.

## 7. What is real and what is the game's

Real, from the repo: the shape of each run (the shipped profiles, drawn 1.5 times steeper as today), altitudes, lift names, piste colours, that only Pirveli is lit, the skylines (elevation model, three distance bands), the sun's place for each hour on 12.1.2027, the light colours (the painted mountain's own table), the run lines on the select screen (the picture's own projection).
The game's: jumps and their dye lines, powder, ice, wind and fog zones, the storm, the hour assigned to each run, the lift pylons and cabins beside the run (symbols), lamp positions, the dog, khachapuri.
An "about" line in the pause sheet's footer or the store text should say so in one sentence; it does not belong on the play screens.

## 8. Not done, and limits

- The six level layouts are generated by rule; they are not tuned by play. The par time of Tatra 2 and the 6,000 points of the night run are first guesses from the bot.
- The prototype engine (`design/games-redesign/tools/render/engine.js`) drew every still and runs the playable page; it was tested by script in a phone-sized browser and has not been played by a person on a phone. It adds one thing the old game lacks: a push out of the gate (10 m/s), because the tops of the real runs are nearly flat and the first ten seconds crawled.
- Russian and Georgian strings on the boards are mine and unchecked; they go to the content session.
- Sound exists only as a spec.
- The boards were checked in a local render (`tools/preview.py`), not inside the canvas.
