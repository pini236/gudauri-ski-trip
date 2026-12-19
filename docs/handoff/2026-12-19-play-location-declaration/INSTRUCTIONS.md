# Google Play Console: "Location permissions" declaration (19.12.2026)

**ON HOLD (Pini, 19.12.2026): do nothing in the console yet. The declaration waits until after the Android version
is uploaded.** The live `/privacy` page was deployed the same day (deployment `dpl_8RLE6tDDqX9rLgGuSxbDy4r9GKco`,
`main` `b80f02d6`) and now carries the group location paragraph, so the policy part of Step 3 is done. Data safety and
the content rating questionnaire are still to be updated before Production.

Instructions for the agent that operates Pini's Play Console. Written by the manager session from the repo,
checked against the code on `main` (`008e22ef`) and the live site on 19.12.2026. Pini does the final press on
every submission; nothing is uploaded to Production by the agent.

## What Pini saw

Play Console, app "Gudi", App content. One declaration needs handling: **Location permissions**. Google's text:
at least one APK or App Bundle includes the location permissions in the manifest; the timeline says "Now: remove
location permissions or submit a declaration". The deadline date and the form fields were not in the screenshot.

## Facts about the app (verified in the repo, `app/android/app/src/main/AndroidManifest.xml`)

Permissions in the store manifest: `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `FOREGROUND_SERVICE`,
`FOREGROUND_SERVICE_LOCATION`, `POST_NOTIFICATIONS`, `WAKE_LOCK`, `VIBRATE`, `INTERNET`, `ACCESS_NETWORK_STATE`,
`RECEIVE_BOOT_COMPLETED`. **There is no `ACCESS_BACKGROUND_LOCATION`.** The location, GPS and network hardware
features are `required=false`.

Three uses of location, all while the app is in use (foreground):

1. **"Where am I" on the ski map.** The app reads one position while the map is open, to show the user on the
   mountain. Processed on the phone only.
2. **Ski day recording** (foreground service of type `location`, class `DayRecService`). The user taps Record in the
   open app and chooses "All day" or "One descent". A persistent notification with a Stop button shows the whole
   time. It stops on Stop, when a measured run ends, or automatically after 20 minutes without movement outside the
   resort (60 minutes inside), with a warning first. Readings are stored on the phone only and never sent to our
   servers. The foreground service declaration for this was already approved (build 0.1.533, Nov 2026); the video
   and text are in `docs/PLAY.md`, section "FOREGROUND_SERVICE_LOCATION".
3. **Group live location (new, opt-in).** Only after the user taps a consent card for a specific group. It sends
   a position only while the app is open and a visible "sharing" pill is on screen, with a one-tap pause. It is not
   a foreground service and uses the same when-in-use permission (code: `live/LiveAndroid.kt`, "the existing
   when-in-use permission only, no always, no foreground service"). What is sent to our server (Supabase, EU):
   the point rounded to about 11 m, accuracy rounded up to 10 m (a reading worse than 200 m sends nothing), only
   when inside the Gudauri resort box, at most one write every 5 seconds. One row per person, **latest position
   only, no history**, deleted 10 minutes after the last update. Consent ends the day after the group's trip.
   Only members of the same group see it. Block, leave, pause or stop ends it. No location is sent to analytics
   (PostHog) or crash reporting (Sentry).

## What the agent must do

### Step 1: read before acting (do not submit anything yet)

Open the "Location permissions" card in Play Console and write down, then report to Pini:
- the deadline date;
- which app versions (version codes) and tracks contain the permission ("which versions" link);
- the exact questions and fields of the declaration form, in the language shown;
- whether the form asks about background location, and whether it asks for a video.

If the console says a background location declaration is required, **stop and report**. We do not request background
location, so something unexpected is in a build. Possible cause: a library adding the permission through manifest
merge. Pini's session will check the merged manifest of that exact version code.

### Step 2: the declaration (only after Pini confirms the Step 1 report)

- Declare the **foreground** location uses above: map position, user-started ski day recording (foreground service
  of type location, notification with Stop, auto stop), and opt-in group sharing while the app is open.
- State plainly, if asked: the app does **not** request background location (`ACCESS_BACKGROUND_LOCATION`), and does
  not use a battery-optimisation exemption. Do not tick background location as a use. Do not claim background
  location is needed.
- Do **not** remove the permissions: the map position, the ski day and the group sharing all need them, and removing
  them would break the app.
- Do **not** write that location "never leaves the device" for the whole app. That is true only for ski day recording
  and the map position. Group sharing sends a rounded point to our server, as described above. Say which is which.
- If a video is requested, reuse the existing ski day foreground service video (see `docs/PLAY.md`). If it must show
  the group sharing too: card, then the visible pill, then pause. Pini records it himself.
- Use short plain English, factual, no marketing words.

### Step 3: related forms (find them, prepare the text, do not publish with them wrong)

The current Data safety answers say location is **not collected** (`docs/PLAY.md`, section Data safety, item b).
**That is wrong for any build that carries group location sharing** (the Android build from `main`).
Before any such build is published to Production:
- Data safety: add **Location**: approximate location and precise location, collected, **optional** (user opts in),
  purpose **App functionality**, **not shared** with third parties (Supabase is a service provider processing for us),
  encrypted in transit, deletion on request (account deletion in the app and the support address).
- Content rating questionnaire: "Share location" was `No`; it should become `Yes` (location shared with other users,
  group members only, opt-in). Re-submit the questionnaire if Play requires it.
- Privacy policy: the approved text with the group location paragraph is merged in the repo (`docs/PRIVACY.md`,
  `site/privacy.html`) but **not live**. The live `/privacy` page (checked 19.12.2026) still says location is "not
  sent to us or to anyone else". Play requires the policy to match the app. **Pini must approve a manual deploy of
  the site first** (decision 93: sites deploy by hand only). The agent does not deploy.

Prepare the exact text of the Data safety changes and report it; do not save or publish it until Pini says so.

### Hard limits

- Do not upload any bundle or change any release or track. In particular **do not upload a store AAB built from
  `main` to Google Play**: it holds the group location card and dormant push code, and the server side of push is
  not live yet.
- Do not submit the declaration, the Data safety form or the content rating without Pini's explicit "go" on the exact
  text.
- No secrets, no passwords, no other people's emails in anything you write or send.
- If anything does not match this document (a field asks for something we do not do, a version contains a permission
  not listed above), stop and report. Do not guess.

## Report back to Pini, in Hebrew, plain and short

1. The deadline and the version codes and tracks affected.
2. The form's questions as shown, and the answer you propose for each.
3. What else the console wants (video, Data safety, content rating, policy URL).
4. What is waiting for Pini: the site deploy of `/privacy`, his "go" on each submission.

## Open items on our side

- `/privacy` manual deploy before any store submission carrying group location (Pini's word).
- Data safety and content rating update (this document, Step 3), before the Android build with group sharing goes
  to Production.
- Merged manifest check of the version code the console names (manager session).
