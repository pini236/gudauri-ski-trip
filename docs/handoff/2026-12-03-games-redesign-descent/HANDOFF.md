# Builder handoff: the friends' descent, redesigned (3.12.2026)

**Not approved yet.** Nothing is built before Pini approves the canvas (rule 7) and the architect answers section 2 (rule 11: more than one platform, and a contract question).
Design and rationale: `DESIGN.md` beside this file. Canvas: https://claude.ai/artifact/8ALs2VCjVg8fka18a2ECUE. Source and pictures: `design/games-redesign/`.

## 1. What exists today

| | Files | Lines |
|---|---|---|
| Site | `site/games/descent/game.js`, `index.html` | 496 + markup |
| Android | `app/android/.../game/DescentGame.kt` (logic), `DescentView.kt` (drawing), `DescentScreen.kt` (screens) | 1,510 |
| iPhone | `app/ios/Gudi/Games/Descent/` (4 files), logic in `GudiCore/Sources/GudiDomain/Games/Descent`, tests `DescentTests.swift` | about 1,400 + domain |

The three share nothing but the profiles (copied by `tools/build-app-data.py` and `tools/build-ios-data.py`) and a unit test that the app layouts match the site's.

## 2. Questions for the architect before code

1. **Score meaning.** `score` stays "the points shown at the end" and stays on the same scale, but the formula changes (the wave replaces the combo, no snowcat bonus). Old group-table scores stay beside new ones. Acceptable, or does the table need a reset or a version field?
2. **`level` gets a sixth value** for the night run (proposal: `Pirveli night`). `best-`, `stars-` and `ghost-` keys follow the same key.
3. **Ghost format.** Unchanged (`[t, x, y, ang]` every 0.1 s), but old ghosts were recorded on the old layouts (different jumps), so they would float through new terrain. Proposal: bump a layout version; a ghost of another version is dropped, its time stays as the record.
4. **Stars already earned.** The third-star missions change on four runs and the crew rule softens. Proposal: keep earned stars as they are.
5. **Unlocks.** Today all runs are open. Proposal: a player who already has any star or record keeps everything open; only new players get the order.
6. **A shared layout fixture** (section 4) read by three platforms: where it lives and how it is copied (as the profiles are).
7. **Haptics beyond rule IP3** on iPhone (DESIGN, section 6) if Pini says yes.
8. **Sound from the first run** follows the app's sound setting; on the site it needs a user gesture first (the first touch is one).

## 3. Rendering, per platform

One renderer shape on all three: a world layer in metres (y up) under a camera transform, mirrored for right-to-left; a sky layer in screen space; a HUD of native views above.

Draw order (the reference is `draw()` in `design/games-redesign/tools/render/engine.js`): sky gradient, stars, sun or moon with bloom, three skyline bands, valley haze, lift cable with pylons and cabins, snow body, four crust strokes, corduroy lines, lamp cones (night), ice and powder, ski tracks, piste poles, dye lines and flags, start gate and lift station, khachapuri, dog, waiting friends, ghost, the friend who fell behind, crew, the leader, snow particles, wind streaks, fog or storm, foreground drifts, score pops, air speckles, vignette.

- **Site:** Canvas 2D as today, one `requestAnimationFrame` loop, device pixel ratio capped at 2. The engine file is close to what is needed; it is a prototype and must not be copied without review (no pause, no persistence, no accessibility, `Math.random` in drawing).
- **Android:** Compose `Canvas` with `withFrameNanos`, as `DescentView.kt` today. Precompute the sky and skyline into a bitmap per run and re-pan it; keep `Path` and `Paint` objects out of the frame loop. Gradients as cached `Shader`s. The film-memory lesson (P.30) applies: no per-frame bitmap allocation.
- **iPhone:** SwiftUI `Canvas` inside `TimelineView(.animation)` as today's `DescentPainter`, or a `CALayer` tree if the profile shows `Canvas` cannot hold 60. Same caching.
- **Budget:** 60 fps on a mid-range phone (Android: a 2021 4 GB device; iPhone 11). Per frame: at most 600 particles (circles), 7 skiers of about 25 path ops each, 2 full-screen gradients beyond the cached sky, no blur filters, no layer with alpha larger than the screen. The HUD glass uses the platform blur only on the four small pills. Memory: under 12 MB of bitmaps (sky cache at screen size, nothing else).
- **Fonts:** the app's (Heebo, Noto Sans Georgian); the only text in the world layer is the run name on the start gate and the lift name on the station, drawn un-mirrored.

