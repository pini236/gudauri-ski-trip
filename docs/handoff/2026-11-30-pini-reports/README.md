# Pini's reports of 27.11.2026 (answered 30.11, after the weekly limit reset)

Pini's messages of Friday 27.11, 16:17 to 16:35 Israel time, reached the manager session while the account was at its weekly
usage limit, so nobody saw them until 30.11 08:43 UTC. All of them are handled from here. The screenshots are in this folder.

| # | What Pini wrote | Screenshot | Where it goes |
|---|---|---|---|
| 1 | Share, video: the play circle shows nothing for about a minute, then the card is narrow | `../2026-11-27-share-video-2/` | Built and merged 30.11 (`c4050dbc`): the film plays at once in the card, 9:16 card. Needs a phone check |
| 2 | Food screen: the location and picture/live buttons are drawn over the sheet | `food-screen.jpg` | Fixed by the manager on `claude/android-food-buttons` (`bare` now counts the food screen; the top pill and avatar also hide, because the screen's back button sat on the pill's countdown ring) |
| 3 | Food screen: wants to move the mountain to see the food places; asks if "create a meetup" should be in the menu | `food-screen.jpg` | Designer first (canvas), then a builder. See "Food screen" below |
| 4 | Kobi: "this is what you see for the Kobi picture" (the diagnostic line) | `kobi-diag-line.jpg` | `../2026-11-30-kobi-render/` |
| 5 | Run card: the videos stick out or look bad; the card is too sensitive, a sideways swipe also moves it up and down | `run-card-tatra1.jpg` | `../2026-11-30-run-card-fix/` |
| 6 | Fix these first; he will upload the new version to the store himself, so give him a build without internal diagnostics such as the Kobi line | | The store build never has the line (see "Store build"). The next store build is cut after items 2, 4 and 5 are merged |
| 7 | Then, in this order: a full iPhone design (nothing missed from Android), the App Store upload, the games redesign (a special session; decide if Fable is worth it), and last the promo video (Fable; after all final designs) | | `docs/DECISIONS.md` (new decision, 30.11) and the queue in `docs/STATUS.md` |

## Food screen (item 3), what exists today

- Two tabs: "בכפר" (village picture, 0 places today) and "על ההר" (25 places). The mountain tab keeps the live or picture mountain
  behind a 396 dp sheet; pins are drawn only inside the strip above the sheet (`LiveFood.kt`, `limit`), so most of the 25 are out of view.
- The mountain cannot be moved: the full-screen scrim is `clickable(enabled = sel != null)` and the sheet covers 396 of about 850 dp.
- Entry points of "create a meetup" today: the station sheet button "נפגשים כאן" (`LiveLifts.kt:225`), the group sheet's meetups tab (`LivePeople.kt`),
  and the village pin (`LiveVillage.kt`). The menu has no tile for it.
- Design questions for the designer: a draggable or lower sheet so the mountain can be panned and zoomed with the food pins following;
  fit the camera to the pins when the tab opens; whether the menu gets a "meetup" tile (and what it opens).

## Store build

`app/android/app/build.gradle.kts`: flavor `store` has `TESTER_EXPORT=false`; the `kobi:` line (`LiveMountain.kt`, `KobiDiag`) draws only when
`TESTER_EXPORT` is true, and `tools/check-android-store.sh` fails the store job if it is on. The `.aab` is published by every green `main` run at
`https://github.com/pini236/gudauri-ski-trip/releases/download/android-store/ski-store.aab` (version `0.1.<android run number>`, signed with the upload key).
