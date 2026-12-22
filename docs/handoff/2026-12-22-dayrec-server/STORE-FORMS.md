# Store forms for the version that uploads ski-day recordings (draft, 22.12.2026)

Nothing here is submitted. Spec: the architect row "Ski-day recordings stored on the server" in `docs/ARCHITECTURE.md`.
Fill these in **with that version and not before**: earlier builds keep the recording on the phone.
Before submitting: the new `/privacy` must be live (manual deploy, after Pini approves the text).

## Open before submitting

1. **No sentence on the recording card.** The architect ruled a silent upload a no-go (Google prominent disclosure, Apple 5.1.1). Recommended line: `המסלול נשמר גם אצלנו, כדי לשפר את האפליקציה`. Pini decides at this gate.
2. **Deleting the app keeps the server copy** until 31.5.2027 unless deleted first; the policy says so.

**Analytics events are not linked to the user.** `dayrec_upload` carries no recording ID (architect follow-up 4): result, attempts, file size rounded to 100 KB, duration, reason, platform and app version; never location, speed, run name or time. So `App interactions` / `Product Interaction` stay as declared (not linked); only the location is linked.

## 1. Google Play: Data safety

Console: `Policy and programs`, `App content`, `Data safety`. Change only these rows; the rest stays.

| Question | Answer |
|---|---|
| Data type | `Location`, `Precise location` |
| Collected | Yes |
| Shared | No (Supabase is a service provider) |
| Processed ephemerally | No |
| Required or optional | Required (part of the recording feature; there is no separate switch) |
| Purposes | `App functionality`, `Analytics` |
| Encrypted in transit | Yes (already declared) |
| Linked to the user | Yes (the account, or a random identifier the app creates; no name, no email). Play has no separate field for this: say it wherever the console or a reviewer asks |
| Ages | 13 to 17: the same rules as everyone, no exception |
| Deletion | In the app: delete a recording or all of them (server copies too), or delete the account (Settings, Account). Web: `https://gudauri-ski-trip.vercel.app/account`, or by email to the support address |

- Group location sharing also sends an approximate position (rounded to about 10 m). Check what the console says today: if `Approximate location` or `Precise location` is not declared for it yet, this submission must cover it too.
- Content rating questionnaire, `shares location with other users`: Yes because of group sharing, not because of this upload.

## 2. Google Play: location permission and foreground service

`Foreground service permissions`, type `Location`. Replace the feature description (the other texts and the video stay as in `docs/PLAY.md`):

```
Ski day recording. While the app is open, the user taps "Record" and chooses "All day" or "One descent". The app then starts a location foreground service that reads GPS location, speed and altitude once per second, including while the screen is off and the phone is in a pocket. This lets the app show live speed, recognise which lift and which ski run the user is on, and build a timeline and map of the day. A notification is shown the whole time, with a Stop button. Recording stops when the user taps Stop, when a single measured run ends, or automatically after 20 minutes without movement outside the ski resort (60 minutes inside it), with a warning first. Location is processed on the device. After the recording ends, the recorded route is sent to our server, linked to the user's account or guest ID, so we can analyse the data and check that recording works; it is deleted when the user deletes the recording or the account, and in any case on May 31, 2027. Nothing is sent while recording, and it is not used for advertising. The app does not request background location (ACCESS_BACKGROUND_LOCATION) or a battery-optimisation exemption.
```

## 3. Apple: App Privacy

App Store Connect, `App Privacy`, `Edit`:

| Data type | Purposes | Linked to the user | Tracking |
|---|---|---|---|
| `Location`: `Precise Location` | `App Functionality`, `Analytics` | Yes | No |

`PrivacyInfo.xcprivacy` needs the same entry (iPhone builder; check it is in the build).

## 4. Store descriptions (Google Play and App Store)

Replace the recording bullet. The "Where am I ... never leaves your phone" bullet stays: it is about that button only.

he:
```
• הקלטת גלישה: לוחצים על כפתור ההקלטה, והאפליקציה מזהה את הרכבלים והמסלולים שלך. בסוף היום: ציר זמן, סיפור היום וסרטון לשיתוף. אחרי ההקלטה המסלול נשלח לשרת שלנו, כדי שנבדוק ונשפר את ההקלטה. המהירות המרבית היא הערכה.
```
en:
```
• Record skiing: tap the record button and the app recognizes the lifts and runs you take. At the end of the day: a timeline, the story of your day and a video to share. After a recording ends, the route is sent to our server so we can check and improve recording. Top speed is an estimate.
```
ru:
```
• Запись катания: нажмите кнопку записи, и приложение распознает подъёмники и трассы, которыми вы пользуетесь. В конце дня: хронология, история дня и видео, которым можно поделиться. После записи маршрут отправляется на наш сервер, чтобы мы могли проверять и улучшать запись. Максимальная скорость — оценка.
```
ka (Play only; not checked by a speaker):
```
• სათხილამურო ჩაწერა: დააჭირეთ ჩაწერის ღილაკს და აპლიკაცია ამოიცნობს თქვენს საბაგიროებსა და ტრასებს. ჩაწერის დასრულების შემდეგ მარშრუტი იგზავნება ჩვენს სერვერზე, რათა ჩაწერა შევამოწმოთ და გავაუმჯობესოთ. მაქსიმალური სიჩქარე შეფასებაა.
```

The App Store text for iPhone (no video there) keeps its own wording of the end-of-day items and takes the same last two sentences.

Sources of the old line: `i18n/store-listing-2.0.md` (Play, live), `i18n/store-listing-1.2.md` (App Store proposal), `i18n/appstore-listing.md`.

## 5. Reviewer notes (Apple)

In the recording paragraph, replace "Location is processed and stored only on the device..." with:

```
Location is processed on the device. After a recording ends, the recorded route is sent to our server, linked to the user's account or guest ID, to analyse the data and check that recording works. It is deleted when the user deletes the recording or the account, and in any case on May 31, 2027. Nothing is sent while recording. It is not used for advertising or tracking.
```

## 6. What must change in the apps (for the builders, so the whole set is visible)

- The four phone-only strings lose the claim: `app.rec_perm_local`, `app.dayrec_text`, `app.days_empty`, `app.records_private` (he, en, ru, ka).
- Location permission strings on both platforms must not say the location stays on the phone. Today's iPhone string (`NSLocationWhenInUseUsageDescription`) mentions only the map and group sharing, not recording: it should name the recording and that the route is saved on our server.
- **A fifth phone-only claim, not on the original list:** `NSLocationTemporaryUsageDescriptionDictionary.DayRecording` in `app/ios/project.yml` ends with "The track stays on this iPhone." It must be removed with this version (check the localized `InfoPlist.strings` too).
- Check the in-app explanation shown before the permission on both platforms.
- iPhone `PrivacyInfo.xcprivacy`: add Precise Location as above.
