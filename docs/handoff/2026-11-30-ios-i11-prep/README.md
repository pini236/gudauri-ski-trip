# iOS I11 pipeline prep (DevOps, 30.11.2026)

Branch `claude/ci-ios-release-prep`. Inert until the iPhone session retires `#if DAYREC` and `project-dayrec.yml` into the one `project.yml` (part I11): nobody picks the new variant before that. Not merged; the architect reviews first (release chain, rule 11).

## What the branch changes
- `ios-release.yml` and `ios.yml`: a third `variant`, **`release`** = the one build with the ski day, marketing version 1.2.0 and up. It uses the default `project.yml` (not `project-dayrec.yml`), signs the app and the Live Activity extension like `dayrec` (the profile conditions are now `!= plain`), and runs the binary gate with the new mode.
- `tools/check-ios-variant.sh`: `release` requires background location and the temporary-location key, and a marketing version of 1.2.0 or above (1.0 and 1.1 are in the store; App Store Connect refuses a repeat, error 90478). Checked by hand against 1.0, 1.1, 1.1.5 (fail) and 1.2, 1.2.0, 1.10.0, 2.0 (pass).
- `tools/check-ios-store-binary.sh`: second argument `release`: the location calls are expected, only the tester export (`TesterExport`, `RawLogExport`) must be absent. `plain` is unchanged.
- Build number: `CURRENT_PROJECT_VERSION=${{ github.run_number }}` already only grows and is shared by every variant, so it never resets.

## What stays for the I11 builder (iPhone session) and Pini
- Retire the split in the app: `project.yml` carries the ski-day keys, `MARKETING_VERSION` 1.2.0, `#if DAYREC` gone; then `plain` and `dayrec` and `project-dayrec.yml` are deleted and `release` becomes the default (a second small `.github` change after that merge).
- Phased release (7 days) and manual release are settings in App Store Connect at submit time: Pini's gate, not CI (`docs/APPLE.md`).
- Sentry for iPhone, privacy label, policy line, screenshots, What's New: the I11 list in `PLAN.md`; the screenshot workflow `ios-store-shots.yml` needs the same variant input when the split goes.
- Not tested on a Mac runner (no secrets here); a first `archive_only` run with `variant=release` is the check once the app side lands.