## 4. Share by spec and fixtures, not by code

New fixtures under `tools/fixtures/` (JSON), each read by a unit test on every platform:

| Fixture | Content | Built by |
|---|---|---|
| `descent-levels.json` | for each of the 6 levels: run key, light, jump positions and heights, zones (kind, start, end), friend spots, khachapuri, dog, lamp spacing, par time, layout version | hand-tuned, starting from `build()` in the prototype engine |
| `descent-skyline.json` | per run and side (`ltr`, `rtl`): three arrays of elevation angles over 110 degrees, plus the run's heading | `design/games-redesign/tools/data.py` (move to `tools/` when built) |
| `descent-lights.json` | the six lights: sky zenith and horizon, band, lit and shade colours, sun altitude and bearing | the same tool, from `design/redesign/tools/peak.py` `LIGHTS` |
| `descent-physics.json` | cases: a scripted input (press and release times) on a level gives positions at fixed times, the landing verdicts, the score and the stars | generated once from the site build, then frozen |

`descent-physics.json` is the parity guard: the site, Android and iPhone must agree to 0.1 m and the same score on the same inputs. It needs a fixed time step (1/120 s, accumulate the frame time) on all three; today's code steps by frame time, which is why parity is only loosely tested.

The rules to implement, in one place each: `DESIGN.md` sections 3 to 5 (input, the line, the wave, falls and the 6 s return, the storm, stars, points).

## 5. Strings

New keys (Hebrew and English first; Russian and Georgian to the content session). Suggested Hebrew in `DESIGN.md` and on the boards.

