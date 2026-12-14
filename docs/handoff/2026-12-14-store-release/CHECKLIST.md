# Checklist for Pini: release of 14.12.2026

Filled by the manager before you start: iPhone build `BUILD`, Android store file `AAB_VERSION`. Texts: `IOS-1.3.1.md` and `ANDROID-PLAY.md` (both drafts, edit freely). Ask the manager first whether the tour is in the builds: if yes keep the (tour) lines, if not delete them.

## iPhone (App Store Connect)
1. If 1.3.0 is still in review or not released, wait or release it first.
2. `+` next to iOS: new version (the number in `IOS-1.3.1.md`).
3. Build: choose `BUILD`. If it is not listed, Apple is still processing it.
4. What's New: paste he, en, ru.
5. Reviewer notes: keep the 1.3.0 notes, replace the one paragraph as written in the file.
6. App Privacy and description: no change.
7. Release: manually, phased release on. Add for Review, Submit.

## Android (Google Play Console)
1. Download `ski-store.aab` from release `android-store` (`AAB_VERSION`).
2. Production, Create new release, upload.
3. Release notes: paste iw-IL, en-US, ru-RU (each under 500 characters).
4. Rollout 100 percent, Send for review.

## Before you submit
Neither build was tried on a phone or a device. Ask the manager that the full runs on the same code are green.

## Declarations
Play data safety and App Privacy label: no answer expected to change, since no new data is collected. NOT audited by this session: the manager confirms.
