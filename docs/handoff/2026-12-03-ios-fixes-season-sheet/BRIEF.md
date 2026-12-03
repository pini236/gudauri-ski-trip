# I-13: pre-season sheet from the top pill (iPhone and Android, approved by Pini 3.12.2026)

Spec (the single source): `design/handoff/2026-12-03-trip-pass-sheet/README.md`; boards IX00 to IX4 on the new canvas https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2. Ledger row I-13 in `docs/handoff/2026-12-03-ios-feedback/LEDGER.md`.
- iPhone (branch `claude/ios-season-sheet`, based on `claude/ios-batch1`, which already carries the other 3.12 iPhone fixes and touches `ShellSheets.swift`/`ShellView.swift`): content-sized floating sheet with the wait ring and two tiles; with and without a trip.
- Android (branch `claude/android-season-sheet`, based on `main`): the same `LiveSheet` gains the ring and tiles; keep its sheet.
- Architect condition (181e7d8): reuse the shared rules and fixtures (`season-countdown.json`, `skipass-calc.json`), no price logic per platform; days to flight only from the trip saved on the phone.
- Three new keys (`app.season_tile_flight`, `app.season_tile_buy`, `app.season_tile_when_sub`) in `i18n/strings.json`, four languages as in the spec (ru/ka go to the content check): the Android builder adds them first and pushes; the iPhone builder takes them from there or adds identical ones. `python3 i18n/check.py` and `python3 tools/check-site-i18n.py` must stay green.
- Read `CLAUDE.md` and the platform CLAUDE.md. Branch only, never push to `main`; do not edit `.github/workflows/`; nothing to Apple. CI: read only the failing step. Do not edit the ledger or STATUS. A visual build needs the design reviewer (`session_017QrNw7nFaumJ4hZW4rcMnk`) before merge.
- Report to the intake session `session_017QrNw8mQWfB26HS1F2HSfK` in at most ten lines (branch, SHA, CI, open points), then stop.
