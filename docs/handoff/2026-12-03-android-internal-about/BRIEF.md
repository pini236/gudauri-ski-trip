# Android: restore the hidden `is_internal` long press in the new About screen (3.12.2026)

**Why:** Pini cannot mark his Android phone as an internal test device. The hidden switch exists only in the old About page (`home/Soon.kt`, the version `Text` with `detectTapGestures(onLongPress)`), and the new About screen the app shows today (`redesign/LivePeople.kt`, `AboutScreen`, the version line in the `top` slot, about line 1715) has none. Contract (approved 22.11.2026): `docs/GROWTH.md` ("is_internal"), `docs/PARITY.md` section 21. iPhone already has it (`app/ios/Gudi/Shell/AboutPane.swift`, long press 1.5 s, success haptic on, warning haptic off).

## Do

1. Put the same hidden long press on the version line of the new `AboutScreen`: toggle `InternalFlag` through `Telemetry.setInternal(context, !InternalFlag.on(context))` exactly as `Soon.kt` does, one haptic tick for on and two for off. **No visible text, no layout or design change, no new strings.**
2. Check whether the old page (`Route.About` in `MainActivity.kt`, `home/Soon.kt`) is still reachable from the new app. Report the answer in one line; leave the old page as it is.
3. Keep the unit test `InstallChannelTest` green. Add a small test only if a cheap one fits the existing test setup (no new emulator part: the test policy is "do not overdo tests").
4. Update the Android cell of the `is_internal` row in `docs/PARITY.md` (section 21): the switch now lives in the new About screen too.

## Rules

- Branch `claude/android-internal-about`, based on `main`. **Do not merge to `main`:** a push to `main` builds a new store file, and the manager will release this together with `claude/android-back-exit` and `claude/android-season-sheet` as one Android release.
- Check only the area you touch: `npm`/site tests are not needed. Run the Android unit tests for the telemetry package and a compile of the store and preview flavors (CI on the branch is enough; do not wait idle for it).
- No secrets, no change to the measurement contract, no new event, no change to `server/` or `i18n/`.
- English everywhere. Sonnet, medium effort. Message to the manager (`session_01SJ69hvPgsv988fpVSzFq8z`) at the end only: at most ten lines, the branch, the commit and the CI result. Do not edit `docs/STATUS.md`; the manager records it.
