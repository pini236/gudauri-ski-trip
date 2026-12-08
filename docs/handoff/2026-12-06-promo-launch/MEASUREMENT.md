# Builder brief: `/app` link measurement (promo launch, stage 1)

Owner: a Sonnet builder, medium effort. Branch `claude/promo-app-measurement`. Read `CLAUDE.md`, `docs/STATUS.md`, `docs/handoff/2026-12-06-promo-launch/PLAN.md` (stage 1) and the architect's row in `docs/ARCHITECTURE.md` (commit 03479fe, "promo /app measurement") first. The look of the page does not change; nothing is deployed (decision 93).

## What to build (the architect's conditions, all mandatory)

1. **Contract first:** add the two events to `docs/GROWTH.md` in the same commit, before the code.
   - `app_link_view`: `link_source` (the lowercase `s` value, max 40 characters, default `share`), `platform_guess` (`android`, `ios`, `desktop`), `lang`.
   - `app_download`: the existing event, with `store` (`play`, `appstore`), `link_source`, and a new `trigger` (`redirect` or `badge`).
   - The field is `link_source`, never `source` (`app_open.source` is already an enum).
2. **The redirect never waits.** No PostHog library on `/app`. One `navigator.sendBeacon` per view to the EU PostHog endpoint (same host and key `site/js/telemetry.js` uses) with a fresh random id (nothing stored) and `$process_person_profile: false`, then the redirect. Respect the same kill switch and `is_internal` flag as `site/js/telemetry.js`.
3. **Lowercase `s`**, sanitized as today (`[a-z0-9_-]`); the same value is the Play `utm_source` and the Apple `ct` (max 40). Add `utm_campaign=launch-2026` to the Play referrer. A link names a group, never a person.
4. **Apple link:** `https://apps.apple.com/app/gudi-gudauri-ski-map/id6825506333?pt=<PT>&ct=<s>&mt=8`. `PT` is a constant in `site/js/app-link.js`, empty for now (Pini sends the provider token `pt` from App Store Connect, Analytics, Campaigns); with it empty, leave `pt` out of the URL. `pt` is public and fine in the page.
5. **Bots:** link previews run no JavaScript; also send only when the page is visible (`document.visibilityState`), skip crawler user agents, and keep the existing `real_events` filter in PostHog.
6. **Privacy:** only the link tag and a platform guess; no identifiers; no policy, App Privacy or Data safety change.
7. **Tests:** extend `tests/applink.spec.ts` (one mode locally: `npm run test:quick -- tests/applink.spec.ts`): the beacon is sent once with the right fields, nothing is sent when the kill switch is on or in an `is_internal` visit, the redirect URLs carry `s`, `ct`, `utm_campaign`, and the page still redirects when the beacon fails. Push the branch; the full `tests` run is on GitHub.

## Not yours

The PostHog dashboard graphs (one per new event) are made by the manager once events exist. Deploying the site is the manager's, only when Pini asks. Do not change `docs/PRIVACY.md`, `site/privacy.html` or any other site file.

## Finish

Update `docs/STATUS.md` (return your row to free, one log line, three lines at most), push the branch, and send the manager (`session_01SJ69hvPgsv988fpVSzFq8z`, `send_message`) a report of at most ten lines: the commit, the test results, the exact link format to use per group, and anything the architect should re-check. Do not merge to `main`.