`game.descent.light_morning`, `light_noon`, `light_afternoon`, `light_sunset`, `light_blue`, `light_night` · `goal_all_crew` · `mission_pops` ({n}) · `mission_flips` ({n}) · `mission_last_chair` · `mission_no_fall` · `mission_storm` · `mission_points` ({n}) · `run_night_suffix` · `unlock_stars` ({n}) · `ghost_on_a11y`, `ghost_gap_a11y` ({s}) · `me_title`, `me_done` · `hat_beanie`, `hat_helmet`, `hat_fur`, `hat_svan`, `hat_long`, `hat_poms` (accessibility labels only) · `pause_resume`, `pause_restart`, `pause_sound`, `pause_haptics`, `pause_exit` · `result_points`, `result_new_best`, `result_ghost_waits`, `result_your_best` ({time}), `result_next` ({run}), `result_again`, `result_runs`, `result_group_place` ({n}, {total}), `result_share_a11y` · `stat_flips`, `stat_on_line`, `stat_crew` · `nosave_note` · `tile_progress` ({n}, {total}, {run}) · `a11y_ribbon` ({pct}, {waiting}) · `a11y_hold_cue` · `about_real` (one sentence: what is real and what is the game's).

Reused: `game.descent.title`, `coat_*`, `goal_reach_lift`, `lift_name`, `meters`, `share_result` (reworded: no "perfect pops" jargon), `games.descent_*`.
Removed with the old screens: the `coach_*`, `banner_*`, `legend_*`, `sign_*`, `pop_*`, `crash_*`, `combo`, `hud_gap_*`, `mission_*` (old five), `copy_note`, `copied`, `count_*`, `end_*` keys: about 70 of today's 112. Remove them in the same change so `i18n/check.py` stays honest.

## 6. Accessibility

- Every HUD pill has a label; the ribbon reads progress and how many friends are still waiting. The game is announced as a game that needs sight and timing; VoiceOver and TalkBack users get the menus, results and settings fully, not the run itself.
- Touch targets 44 or more; the whole screen is the play target.
- Reduced motion: no slow motion, shake, zoom kick or speckles.
- Big text: the select card and the result sheet reflow (board `B1`); HUD numbers cap at 130%.
- Colour is never the only signal: friends differ by hat, the dye line fills (shape), stars are filled or hollow.

## 7. Tests worth having (and no more: rule 12)

- Unit, all platforms: the four fixtures; the fall and 6 s return rule; the storm never ends a run; stars for six canned runs; `game_end` fields including `best` and the new `level`.
- Site Playwright, one mode on push: first launch starts on the snow without a menu; a scripted run on Pirveli reaches the result with at least one star; zero console errors. The four-mode run stays on GitHub.
- Android and iPhone: one emulator route `descent:first` (launch, tap, wait for the result) in the existing core-flow part; the six lights as screenshot routes for the design reviewer, run by hand.
- Performance: a 60 s bot run on the two reference phones with the frame-time histogram, by hand before the store upload.

## 8. Order of work, so Pini can judge a playable early

| Step | What | Who sees it |
|---|---|---|
| 0 | Pini approves the canvas; architect answers section 2 | |
| 1 | **Site first playable:** Pirveli morning only, new camera, new skier, the dye line, the wave, falls, HUD, pause; no select, no persistence. Behind `?v=2`, not linked | **Pini, on his phone, about day 3** |
| 2 | Tune feel with Pini's notes; freeze `descent-physics.json` and the Pirveli layout | Pini |
| 3 | The other five levels on the site (lights, zones, dog, fog, storm, night), layouts tuned by play | Pini, per level |
| 4 | Select on the painted mountain, result, coat sheet, records, ghost, unlocks, telemetry, group table; strings; site tests; replace the old game | design reviewer, then Pini |
| 5 | Android and iPhone builders in parallel, against the frozen fixtures and the site as the reference | design reviewer per platform |
| 6 | Sound on all three; haptics; store screenshots if the game is shown there | Pini |

The site goes first because it is the fastest to iterate and it becomes the reference the two apps are tested against, as today.

## 9. Effort (honest, in builder days; AI builders, the waits are Pini's looks)

| | Days | Notes |
|---|---|---|
| Site | 6 to 8 | 3 to the first playable, 2 for levels and tuning, 2 to 3 for screens, records, tests |
| Android | 5 to 7 | drawing port and caching 3, screens 2, performance and tests 1 to 2 |
| iPhone | 5 to 7 | the same; `Canvas` performance is the risk, a `CALayer` fallback adds 2 |
| Level tuning by play | 2 to 3 | six layouts; cannot be parallelised across platforms |
| Sound | 2 | synthesised on the site (WebAudio as today), short samples in the apps: sourcing or making them is not designed here |
| Content (ru, ka) | 0.5 | about 45 strings |

About 20 to 27 builder days in all. The largest unknowns: feel tuning (needs a person on a phone, not a bot), sound, and iPhone frame rate.

## 10. Risks and what is deliberately left out

- Feel is unproven. The prototype's bot finishes every run; that says nothing about how it feels under a thumb. Step 1 exists to find out early.
- The skier is drawn with canvas paths; six of them plus particles is the frame cost to watch.
- The select screen needs the painted hero picture at six lights (all six exist as design assets, `design/redesign/assets/pk-hero-*.jpg`; whether each app already bundles them is for the builder to check) and the five run lines projected with the picture's formula (`design/games-redesign/tools/select.py`); on the site this means shipping two to six pictures of about 200 KB each, loaded only on the select screen.
- Left out on purpose: sending ghosts to friends (a server contract), a daily challenge, a seventh run, playing a run from its run card in the app. Recorded as ideas, not designed.
