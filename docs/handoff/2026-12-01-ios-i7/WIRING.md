# I7 wiring left for the shell owner (ShellView.swift and TopPillView.swift are held by I3h)

Built and unit-tested (Linux GudiCore): `FoodRules`, `FoodMap`, `VillageFrame` (`GudiDomain/Food`), fixture `tools/fixtures/food.json`.
Built, compile-checked on the Mac job only, never seen on a screen: `Gudi/Food/FoodScreen.swift` (`FoodLayer`), `LiveStage.framePoints`,
`MenuSheet` food tile and the "+ meetup" pill, `AppModel.villageFrame`, `village-frame.json` in `tools/build-ios-data.py`.

Wire in `ShellView` (about ten lines):
1. `MenuSheet.Info`: `showFood = model.places != nil`, `foodLine = S.appMenuFoodN(count: 25)` (count from `FoodRules.items`); `showMeetPill = a group of mine && a meetup flow`,
   `onMeet:` opens the meetup flow (as the station sheet's `model.go(.meet(station:))`); the group line with no meetup: `S.appMenuGrpNoMeet(count: members)`. `onTile(.food)`: `shell.food = true` (new `ShellState` flag), menu closes.
2. While `shell.food`: overlay `FoodLayer(data:, places: model.places!, frame: model.villageFrame, stage: stageNow(), needLive: { shell.temp = $0 ? "food" : nil }, onBack: { shell.food = false }, onNorth: <turn north up>, locate: <where-am-I>)`;
   hide the top pill, the picture/live switch, the Kobi tag and the dock for the whole screen.
3. QA route `shell:food` (+ `half=1`, `sel=first`, `tab=0|1`) sets `shell.food = true` and passes `qaHalf`, `qaSel`, `qaTab`; then uncomment `app/ios/qa/shots/food.txt`.

Not built: the painted village picture (the village tab frames its places on the live model), the "where am I" reading and sort by distance,
the north-up call, the compass turning, device, 30 fps and VoiceOver checks. Pins redraw with `TimelineView(.animation)` (not only on motion).
