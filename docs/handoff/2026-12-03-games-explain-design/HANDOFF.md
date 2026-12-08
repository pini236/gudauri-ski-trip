# `אליאס` and the evening hub: builder handoff (3.12.2026)

> **Update 8.12.2026 (Pini, decision 104): read `docs/handoff/2026-12-08-games-page-and-score/DECIDED.md` and `design/games-yaniv/score/HANDOFF-CHANGES.md` first; where they differ from this document they win.** Apps only (Android and iPhone, decision 102): any site part below is dropped. The score is the number wheels (not the route or the flip board). Yaniv and אליאס are two ordinary games in the games list.

> **Superseded in part by decision 98 (Pini, 8.12.2026): the evening hub is not built; Yaniv and אליאס are two ordinary games in the existing games list. The trip board and the losers' card are parked.** Everything else in this document stands.

**Not to be built before:** Pini's approval of the canvas (the look, the clock, the stations); the legal check of the store name and that no pack word is a brand; a native read of the word packs; the architect's review (rule 11: a capability on three platforms, new shared data files, a new storage area on the phone). Design: `DESIGN.md` here; the look: `design/games-explain/DESIGN-LANGUAGE.md` and the family's `design/games-yaniv/DESIGN-LANGUAGE.md`. The reference for look, motion, sound and timing is the prototype (https://claude.ai/artifact/Nw1oE13dV4Uc1Em4ArcNCy, source `design/games-explain/prototype/src/`); where this text and the prototype differ, section 6 says which one is right.

## 1. What each platform builds (no shared code)

Site (`site/`, a games page module), Android (Compose), iPhone (SwiftUI). The same screens, rules, timings and data files; each in its own idiom. The cloth, lamp, stamp, button, control and sheet are the family's components: **build them once per platform, with Yaniv** (whichever game is built first owns them; the second reuses).

| Part | Site | Android | iPhone |
|---|---|---|---|
| The table (cloth, borders, medallion, lamp, dim) | CSS backgrounds, one gradient layer | One tiled drawable, vector borders and medallion, a radial gradient | The same with `Image(resizingMode: .tile)` and a `RadialGradient` |
| Hub, setup, packs sheet, settings, pause | DOM | Compose | SwiftUI |
| The word card, the stamp, the pile, the surface | DOM + WAAPI | `graphicsLayer` + `Animatable` | `keyframeAnimator`, `rotationEffect(anchor:)` |
| The clock (one of three, after Pini chooses) | Inline SVG | `Canvas` with a `Path` | `Canvas` or `Shape` |
| Ink particles | One 2D canvas | One `Canvas` with `withFrameNanos` | `TimelineView` + `Canvas` |
| The route | SVG path | `Path` | `Path` |
| Forehead | Taps only | `TYPE_GAME_ROTATION_VECTOR` (or accelerometer gravity), landscape locked for the screen | `CMMotionManager.deviceMotion.gravity`, landscape locked |
| Sound | WebAudio buffers | `SoundPool` | `AVAudioEngine` buffers, ambient session |
| Haptics | none | `VibrationEffect.Composition` with fallbacks | `UIImpactFeedbackGenerator`, Core Haptics for the slam |
| Keep the screen awake in a round | Wake Lock where granted | `FLAG_KEEP_SCREEN_ON` | `isIdleTimerDisabled` |
| Storage (settings, used words, board, forfeits) | `localStorage` | DataStore | `UserDefaults` (or a small file) |

## 2. Shared data files (proposed; the architect decides names and places)

| File | What | Source today |
|---|---|---|
| `games/explain/packs.he.json` | The packs: id, name, three taste words, words. Hebrew only. Shipped inside each app and the site; never fetched | `design/games-explain/content/packs.json` (samples) |
| `games/night.he.json` | Forfeit seeds and trip-board titles (both games) | `design/games-explain/content/night.json`, and Yaniv's seeds in its `CONTENT.md` |
| Fonts | Rubik (400 to 900) and Suez One, shipped with the apps; the site loads or self-hosts them | Google Fonts (licence at the legal gate) |
| `tools/fixtures/explain-rules.json` | The fixtures of section 4 | to be written with the first engine |

No pictures: the look is vector. Big stamps (the name, the four team names, `מילה לכולם`, `מילה מכריעה`, `על המצח`, `עצרנו`, `נחתם`) are bitmaps drawn once with the uneven edge, per the family's rule.

Strings: every UI text of this game is a Hebrew-only key (`game.explain.*`, about 60 keys; the list is every text in `prototype/src/body.html` and the Hebrew literals in `app.js`), added to `i18n/strings.json` with the other three languages left empty by rule and a check that the game is unreachable in them. **The name is one key** (`game.explain.name`), today `אליאס`.

## 3. Rules engine (small; identical on three platforms)

State: teams `[{id, score, stationsPassed, mimeNext}]`, `turn`, `target`, `final`. A round: `{team, kind: normal | mime | open | tie, T, words: [{w, res: ok | skip | last, cost, by}]}`.

