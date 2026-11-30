# Builder brief: the food screen with a movable mountain (P.27) and the "+ meetup" button (P.28)

**APPROVED by Pini on 30.11.2026 (option A, answers 8 to 11 accepted). Start now.**
Design: `design/handoff/2026-11-30-redesign-food-map/README.md` (canvas v102, boards `FM1`-`FM13`, English `FM9`, `FM10`, `FM17`). If Pini picks B or C, the manager rewrites this brief.
Architect (approved with corrections, valid once Pini says yes): `docs/ARCHITECTURE.md`, the row "Food screen with a movable mountain". The five corrections are binding:

1. One new Stage call only: `framePoints(points, top, bottom, zoomFloor)`, a generalization of `showKeys`; "frame this place" is the same call with one point. `PictureStage` returns false when it cannot frame, and the caller takes the Z05 live-for-a-moment path.
2. Gestures by region: a touch that starts above the sheet's top goes to the Stage, a touch on the sheet stays on the sheet (no nested-scroll leak). Any user gesture cancels a running 450 ms glide.
3. Pins: `toScreen` in the same frame tick as the mountain (the existing label path), reused arrays, hidden below the sheet's top and when not visible (behind a ridge).
4. Forced live on the "על ההר" tab keeps the 25.11 memory rule (never picture and live together, swap through one snapshot). Back to the picture on exit only if that was the user's choice. Without GLES 3: the list and picture pins, no pan, no failed control.
5. 30 fps: redraw only while the camera or a pin moves. Add an emulator step (open the tab, pan, choose a place) inside the redesign frame threshold.

## Scope

- `redesign/LiveFood.kt` (peek sheet 214 dp with detents 214 / 452 / card 176, the scrim removed, camera fit on open, row or pin frames the place, the place card, X returns to the list at peek), `FoodRules.kt` (pure rules and tests), `Stage.kt` / `LiveStage.kt` / `PictureStage.kt` (`framePoints`), the "איפה אני" button riding on the sheet's top edge, the compass at the top end corner (tap = north up), back at the top start corner.
- Not on this screen: the top pill, the picture/live switch, the "צד Kobi" tag (the 30.11 fix `6b49b7d2` hides them over the sheet; here they stay gone for the whole screen).
- P.28: a "+ מפגש" pill (36 dp, 44 dp touch area) at the top end corner of the "הקבוצה שלי" tile in `LiveMenu.kt`; it opens the existing `LiveMeet.kt` flow. A guest or a user without a group sees no pill. The tile line without a meetup uses the new plural string. No new meetup features.
- **Bug to fix on the way:** the app shows "בכפר · 0" and "על ההר · 25" while `site/data/places.json` through the FD split gives 16 in the village and 9 on the mountain. Find the cause in `FoodRules.kt` (the split) and fix it with a unit test over the real file.
- Strings: `app.menu_meet_btn`, `app.menu_meet_btn_a11y`, `app.menu_grp_no_meet`, `app.map_north_a11y`. The content session enters them on the branch `claude/content-food-map` (not on `main`); merge that branch into yours when it exists (the manager tells you, or fetch and look). Until then use the Hebrew text from the design README in a local fallback and do not commit it into `i18n/strings.json`. Do not add other strings.
- Add a `docs/PARITY.md` row for the iPhone (the movable mountain on the food screen, the meetup button), as the architect asked.

## Process

Branch `claude/android-food-map` from `main`. The STATUS row "Android: food map and meetup button" is already registered. **Never push to `main`:** a push that touches `app/android/` or `i18n/strings.json` publishes a new store build, and build 1128 must stay as it is until Pini has uploaded it; the manager merges your branch later. CI is the only compiler: push the branch, wait for the `android` workflow, read only the failing step. Run the emulator part you added once on the branch (`gh api -X POST repos/pini236/gudauri-ski-trip/actions/workflows/android-qa.yml/dispatches -f ref=claude/android-food-map -f 'inputs[scenario]=redesign'`) and LOOK at the screenshots. Report to the manager session in at most ten lines (what changed, run id and sha, the screenshots you looked at, what was not tested). The manager merges. Not tested on a phone: say so. Sonnet, medium effort.
