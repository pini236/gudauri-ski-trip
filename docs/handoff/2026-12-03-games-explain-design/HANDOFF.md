# The explaining game and the evening hub: builder handoff (3.12.2026)

**Not to be built before:** Pini's approval of the canvas; the legal check of the name and the store text; a native read of the word packs; the architect's review (rule 11: a capability on three platforms, new shared data files, a new storage area on the phone). Design: `DESIGN.md` here. The reference for look, motion, sound and timing is the prototype (https://claude.ai/artifact/Nw1oE13dV4Uc1Em4ArcNCy, source `design/games-explain/prototype/src/`); where this text and the prototype differ, section 6 says which one is right.

## 1. What each platform builds (no shared code)

Site (`site/`, a games page module), Android (Compose), iPhone (SwiftUI). The same screens, rules, timings and data files; each in its own idiom.

| Part | Site | Android | iPhone |
|---|---|---|---|
| Hub, setup, packs shelf, settings, pause | DOM | Compose | SwiftUI |
| The scene: four pictures, the light blend, the sun clipped by the ridge | Four `<img>` and a CSS `clip-path` polygon | Four bitmaps in a `Box`, `clipPath(Path)` | Four images, a `Shape` mask |
| The sign, the stamp, the lanterns, the surface | DOM + WAAPI | `graphicsLayer` + `Animatable` | `rotationEffect(anchor:)`, `withAnimation`, keyframes |
| Particles (puffs, snowfall, confetti) | One 2D canvas | One `Canvas` with `withFrameNanos` | `TimelineView` + `Canvas` |
| The cable | SVG path from `scene.json` | `Path` from the same points | `Path` from the same points |
| Forehead | Taps only | `TYPE_GAME_ROTATION_VECTOR` (or accelerometer gravity), landscape locked for the screen | `CMMotionManager.deviceMotion.gravity`, landscape locked |
| Sound | WebAudio buffers | `SoundPool` | `AVAudioEngine` buffers, ambient session |
| Haptics | none | `VibrationEffect.Composition` with fallbacks | `UIImpactFeedbackGenerator`, Core Haptics for the slam |
| Keep the screen awake in a round | Wake Lock where granted | `FLAG_KEEP_SCREEN_ON` | `isIdleTimerDisabled` |
| Storage (settings, used words, board, forfeits) | `localStorage` | DataStore | `UserDefaults` (or a small file) |

## 2. Shared data files (proposed; the architect decides names and places)

| File | What | Source today |
|---|---|---|
| `games/explain/packs.he.json` | The packs: id, name, three taste words, words. Hebrew only. Shipped inside each app and the site; never fetched | `design/games-explain/content/packs.json` (samples) |
| `games/night.he.json` | Forfeit seeds and trip-board titles | `design/games-explain/content/night.json` |
| `games/explain/scene.json` | The ridge polyline (131 points, picture points at 390 x 844) and the three lift polylines with altitudes | `design/games-explain/tools/scene.json`, built by `tools/scene.py` from `site/data` |
| `games/explain/mtn-{after,sunset,blue,night}` | The four pictures, 780 x 1688 (a 3x set for phones that need it: `peak.py` renders it) | `design/games-explain/assets/` |
| `tools/fixtures/explain-rules.json` | The fixtures of section 4 | to be written with the first engine |

Strings: every UI text of this game is a Hebrew-only key (`game.explain.*`, about 60 keys; the list is every text in `prototype/src/body.html` and the Hebrew literals in `app.js`), added to `i18n/strings.json` with the other three languages left empty by rule and a check that the game is unreachable in them (`has('wordgames')`).

## 3. Rules engine (small; identical on three platforms)

State: teams `[{id, score, stationsPassed, mimeNext}]`, `turn`, `target`, `final`. A round: `{team, kind: normal | mime | open | tie, T, words: [{w, res: ok | skip | last, cost, by}]}`.

1. **Round total** = (number of `ok`) x m − (sum of skip costs) + (m if the last word's `by` is this team), with m = 2 for `mime`, else 1. Skip cost: `minus` 1; `free` 0; `three` 0 for the first three skips of the round, then 1 (recomputed in order when the review changes a row).
2. The team's score = max(0, score + total). Another team that took the last word gets +1.
3. `open` round: +2 to the team picked, nothing else. `tie` round: +1.
4. Stations: s1 = ceil(target / 3), s2 = ceil(2 x target / 3). A team passes a station the first time its score is at or above it and below the target. Passing s1 queues one `open` round explained by that team, played before the next regular turn. Passing s2 sets `mimeNext`: that team's next regular round is `mime` (45 s, the verbs pack), then the flag clears.
5. After every regular round `turn` increases. When any score is at or above the target, `final` is set; at the end of that lap (turn divisible by the number of teams) the highest score wins; equal highest scores play `tie` rounds until one leads.
6. The cabin's place: f = min(1, score / target); leg = min(2, floor(3f)); along that leg's polyline by length at 3f − leg.
7. Words: per pack a shuffled order and an index, saved after every draw; a pack is reshuffled only when used up. With several packs on, the pack of the next word is chosen with a weight equal to its size. `mime` draws from the verbs pack; an `open` round at s2 or later draws from the hard pack.
8. An interruption replaces the current word: the word is returned as unused only by not being recorded (its place in the pack's order is spent, so it does not come back until the pack repeats).
9. **Text fit:** the sign's text box is the sign's width minus 36 by its height minus 34; binary search the font size between 22 and 76 px for the largest at which the balanced, wrapped text fits both ways; weight 800, line height 1.06. Forehead: 40 to 150 px in the screen minus 80 by 262.
10. Tilt (apps): n = the vertical component of the screen's outward normal (−1 the screen faces the floor, +1 the ceiling). Ready when |n| < 0.25 for 0.9 s. Correct when n < −0.52, skip when n > 0.52, armed again when |n| < 0.28; at least 420 ms between two results.

## 4. Fixtures (`explain-rules.json`)

One file, read by a unit test on each platform. Cases, each with inputs and the exact expected result:

- Round totals: all three skip rules, a `mime` round, the last word to the same team, to another team, to nobody; a total that would go below zero.
- Review changes: a skip turned to correct under the `three` rule changes which skips cost.
- Stations for targets 15, 30 and 45: the thresholds; passing s1 exactly, jumping over s1 and s2 in one round (both fire: the open word first, then the next round is `mime`); passing by a station bonus (it fires too, see section 6); never at or above the target.
- End of game: a team reaches the target first in the lap (the others still play), last in the lap (ends at once), two teams tie (tie rounds), one team only.
- The cabin's place for 0, s1, s2, target and a score above the target.
- Deck: with a fixed seed and a fixed generator (mulberry32, as in the prototype) the first 20 draws of two packs; no repeat across a save and a restart; reshuffle when used up.
- Text fit: for eight given phrases and a given font metric table the size must be within 1 px.

## 5. Effort, honestly (builder-days per platform)

The research guessed 4 to 5 days. The design as drawn needs more, because the bar is motion, sound and every state.

| Part | Days |
|---|---|
| Setup, packs shelf, settings, storage, no-repeat decks | 1.5 |
| The scene (pictures, light, sun, ridge), the sign, the surface, the round loop, pause and interruptions | 3 |
| Who guessed, the review, scoring, fixtures | 1.5 |
| The cable, stations, the winner | 2 |
| Forehead (apps: sensor and landscape; the site: taps) | 1.5 (site 1) |
| Hub, trip board, the losers' sign and its editor | 2 |
| Sound and haptics wiring (with the family's set) | 1 |
| Accessibility, large text, reduced motion, left hand, right to left, the four team variants | 1 |
| **Total** | **about 13 to 14** (site 12 to 13) |

Not in the table: writing the full 1,500 words (a day of model work) and the native read of every word (a person, several hours); the recorded sound set (shared with Yaniv); the architect's review; QA on phones. The hub, the board and the losers' sign are built once per platform and serve Yaniv too (count them once across the two games).

## 6. Where the prototype is not the spec

- A team that passes station 1 **by a station bonus** (the +2 of an open word) gets no open word of its own in the prototype; the rule in section 3 (it is queued) is the right one.
- The prototype's forehead mode has no left-handed tilt change (none is needed) and no per-player list: each turn is a score; the builders keep that.
- The trip board in the prototype mixes real records of this phone with example Yaniv numbers marked `דוגמה`; the build shows only real ones and an empty state ("אין עדיין ערבים" with the two game tiles) until a game ends.
- The Yaniv tile is a placeholder.
- `?fast=`, `?seed=`, `?shot=` and `?top=` exist for tests and stills only.
- Sound is synthesis; the build uses the recorded set with the same timing and sizes.

## 7. Gates (not the builders')

Pini's approval; the legal check of the name (three proposals) and that no pack word is a brand; the native read of every word, forfeit and title; the sound set; the architect; the store questionnaires (a word game with no stakes; nothing to declare beyond the app's own).
