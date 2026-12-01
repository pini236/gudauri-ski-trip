# I2a-1 report (picture stage, iPhone)

Built on `claude/ios-i2a1`: `Gudi/Stage/` (`Stage.swift` protocol, `PictureStage.swift` model, `PictureStageView.swift` canvas, `StagePictures.swift` ImageIO decode with two kept, `StageType.swift`, `StageQA.swift`), `GudiDomain/Stage/` (`StageGeo`, `StagePalette`), test `StageGeoTests`, fixture `tools/fixtures/stage-geo.json`, shots `app/ios/qa/shots/stage.txt`, DEBUG route `stage:<light>[+run=<key>][+z=<zoom>]`.

## Gap for the architect (needs a ruling before I2a-2)
`site/data/peak.json` (schema 1) carries only the projection and each run's and lift's lines. It has **no** colours, towers, cabins, stations, building shadows, "small real things" (rivers, roads, night village lights) and **no names**: Android reads all of those from `peak-poc.json`, which Gate 0 (b) forbids for iOS. So this part draws the picture, the lifts (cable plus a station at each end), the runs (colours and kind from `runs-and-lifts.json`, palette in code, equal to `peak-poc.json` "pal", checked in a test), pan, pinch and pick. **Not drawn: the four names, towers, cabins, details, shadows.** Options: add them to `peak.json` (`tools/build-peak.py`, Android reads it too) or allow a second packed file.

## Other
- A-032 (seven light keys with eight colours, interpolation by sun altitude) belongs to the live model's sky (`peak-live.json`); the picture stage needs only the light name (`PeakLight`, done in I1a). Left for I2b.
- Fixture `stage-geo.json` is read by the Swift suite only; the Android test-only change (reading it in `PeakGeoTest`) is not done.
- Protocol members with an empty default: `marks`, `chosenMs`, `northDeg`, `onKobiSide`, `moment`, `frameRunAbove` (calls `showRun`), `toVillage`, `fromVillage`, `sunShares`, `setLens`, `setShift`, `setQuiet`, `overlay`, `screenTop`. `toScreen`, `framePoints`, `frameLift`, `center` answer nothing until `elev` (the terrain) is set by the shell.
- Not measured: 30 fps on an iPhone 11 class device; nothing is tested on a device.

## After the merge of main (I1b and the peak.json extension)
- `StageType` is gone (the I1b `GudiText` is used); the QA route lives in `Gudi/App/QARoutes.swift` (one line per route; `GudiApp` has one hook line replacing the kit overlay, `AppModel` is as on `main`).
- `StagePalette` is read from `peak.json` `pal` (`PeakContract.pal`); a test also checks it equals Android's `peak-poc.json` "pal".
- Still for I2a-2: names, towers, cabins, stations, details, shadows (now in `peak.json`).
