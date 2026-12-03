# Yaniv on iPhone (stage 1)

Branch `claude/yaniv-ios`. Area: a new folder for the game under `app/ios/`, its resources, `i18n/strings.json` (`yaniv.*`) with the iOS strings generated as the repo does, `docs/PARITY.md`. Read `COMMON.md` here, then `app/ios/CLAUDE.md` if it exists and the iPhone part of `HANDOFF.md`.

- The engine as plain Swift with an XCTest over `tools/fixtures/yaniv-*.json` (the test lands first). Table: a `ZStack` of card views with `offset`, `rotationEffect`, `scaleEffect`, `rotation3DEffect`, explicit `withAnimation(.timingCurve(...))`; identity by card code so a card is one view for the whole game. Drag: `DragGesture(minimumDistance: 9)` on the hand with `LongPressGesture(minimumDuration: 0.38)` simultaneously.
- Sound: `AVAudioEngine` with preloaded buffers, the `.ambient` category (obeys the silent switch). Haptics: `UISelectionFeedbackGenerator`, `UIImpactFeedbackGenerator` and a Core Haptics pattern for Assaf; prepare the engine early so the Assaf hit frame is not late.
- State saved at every turn (a file in Application Support, excluded from backup); clocks paused on `scenePhase != .active`. Fonts Rubik and Suez One with the OFL files and credit.
- **Gate:** iPhone 1.2.0 is being submitted from build 85; iPhone branches are not merged to `main` until the manager says (the build-85 same-code gate, `docs/STATUS.md`, item B.14). Do not touch the other iOS parts (their rows are in STATUS); the iOS builds run on `ios.yml` from the branch.
- Effort per HANDOFF: 17 builder-days.
