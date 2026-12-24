# Store forms for the version that sends a ski-day summary (draft, light design, 23.12.2026)

Nothing here is submitted. Spec: `docs/handoff/2026-12-23-dayrec-light/BRIEF.md` and the architect's follow-up 6 in `docs/ARCHITECTURE.md`.
Replaces the 22.12.2026 draft, which described an upload of the whole recorded route; that is not built into the apps any more.
**24.12.2026: only the timing changed (during and after, not only after). The data is the same, so no label changes.** The "during" wording belongs to the first version with checkpoints; a version without them sends only after the recording.
Fill these in **with that version and not before**: earlier builds keep everything on the phone.
Before submitting: the new `/privacy` must be live (manual deploy, after Pini approves the text).

**What is sent:** one small summary per recording, sent about every 15 minutes while it runs and once when it ends (each one replaces the one before; since 24.12.2026): how the recording went, day totals (including top speed and falls), the date, and the order of the parts of the day (lifts, runs, stops, walking, climbing, driving) with their durations. No coordinates, no clock times, no moments text, no device model. The recorded track stays on the phone.

## Open before submitting

1. **A card line is still required** (Google prominent disclosure covers data derived from location). The architect's example: `סיכום היום (המסלולים והרכבלים) נשמר גם אצלנו, כדי לשפר את האפליקציה`. Pini prefers a line that says `הנתונים`; he words it, at this gate.
2. **Deleting the app keeps the summaries on the server** until 31.5.2027 unless deleted first; the policy says so.

**Analytics events are not linked to the user.** `dayrec_upload` carries no recording ID (architect follow-up 4): result, attempts, duration, reason, platform and app version; never location, speed, run name or time. So `App interactions` / `Product Interaction` stay as declared (not linked); only the summary (location) is linked.

## 1. Google Play: Data safety

Console: `Policy and programs`, `App content`, `Data safety`. Change only these rows; the rest stays.