1. **Round total** = (number of `ok`) x m − (sum of skip costs) + (m if the last word's `by` is this team), with m = 2 for `mime`, else 1. Skip cost: `minus` 1; `free` 0; `three` 0 for the first three skips of the round, then 1 (recomputed in order when the review changes a row).
2. The team's score = max(0, score + total). Another team that took the last word gets +1.
3. `open` round: +2 to the team picked, nothing else. `tie` round: +1.
4. Stations: s1 = ceil(target / 3), s2 = ceil(2 x target / 3). A team passes a station the first time its score is at or above it and below the target. Passing s1 queues one `open` round explained by that team, played before the next regular turn. Passing s2 sets `mimeNext`: that team's next regular round is `mime` (45 s, the verbs pack), then the flag clears.
5. After every regular round `turn` increases. When any score is at or above the target, `final` is set; at the end of that lap (turn divisible by the number of teams) the highest score wins; equal highest scores play `tie` rounds until one leads.
6. A token's place on the route: u = min(1, score / target); x = 195 + 118 · cos(2.5πu) · (1 − 0.25u), y from the village to the summit linearly in u (the prototype's `rpt`); stations at u = 1/3 and 2/3.
7. Words: per pack a shuffled order and an index, saved after every draw; a pack is reshuffled only when used up. With several packs on, the pack of the next word is chosen with a weight equal to its size. `mime` draws from the verbs pack; an `open` round at s2 or later draws from the hard pack.
8. An interruption replaces the current word: it is not recorded, and its place in the pack's order is spent.
9. **Text fit:** the card's text box is the card's width minus 39 by its height minus 52; binary search the font size between 22 and 84 px for the largest at which the balanced, wrapped text fits both ways; weight 800, line height 1.08. Forehead: 40 to 150 px in the screen minus 110 by 250.
10. **The clock** (after Pini's choice; the recommended run): with r = 5/T, the place on the course is `p < 1 − r ? 0.6·p/(1 − r) : 0.6 + 0.4·(p − (1 − r))/r` (p = elapsed/T); the course is 240 points of `x = 324 − 308u + n·a(u)`, `y = 13 + (h − 36)u + n·a(u)` with `a(u) = A·cos(π·φ(u))`, φ = −8(0.6 − u)/0.6 before the gates and (u − 0.6)/0.08 in them, A = 12 then 10, damped to 0 over the last 4.5%; gates at u = 0.6 + 0.08k, k = 0..4.
11. Tilt (apps): n = the vertical component of the screen's outward normal (−1 the screen faces the floor, +1 the ceiling). Ready when |n| < 0.25 for 0.9 s. Correct when n < −0.52, skip when n > 0.52, armed again when |n| < 0.28; at least 420 ms between two results.

## 4. Fixtures (`explain-rules.json`)

One file, read by a unit test on each platform. Cases, each with inputs and the exact expected result:

- Round totals: all three skip rules, a `mime` round, the last word to the same team, to another team, to nobody; a total that would go below zero.
- Review changes: a skip turned to correct under the `three` rule changes which skips cost.
- Stations for targets 15, 30 and 45: the thresholds; passing s1 exactly, jumping over s1 and s2 in one round (both fire: the open word first, then the next round is `mime`); passing by a station bonus (it fires too, see section 6); never at or above the target.
- End of game: a team reaches the target first in the lap (the others still play), last in the lap (ends at once), two teams tie (tie rounds), one team only.
- A token's place for 0, s1, s2, target and a score above the target.
- The clock's place for T = 30, 45, 60, 90 at p = 0, 0.5, 1 − 5/T, 1 − 2.5/T, 1.
- Deck: with a fixed seed and a fixed generator (mulberry32, as in the prototype) the first 20 draws of two packs; no repeat across a save and a restart; reshuffle when used up.
- Text fit: for eight given phrases and a given font metric table the size must be within 1 px.

## 5. Effort, honestly (builder-days per platform)

The research guessed 4 to 5 days. The design as drawn needs more, because the bar is motion, sound and every state.

| Part | Days |
|---|---|
| The family's table and components (cloth, lamp, stamp with its landing, button, control, sheet): **once, shared with Yaniv** | 2 |
| Setup, packs sheet, settings, storage, no-repeat decks | 1.5 |
| The round: card, stamp, pile, surface, the chosen clock, pause and interruptions | 2.5 |
| Who guessed, the review, scoring, fixtures | 1.5 |
| The route, stations, the winner | 1.5 |
| Forehead (apps: sensor and landscape; the site: taps) | 1.5 (site 1) |
| Hub, trip board, the losers' card and its editor: **once, shared with Yaniv** | 2 |
| Sound and haptics wiring (with the family's set) | 1 |
| Accessibility, large text, reduced motion, left hand, right to left, the four team variants | 1 |
| **Total** | **about 14 to 15, of which 4 are shared with Yaniv** (site about 13 to 14) |

Not in the table: writing the full 1,500 words (a day of model work) and the native read of every word (a person, several hours); the recorded sound set (shared with Yaniv); the bitmaps of the stamps; the architect's review; QA on phones.

## 6. Where the prototype is not the spec

- **Three clocks and their switch** (`איך השעון נראה` in setup and in the pause sheet) exist so Pini can choose. The build ships the one he chooses and no switch.
- A team that passes station 1 **by a station bonus** (the +2 of an open word) gets no open word of its own in the prototype; the rule in section 3 (it is queued) is the right one.
- The trip board in the prototype mixes real records of this phone with example Yaniv numbers marked `דוגמה`; the build shows only real ones and an empty state until a game ends.
- The Yaniv stack on the hub opens the Yaniv prototype in a new tab; in the build it opens Yaniv.
- The uneven stamp edge is a live SVG filter in the prototype; the builds use bitmaps.
- `?fast=`, `?seed=`, `?shot=`, `?top=` and `?clock=` exist for tests and stills only.
- Sound is synthesis; the build uses the recorded set with the same timing and sizes.

## 7. Gates (not the builders')

Pini's approval (the family language, the clock, the stations); the legal check of the store name (`אליאס` is a boxed game's mark; fallbacks `נו כבר`, `תסביר`, `מה שמו`) and of the fonts' licences; the native read of every word, forfeit and title; a Georgian eye on the cloth pattern (the family's gate); the sound set; the architect; the store questionnaires (a word game with no stakes).
