# Season rule: a fresh all-closed lift report must not hide the countdown

Manager brief, 14.12.2026. Architect verdict: APPROVED (`docs/ARCHITECTURE.md`, row 4cb7a079). Opus builder, medium effort, branch `claude/season-fresh-rule` from `main`.

## The bug
`Season.decide(season, today, fresh, seenOpen)` returns LIVE whenever the lift report is fresh. Since the status job went live (every 10 min, 04:00 to 13:50 UTC) the report is fresh by Georgian daytime although every lift and piste reads closed (`open:false`). So the pre-season countdown, season sheet and top pill vanish by day and return at night. It also breaks the redesign2 QA season steps (`season shown` missing), because the emulator now sees a fresh status.

## The rule (architect)
A fresh report is the lift board only if some lift or piste has `open: true`, OR the resort's local date (Asia/Tbilisi, from `season.tz`) is on or after `season.open`. Otherwise the countdown rules apply (countdown before the date, opening day on it). Planned or pending does not count as open. A stale report never makes it live (unchanged).

## Do, in this order
1. **Fixture first:** `tools/fixtures/season-countdown.json` (schema: `report` is `"none"` or `"fresh"` today). Add the report shape you need (for example `"fresh-closed"`, `"fresh-open"`, `"stale-open"`) and cases: fresh + nothing open + before the date -> countdown with days; fresh + one lift open + before the date -> live; fresh + one piste open + before the date -> live; fresh + nothing open + on or after the date -> live; a stale report that shows something open before the date -> countdown; keep all 21 existing cases passing. Update `about`.
2. **Site checker** `tools/check-season.py` (+ the `tests.yml` step if needed): read the new shape, pass all cases.
3. **Android** `season/Season.kt` and its caller (`MainActivity.kt` near line 852, `lstat.fresh` and the report): pass whether anything is open; `SeasonTest.kt` reads the fixture. Also check every other place that treats `fresh` as "season is live" (grep `Season.decide`, `Kind.LIVE`, the top pill, the season sheet, `LiveNow.kt`, `LiveLifts.kt`, `Overview.kt`) and keep them consistent.
4. **iPhone** `app/ios/Packages/GudiCore/Sources/GudiDomain/Season.swift` and `SeasonPricesTests.swift` (no Swift compiler in the cloud: `ios.yml` is the compiler; keep the Swift small and mirror the Android logic exactly), plus the iPhone call site.
5. **QA:** `app/android/qa/run.sh` redesign2 (`qa "--es qa.redesign season"` around line 2242) must not depend on the live status: add `--es qa.status none` if that is how other season steps pin it, or pin the status in the scenario; make sure the emulator state is deterministic. Do not weaken any check.
6. Docs: `docs/PARITY.md` row (the season rule), a STATUS log line (max 3 lines) and your STATUS row. No new decision number.

## Rules
Branch only (`claude/season-fresh-rule`), do not push to `main`; one push when `python3 tools/check-season.py`, `python3 i18n/check.py` and the Android unit test compile are as green as you can check locally, then watch `android` and `iOS` CI for your branch once (do not poll). Do not re-run other sessions' runs. No change to server, contract, privacy or strings. No Apple, no TestFlight, no deploy. Report to the manager in at most 10 lines: what changed, CI result, anything not verified.
