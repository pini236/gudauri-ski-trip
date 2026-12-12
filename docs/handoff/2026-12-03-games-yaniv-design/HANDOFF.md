# Yaniv: the builder handoff (3.12.2026)

For three builders (site, Android, iPhone; no shared code) **after** Pini approves the canvas and the architect has reviewed. Until then nothing is built. Read `DESIGN.md` first; the prototype is the reference for feel, this file is how to get there.

## What is the reference for what

| Question | The answer is in |
|---|---|
| Is this move legal, what does this round score | `tools/fixtures/yaniv-*.json` (today `design/games-yaniv/fixtures/`), explained in `FIXTURES.md` and `RULES.md`; the reference engine `design/games-yaniv/engine/yaniv.js` (about 250 lines, no dependencies) |
| How does it look | `design/games-yaniv/DESIGN-LANGUAGE.md`; tokens and every shape in `design/games-yaniv/prototype/src/style.css` |
| How does it move | `design/games-yaniv/MOTION.md`; behaviour in `prototype/src/game.js` |
| What does it sound and feel like | `SOUND.md`, `HAPTICS.md`, `SOUND-HAPTICS-PRINCIPLES.md` |
| The words | `prototype/src/text.js`, `CONTENT.md`; at build time they go into `i18n/strings.json` under `yaniv.*` (the Hebrew lines too) |
| A state I am not sure about | the canvas, or `node design/games-yaniv/tools/shots.js <dir> <scene>` (every scene of `tools/scenes.js` is one state) |

**The prototype is not code to ship.** It is one 3,000-line browser page written to be felt. Port its behaviour and numbers, not its structure.

## Stage 1: what is built

1. The rules engine, per platform, passing the shared fixtures from the first commit (write the fixtures test before the engine).
2. The five bots (`engine/bots.js`: an evaluator of about 60 lines and five parameter sets). Bots are tuning, not contract.
3. The table against one to five bots, offline, saved at every turn.
4. The call, the reveal and Assaf, to the beat table in `MOTION.md`.
5. The real-cards scoreboard (uses `scoreFromSums`; no cards, no bots).
6. Setup, the rules sheet, pause, the round table, the end.
7. Sound and haptics; four languages for the words; large text, reduced motion, left hand; screen-reader labels.
8. The night's record handed to the trip board (`CONTENT.md`, last section; that screen belongs to the hub's design).

Not in stage 1: rooms (stage 2, behind the architect and a server contract); the player's own voice (needs Pini's decision, the permission and a policy line); drawn court cards; Russian and Georgian bot lines.

## Per platform

### The site (`site/`)
- A page of its own (like the other games), loaded only when opened; vanilla JS as the rest of the site; every text through `i18n/strings.json`.
- Cards as DOM elements moved by `transform` (as the prototype); one `<canvas>` for particles; WebAudio buffers for sound; no haptics. Libraries: none. The content-security policy needs nothing new (fonts: the site serves its own; add Rubik and Suez One to `site/` fonts, do not link Google).
- The stamps as images (SVG with the uneven edge baked in, or PNG at 3x), not the prototype's live filter.
- Tests: the fixtures (node), and one Playwright flow: deal, throw, take, call, next round, in the phone-light mode; no screenshots of animated states.

### Android (`app/android/`, Kotlin, Jetpack Compose)
- The engine as plain Kotlin with a JVM unit test over the fixtures.
- The table: one `Box` with a card composable per card, positions driven by `Animatable` offsets (`graphicsLayer` for translation, rotation, scale, `rotationY` for the turn); never `AnimatedVisibility` or layout animation for cards. 54 composables are fine if only transforms change.
- Drag: `pointerInput` with `detectDragGestures` on the hand; the long press with `detectTapGestures(onLongPress)`; the 84-point line and the 0.55 points/ms flick as in the prototype.
- The lamp: a radial gradient `Brush` in its own layer; the swing is a `rotationZ` on that layer. The cloth: one tiled bitmap (or a vector drawable pattern), two border strips, a medallion vector.
- Sound: `SoundPool`, preloaded; obey the ringer mode. Haptics: `VibrationEffect.Composition` where the device supports the primitives (`areAllPrimitivesSupported`), else the predefined effects (the table in the principles file). Verify each on a real phone.
- State: saved to a file (or DataStore) at every turn; restored in `onCreate`; every game clock paused in `onStop`.
- Fonts: Rubik (variable) and Suez One as resources, about 250 KB together.

