# Group live location: iPhone builder report (16.12.2026)

Branch `claude/group-location-ios` (from `main` `c50e51f`, with the Android shared commit `3f55eb5` merged). Not merged, not on a device, nothing applied to the live server, nothing to Apple.

## Built

- **Domain** (`app/ios/Packages/GudiCore/Sources/GudiDomain/LiveShare/`): `LiveShare` (rounding on the phone, accuracy up to 10 m, the box, age states, share states, the card rule, pacing 15 s moved more than 20 m else 60 s, the consent end preview, the place line from `site/data/places.json`), `LiveServer` (the five actions, the position upsert, the three reads), `LiveGate` and `LiveSender` (no network behind a closed gate), `PeopleMarks` (port of `tools/peoplemarks/rules.js`). `ServerClient.upsertMine` added. Live error codes mapped in `ErrorKeys`.
- **Tests** (`LiveShareTests.swift`): `live-share.json` `points`, `states`, `share_states`, `consent` (preview), `people-marks.json` all 14 cases; no-go 8 (no request with sharing off, the pill off screen or the app in the background), no-go 4 (the body is exactly `lat_e4`, `lon_e4`, `acc_m`), no-go 5 (Tbilisi not sent), actions carry no coordinates.
- **App** (`app/ios/Gudi/LiveLoc/`): `LiveLoc` (the model: shares, points, the gate, the 15 s read, the sender fed by the one `WhereAmI` location manager), `LivePill` (GL5, GL3, GL6, GL13 lines), `LiveMembersLayer` (circles, stacks, names, stale, my-dot slide), `LiveCard` (GL4, GL16 column), `LiveModeSheet` (GL7 to GL10 list, person card, hide with two taps, report by email), `LiveGroupBox` (GL1, GL12), the menu group line, the invite hint line, `QALiveServer` and 17 QA scenes (`app/ios/qa/shots/grouploc.txt`).
- Events: only `loc_share_start {groups_count}` and `loc_share_stop {reason}` (`paused`, `trip_ended`, `left_group`).

## Not built, or the smaller thing

- The card's preview is my circle and first name on a plain snow gradient, not a crop of the mountain picture.
- The edge chip shows only for the chosen member when off the screen (decision 109's `MapLabels.chip`); its tap opens the list. A stack's tap opens the list, it does not zoom.
- `שנינו על המפה` closes the sheet; there is no stage call to frame two points.
- A chosen lift's flag is not passed to the marks rule as a block.
- Withdrawing the yes from settings (`live_share_withdraw`) has no screen; pause is the only stop.
- The "new member" line compares the members seen on the last read (not `joined_at`), so it shows only for a member who joined while the app was open.
- Frame cost, memory and VoiceOver not measured; not on a device; the live server not called.

## The permission text (on the branch; needs Pini's yes before merge)

Built on the branch (16.12, manager's ask): `Gudi/Resources/<he|en|ru|ka>.lproj/InfoPlist.strings` and the English base in `project.yml` (`CFBundleLocalizations` already lists the four). The old text said the location is never sent, which is not true with sharing on. The wording:

- he: מציגה את המיקום שלך במפת המסלולים. אם בחרת לשתף את המיקום עם הקבוצה, חברי הקבוצה רואים אותו רק כשהאפליקציה פתוחה בגודאורי.
- en: Shows where you are on the trail map. If you choose to share your location with your group, its members see it only while the app is open in Gudauri.
- ru: Показывает, где вы на карте трасс. Если вы решите делиться геопозицией с группой, её участники видят её, только пока приложение открыто в Гудаури.
- ka: აჩვენებს, სად ხართ ტრასების რუკაზე. თუ ჯგუფს მდებარეობას გაუზიარებთ, ჯგუფის წევრები მას ხედავენ მხოლოდ მაშინ, როცა აპი გახსნილია გუდაურში.
(Reworded 16.12 on Pini's word: "share my location with my group", not "join the map".)

## Screenshots (run 49905496887, 17 scenes looked at)

As designed: card (he, en night, xxxl column), pill, stack `דנה ועוד 1`, stale, paused, joined (en), no permission, outside, trip over, list, person card, both group boxes. Fixed after them: the night pill's words were light on light, my own blue dot was not drawn while sharing, the mode head counted shares (4) instead of the people listed (2 and me). Not re-shot yet.
