# Yaniv on Android (stage 1)

Branch `claude/yaniv-android`. Area: a new package for the game under `app/android/` (its own folder, e.g. `.../games/yaniv/`), its resources, `i18n/strings.json` (`yaniv.*`) with the Android strings generated as the repo does, `docs/PARITY.md`. Read `COMMON.md` here, then `app/android/CLAUDE.md` and the Android part of `HANDOFF.md`.

- The engine as plain Kotlin with a JVM unit test over `tools/fixtures/yaniv-*.json` (the test lands first). Table: one `Box`, a card composable per card, `Animatable` offsets with `graphicsLayer`; never `AnimatedVisibility` or layout animation for cards. Drag with `pointerInput` and `detectDragGestures`, the long press with `detectTapGestures(onLongPress)`; the 84-point line and the 0.55 points/ms flick as in the prototype.
- Sound: `SoundPool`, preloaded, obey the ringer mode. Haptics: `VibrationEffect.Composition` where primitives are supported, else the predefined effects (table in the principles file); preload and fire the vibration first on the Assaf hit frame.
- State saved to a file or DataStore at every turn, restored in `onCreate`, clocks paused in `onStop`, excluded from backup. Fonts Rubik (variable) and Suez One as resources with the OFL files and credit.
- Do not touch the other Android areas (the sub-area rows in `docs/STATUS.md` hold the food map and the release fixes). A new Android code push to `main` builds a store file: this branch is not merged until the manager bundles an Android release.
- Tests: the unit test locally; the emulator parts run on GitHub (one short core flow only, per `CLAUDE.md`). Effort per HANDOFF: 16 to 17 builder-days.
