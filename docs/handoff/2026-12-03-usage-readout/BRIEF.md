# Usage readout: what real users did in the apps and on the site so far (3.12.2026)

**Asked by Pini on 3.12.2026:** "open a session that decodes how the app has been used so far".
**Purpose:** one clear, honest picture of who uses Gudi, how, where they drop, and what breaks, before the iPhone 1.2.0 submission and the trip (10 to 15.1.2027). Analysis only: no code, no product change, no live-service change.

## Sources (read only)

- **PostHog, EU, project 291066.** Use the `real_events` view only: it is the single definition of a real user (store or site, no emulator, no bots, no test builds, no `is_internal`, no pre-launch testers: Android before 23.10.2026, iPhone before 6.11.2026). Dashboards: https://eu.posthog.com/project/291066/dashboard/1140113 (real users) and `/dashboard/990610` (old, all traffic, for comparison only). Event contract: `docs/GROWTH.md`, section "Usage measurement" (grep it, do not read the whole file). Metric definitions and ready queries: `docs/ANALYTICS.md` (Hebrew, read on demand).
- **Sentry, org `piniz` (EU, `de.sentry.io`):** projects `gudi-android`, `gudi-ios` (created 2.12.2026; the build that reports to it, 1.2.0, is not public yet), `gudi-web`. Environments `qa` and `test-lab` are test noise.
- **Not reachable from here:** Google Play Console and App Store Connect (downloads, installs, ratings). List exactly which store numbers Pini should read for the full picture (and where to click), do not guess them.

## Questions to answer

1. **Volume.** Anonymous distinct users, opens, returning users (D1 and D7 where the data allows) by platform (Android, iPhone, web), by app version, and by week since launch (Android 23.10.2026, iPhone 6.11.2026; Android `first_open` where present).
2. **Who.** Language and country mix (he, en, ru, ka; IL, GE, other).
3. **What they use.** Screens and key flows by user count and action count: map and runs, run card, shelf and lifts, weather, food, trip card and pass, meetup, group and sign-in, day recording and its share, Kobi, games, share. Most and least used; differences between Android and iPhone (`docs/PARITY.md` for expected parity).
4. **Funnels and drop-offs.** Open to first meaningful action; day recording start, finish, share; group join; sign-in. Where people stop.
5. **Quality.** Crash-free rate by version; top unresolved Sentry issues (new since 23.10.2026), per project and version; web errors. Exclude the known test noise.
6. **Data quality.** Contract events that never arrive, events that arrive but are not in the contract, platform gaps (PostHog flags every iPhone event as a bot, which the view handles), spikes, and anything that makes a number unreliable.
7. **Recommendations.** At most seven, ranked, each with its evidence and a cost (small, medium, large). Include what to measure on the trip (11 to 14.1.2027) that we do not measure today, within the privacy rules.

## Rules

- **Anonymous aggregates only.** No person-level export, no ids, no coordinates, no invite codes in any file, message or commit. No raw event dumps pasted anywhere.
- **Read only on live services:** no config change, no new event, dashboard, alert or view, no deletes, no key creation.
- **No code, site, app or server change.** The only files you add are in this folder.
- **Secrets:** never ask Pini to paste a key in chat. If the PostHog or Sentry tools are not available in your session, stop and tell the manager exactly what is missing (host, read scope); do not fabricate numbers and do not substitute test data.
- **Honest numbers.** Every number states its period, filter and the query or dashboard behind it. Mark samples under 30 as small and draw no percentage conclusion from them. Pini's own phones and his friends' tests are probably a large share of the users: say how you separated them, or that you could not.
- **Token saving.** Aggregate in SQL (counts, groupings), do not page through events; read only the doc sections you need; no research agents. Model Sonnet, medium effort.

## Deliverable and handback

- `docs/handoff/2026-12-03-usage-readout/REPORT.md`, English, at most two pages: a ten-line summary on top, then tables, the recommendations, and open questions for Pini.
- Branch `claude/usage-readout`, docs only. Push it and tell the manager. The manager merges (docs, `[skip ci]`), records it in `docs/STATUS.md` and the Monday board, and relays the result to Pini in Hebrew. Do not edit `docs/STATUS.md` yourself.
- Message to the manager (`session_01SJ69hvPgsv988fpVSzFq8z`) at the end only, or when stuck: at most ten lines and the file path.
- When done, the session is archived by the manager.
