# Checklist for Pini: games release (9.12.2026)

**Status 9.12.2026 (per Pini): iPhone 1.3.0 build 91 submitted, Waiting for Review; 1.2.1 is already Ready for Distribution, so the choice below is closed. Google Play 0.1.1303 is published (per Pini, 9.12.2026). Still to do: English and Russian games screenshots, age-rating answers before 15.1.2027, a phone check of build 91 before pressing Release.**

Filled in: iPhone build **91** (TestFlight, version 1.3.0), Android store file **0.1.1303**. The paste texts are in `APPLE-1.3.0-PASTE.md` and `PLAY-RELEASE-PASTE.md`; the step page (one copy button per text) follows the same order.

## Choice before anything: 1.2.1 or 1.3.0

1.2.1 (build 89) is in Apple's review. **Wait:** let it clear, release it, then submit 1.3.0 (the safe default; the games arrive a day or two later). **Cancel:** remove 1.2.1 from review and submit 1.3.0 alone (faster; 1.3.0 includes the 1.2.1 fixes, but you give up the place in the queue).

## iPhone (App Store Connect)

1. Decide the choice above.
2. App Store Connect, the app, `+` next to iOS: new version `1.3.0`.
3. Build: choose build `91` (TestFlight, version 1.3.0). If it is not listed, Apple is still processing it.
4. What's New: paste he, en, ru (section 1 of the Apple file).
5. Description: replace the games line in he, en, ru (section 2). Promotional text: unchanged.
6. Screenshots: ten per language, in the order in section 5. Upload the 1320x2868 files.
7. App Review Information, Notes: paste section 3, replace `XXXXXX` with the review group code. Sign-in required: off.
8. App Privacy: no change, nothing to tick.
9. Version release: manually; phased release: on.
10. Add for Review, then Submit. Nothing is submitted by the manager.

## Android (Google Play Console)

1. Download `ski-store.aab` from release `android-store` (version `0.1.1303`).
2. Production, Create new release, upload the file.
3. Release notes: paste he, en, ru (Play file, section 2).
4. Store listing, phone screenshots: replace with the new set (5 to 8).
5. Data safety and Content rating: no change. If the console asks to re-confirm, answer as in section 4 of the Play file.
6. Rollout 100 percent, then Send for review.

## Before pressing submit, ask the manager

Full runs: TestFlight build 91 from `504a32d1` (docs-only difference from `e87b91af`), full run 48264031005; Android `android-qa` run 48198621482 green on the same code. Not checked on a device: the games, haptics, sound, the light status bar on game screens.