| Question | Answer |
|---|---|
| Data type | `Location`, `Precise location` (one run is under Google's 3 square kilometres, even without coordinates) |
| Collected | Yes |
| Shared | No (Supabase is a service provider) |
| Processed ephemerally | No |
| Required or optional | Required (part of the recording feature; there is no separate switch) |
| Purposes | `App functionality`, `Analytics` |
| Encrypted in transit | Yes (already declared) |
| Linked to the user | Yes (the account, or a random identifier the app creates; no name, no email). Play has no separate field for this: say it wherever the console or a reviewer asks |
| Ages | 13 to 17: the same rules as everyone, no exception |
| Deletion | In the app: delete a recording or all of them (server summaries too), or delete the account (Settings, Account). Web: `https://gudauri-ski-trip.vercel.app/account`, or by email to the support address |

- Group location sharing also sends an approximate position (rounded to about 10 m). Check what the console says today: if `Approximate location` or `Precise location` is not declared for it yet, this submission must cover it too.
- Content rating questionnaire, `shares location with other users`: Yes because of group sharing, not because of this upload.

## 2. Google Play: location permission and foreground service

`Foreground service permissions`, type `Location`. Replace the feature description (the other texts and the video stay as in `docs/PLAY.md`):

```
Ski day recording. While the app is open, the user taps "Record" and chooses "All day" or "One descent". The app then starts a location foreground service that reads GPS location, speed and altitude once per second, including while the screen is off and the phone is in a pocket. This lets the app show live speed, recognise which lift and which ski run the user is on, and build a timeline and map of the day. A notification is shown the whole time, with a Stop button. Recording stops when the user taps Stop, when a single measured run ends, or automatically after 20 minutes without movement outside the ski resort (60 minutes inside it), with a warning first. Location is processed on the device and the recorded track stays on the phone. During the recording (about every 15 minutes) and when it ends, a short summary is sent to our server (how the recording went, day totals, and the order of lifts and runs with how long each took; no coordinates and no times of day), linked to the user's account or to a random identifier the app creates, so we can check that recording works. It is deleted when the user deletes the recording or the account, and in any case on May 31, 2027. The recorded track is never sent, and the summary is not used for advertising. The app does not request background location (ACCESS_BACKGROUND_LOCATION) or a battery-optimisation exemption.
```

## 3. Apple: App Privacy

App Store Connect, `App Privacy`, `Edit`:

| Data type | Purposes | Linked to the user | Tracking |
|---|---|---|---|
| `Location`: `Coarse Location` | `App Functionality`, `Analytics` | Yes | No |

Coarse, because no coordinates are sent (resolution well below three decimal places). Keep any `Precise Location` row that group sharing already needs.

`PrivacyInfo.xcprivacy` needs the same entry (iPhone builder; check it is in the build).

## 4. Store descriptions (Google Play and App Store)

Replace the recording bullet. The "Where am I ... never leaves your phone" bullet stays: it is about that button only.

he:
```
• הקלטת גלישה: לוחצים על כפתור ההקלטה, והאפליקציה מזהה את הרכבלים והמסלולים שלך. בסוף היום: ציר זמן, סיפור היום וסרטון לשיתוף. בזמן ההקלטה ואחריה נשלח לשרת שלנו תקציר שלה, בלי נקודות מיקום ובלי שעות, כדי שנבדוק ונשפר את ההקלטה. המהירות המרבית היא הערכה.
```
en:
```
• Record skiing: tap the record button and the app recognizes the lifts and runs you take. At the end of the day: a timeline, the story of your day and a video to share. During a recording and after it, a short summary (no location points, no times of day) is sent to our server so we can check and improve recording. Top speed is an estimate.
```
ru:
```
• Запись катания: нажмите кнопку записи, и приложение распознает подъёмники и трассы, которыми вы пользуетесь. В конце дня: хронология, история дня и видео, которым можно поделиться. Во время записи и после неё на наш сервер отправляется краткий отчёт о ней (без точек местоположения и без времени суток), чтобы мы могли проверять и улучшать запись. Максимальная скорость — оценка.
```
ka (Play only; not checked by a speaker):
```
• სათხილამურო ჩაწერა: დააჭირეთ ჩაწერის ღილაკს და აპლიკაცია ამოიცნობს თქვენს საბაგიროებსა და ტრასებს. ჩაწერის დროს და მის შემდეგ ჩვენს სერვერზე იგზავნება მისი მოკლე ანგარიშგება (მდებარეობის წერტილებისა და საათების გარეშე), რათა ჩაწერა შევამოწმოთ და გავაუმჯობესოთ. მაქსიმალური სიჩქარე შეფასებაა.
```

The App Store text for iPhone (no video there) keeps its own wording of the end-of-day items and takes the same last two sentences.

Sources of the old line: `i18n/store-listing-2.0.md` (Play, live), `i18n/store-listing-1.2.md` (App Store proposal), `i18n/appstore-listing.md`.

## 5. Reviewer notes (Apple)

In the recording paragraph, replace "Location is processed and stored only on the device..." with:

```
Location is processed on the device and the recorded track stays on the iPhone. During the recording (about every 15 minutes) and when it ends, a short summary is sent to our server (how the recording went, day totals, and the order of lifts and runs with how long each took; no coordinates and no times of day), linked to the user's account or to a random identifier the app creates, so we can check that recording works. It is deleted when the user deletes the recording or the account, and in any case on May 31, 2027. The recorded track is never sent, and the summary is not used for advertising or tracking.
```

## 6. What must change in the apps (for the builders, so the whole set is visible)

- The four phone-only strings lose the claim: `app.rec_perm_local`, `app.dayrec_text`, `app.days_empty`, `app.records_private` (he, en, ru, ka).
- Location permission strings on both platforms must not say that nothing is sent. Today's iPhone string (`NSLocationWhenInUseUsageDescription`) mentions only the map and group sharing, not recording: it should name the recording.
- `NSLocationTemporaryUsageDescriptionDictionary.DayRecording` in `app/ios/project.yml`: "The track stays on this iPhone" is true again in this design, but a summary is sent; Pini had approved dropping the sentence on 22.12. Keep it dropped unless he says otherwise (check the localized `InfoPlist.strings`).
- Check the in-app explanation shown before the permission on both platforms.
- iPhone `PrivacyInfo.xcprivacy`: add Coarse Location as above.
