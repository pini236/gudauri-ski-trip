# Brief: the in-app live camera player does not work on Pini's phone (15.12.2026)

Owner: the manager. Builder: one Opus session (effort high). Branch `claude/cams-player-fix` (both apps, branch only; the manager merges). Do not push to `main`. Nothing goes to any store or to TestFlight from this session.

## The report

Pini (15.12.2026, on the Android preview `0.1.1425`, built from `main` `e97a1821`): "the live stream inside the app does not work, is there a way to make it work?" The symptom (black, a YouTube error code, a spinner) is not known yet; the manager asked him for a screenshot. The two streams are `vBVWcSjPAZM` (Soliko) and `7uoyrER_QB4` (Kudebi), public live streams of the cafe channel `@Cafe_Vitamin_Gudauri` (`site/data/services.json`).

## What the manager already checked (15.12.2026 05:30Z, from the cloud)

- YouTube's embed page for both ids, requested with the site as Referer, reports `playabilityStatus OK`; oEmbed answers 200 for both (embedding is not disabled by the owner).
- So the cause is most likely in our player, or the stream is not broadcasting at that moment, or the id changed (a live stream that is stopped and restarted can get a new video id).

## The player today

Android `app/android/.../redesign/LiveCams.kt` (`CamWebPlayer`, `playerHtml`, `playerHost`): a system WebView, `loadDataWithBaseURL("https://gudauri-ski-trip.vercel.app/", html)`, the html holds one `youtube-nocookie.com/embed/<id>?autoplay=1&playsinline=1&rel=0` iframe, third-party cookies off, navigation limited to `youtube-nocookie.com`, `googlevideo.com`, `ytimg.com`. iPhone `app/ios/Gudi/Useful/CamsScreen.swift` (`CamWebPlayer`): the same page in a `WKWebView`, non-persistent store, hosts also `ggpht.com`. Architect conditions (do not break): view created only on tap and destroyed on close or background, JavaScript only and no bridge from the page to the app, no file access, embed built from a strictly parsed id, "open in YouTube" always under the player, no new permission, library, event or data.

## Your task

1. **Find the cause.** In the CI emulator (it has internet): add temporary logging to the QA log (`Qa.log`) for `onReceivedError`, `onReceivedHttpError`, `onConsoleMessage` and every blocked navigation, run the camera scene (`redesign3` has `redesign-svc-cams-play`), and read the log and the shots. Test the hypotheses: third-party cookies off breaking the embed; a request blocked by our host rule (for example `www.youtube.com`, `google` hosts, `ggpht.com`, `gstatic`) or by `shouldOverrideUrlLoading` on the iframe; Referer or origin (error 153); `autoplay` and gesture rules; the stream not live or the id stale. Use the IFrame API in the page (`enablejsapi=1`, a `message` listener inside the page itself, **no bridge to the app**) to read `onError` codes (2, 5, 100, 101, 150, 153) and the state, and print them to the log. Say plainly what you could and could not reproduce: a black frame in the emulator may be only the emulator's video decoding.
2. **Fix what you find** in both apps, the smallest change that makes it work.
3. **Fail visibly.** Whatever the cause, when the player errors or stays unstarted for 8 seconds, the page itself shows a clear Hebrew/English/Russian/Georgian line and a big "open in YouTube" button (the page is ours, strings passed in from `i18n/strings.json`; add keys only if needed, four languages, native short wording). An empty black player must never be what Pini sees.
4. Remove the temporary logging that is not wanted in the store build (keep QA-only logs behind `Qa.log`).
5. Checks: Android `./gradlew :app:testPreviewDebugUnitTest :app:assemblePreviewRelease`, push the branch, `android` green, `android-qa` `redesign3` for the cameras shots; iPhone: Linux tests, `iOS` push run green, `ios.yml shots=svc` for the cameras shots (no `shots=all`, the manager runs the full run).
6. **Look at the shots yourself** and report what is proven (the page loaded, the error codes read) and what only Pini's phone can prove (real playback with sound and the fullscreen button).

## Report

`docs/handoff/2026-12-15-cams-player-fix/REPORT.md` on the branch, then a message to the manager session (`session_01SJ69hvPgsv988fpVSzFq8z`), ten lines at most. Report early (one message) if you find that the cause is the streams themselves (not broadcasting or a changed id): then propose the data fix (`services.json` ids) rather than a code change.