### iPhone (`app/ios/`, Swift, SwiftUI)
- The engine as plain Swift with an XCTest over the fixtures.
- The table: a `ZStack` of card views with `offset`, `rotationEffect`, `scaleEffect` and `rotation3DEffect`, animated with explicit `withAnimation(.timingCurve(...))`; identity by card code so a card is one view for the whole game. If the deal drops frames, draw the table in a single `Canvas` and keep only the hand as views.
- Drag: a `DragGesture(minimumDistance: 9)` on the hand; `LongPressGesture(minimumDuration: 0.38)` simultaneously.
- Sound: `AVAudioEngine` with preloaded buffers, the `.ambient` session category (obeys the silent switch, mixes with the player's music). Haptics: `UISelectionFeedbackGenerator`, `UIImpactFeedbackGenerator`, and a Core Haptics pattern for the slam (prepare the engine when the call stamp appears, so the hit has no latency).
- State: saved at every turn (a file in Application Support); clocks paused on `scenePhase != .active`.

## The three places a builder is most likely to lose the feel

1. **The throw.** The card must leave under the finger with no delay, the group must trail it slightly, and the landing must overshoot. If a throw feels like a button press, the game is dead. Test with a thumb, not a mouse.
2. **The held breath before the last card**, and the 240 ms of silence before the red stamp. Do not "optimise" them away. They are the game.
3. **The hit frame of Assaf**: stamp stop, shake, flash, ink, sound and haptic start on the same frame. One frame late and it feels like lag. On iPhone prepare the haptic engine early; on Android preload the sound and fire the vibration first.

## Effort, honestly (builder-days per platform, after an approved canvas)

The research estimated 8 to 10 per app and 5 to 6 for the site for the bots game, plus 2 to 3 for the scoreboard. That was for the mock's level. This design asks for more: 54 card faces, three stamps per language, a ten-beat reveal with a second path, a scoreboard with its own keypad and undo, a first hand that teaches, four languages, large text, reduced motion and a screen-reader order.

| Part | Android | iPhone | Site |
|---|---|---|---|
| Engine + fixtures test + bots | 2 | 2 | 1.5 |
| Table, hand, gestures, the turn loop, save and resume | 4 | 4 | 2.5 |
| The call, the reveal, Assaf, the route | 3 | 3 | 2 |
| The scoreboard | 1.5 | 1.5 | 1 |
| Setup, sheets, the end, the first hand | 1.5 | 1.5 | 1 |
| Sound, haptics, effects | 1.5 | 2 | 1 |
| Languages, large text, reduced motion, screen reader | 1.5 | 1.5 | 1 |
| Device passes and tuning the feel | 1.5 | 1.5 | 0.5 |
| **Total** | **16 to 17** | **17** | **10 to 11** |

Once, not per platform: the art as files (cloth tile, borders, medallion, 54 card faces or their parts, card back, about 14 stamp bitmaps): 2 days; moving the fixtures and the reference engine to `tools/` and wiring CI: 1 day; a real sound set: 2 to 3 days of a sound designer, or half a day to cut a licensed library (the synthesised prototype set is not shippable as it is).

**Stage 2 (rooms)**, unchanged from the research and gated by the architect: server 6 to 8 once (the server deals, judges every move, shows each player only their own hand; a contract and permissions change; deployment only with Pini), each client 6 to 8 more (lobby, seats, sync, reconnect, the turn clock). The stage 1 engine, table and reveal are reused whole; the boards for the room states are on the canvas.

## What was checked, and what was not

- Checked: the engine (4,949 checks; six recorded games replayed; 1,200 random games for invariants); the prototype in a phone-sized desktop browser by script: four whole games (2, 4, 6 seats; 5 and 7 cards; three landing settings) with no console error, and about 55 states rendered as stills and looked at.
- Not checked: any real phone; sound through a phone speaker; vibration patterns; a screen reader; the frame rate; the Hebrew by a reader; the rules by players; Russian and Georgian by anyone.
