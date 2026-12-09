# Pre-launch baseline (PostHog, project 291066)

Window: 9.11.2026 00:00 UTC to 9.12.2026 15:00 UTC (30 days), taken on 9.12.2026 by the PostHog analyst session.
Source for every number: the saved view `real_events` (store builds and the site; no emulator, bots on web, test builds, `is_internal`, or pre-launch testers; same definition as the dashboard "משתמשים אמיתיים", https://eu.posthog.com/project/291066/dashboard/1140113). Query ids Q1 to Q9 are in the last section. A device is a `distinct_id` (an install or a browser), not a person.

## Read this first (limits)
- A store click is not an install. Installs per group exist only for Android (Play referrer, `app_open` `source=store` with `utm_source`) and, for iPhone, only in App Store Connect (aggregated, a day late, needs the `pt` token).
- No session data: no crash-free percentage, no session length. Only events.
- Numbers are small (94 devices). Differences under about 10 devices are noise. All numbers are indicative.
- Country is unusable: `$geoip_country_name` is empty on every event since 1.11.2026 (Q4), so there is no country split (see proposal 1). Time zone is the only stand-in.
- Today (9.12) the web shows 11 devices, nine of them on the privacy page: probably store review or link checkers, not skiers (unverified). Before today the web count was 18.
- Feature counts mix two app generations. The redesigned builds (Android 0.1.1141, 0.1.1213, 0.1.1303; iPhone 1.2.0, 1.2.1) do not send `screen_view` `map`, `run_open`, `status_view` or `map_view` (Q9). So "map", "run card" and "lift status or weather" come almost only from old versions (Android 0.1.283, 0.1.533; iPhone 0.1, 1.1) and understate use on the current builds. Do not compare these three with a post-launch number from the redesigned builds without checking the events first (see proposal 2).

## 1. Real devices by platform (Q1, Q2)
| Platform | Devices | New in window | Seen before window | Active on 2+ days | Active on 4+ days | Opens (`app_open`) |
|---|---|---|---|---|---|---|
| iPhone | 38 | 37 | 1 | 5 | 2 | 146 |
| Android | 27 | 26 | 1 | 4 | 1 | 100 |
| Web | 29 | 28 | 1 | 1 | 1 | 36 |
| **Total** | **94** | 91 | 3 | **10** | 4 | 282 |

"New" = first event ever in `real_events` falls inside the window. Because the view starts at each store launch (Android 23.10, iPhone 6.11), "seen before window" is tiny and "new" is nearly everyone. The useful returning figure is "active on 2+ days": 10 devices (11 percent). Android first opens from the Play store (`first_open`, `source=store`) in the window: 22 (the Launch dashboard summary tile, from the same view).

## 2. Language (Q3) and country (Q4, Q5)
| Language | Devices |
|---|---|
| en | 73 |
| he | 19 |
| ru | 14 |
| ka | 1 |

(Rows add to more than 94: a device that changed language counts in each.) The interface language is a weak signal of who the user is: 73 English devices include every phone set to English.

Country: unknown for all 94. Last known time zone per device (Q5, a stand-in only): `America/Los_Angeles` 34, none 38, `Asia/Jerusalem` 7, other 15 (Moldova 3, Georgia 2, Poland 2, Russia 2, Belarus 2, NZ 2, Philippines 1, South Africa 1). The Los Angeles time zone is most likely CI and cloud test traffic, the same cluster as the "US users" of the 3.12 readout (not verified); it probably does not mean American skiers. Only 7 devices carry an Israeli time zone, so the Israeli audience of the promo is almost entirely new.

## 3. Versions in use (Q6)
| Platform | Version | Devices | Last seen |
|---|---|---|---|
| Android | 0.1.533 | 11 | 30.11 |
| Android | 0.1.1213 (store) | 7 | 8.12 |
| Android | 0.1.1141 | 4 | 2.12 |
| Android | 0.1.283 | 3 | 14.11 |
| Android | 0.1.1303 (games release) | 2 | 9.12 |
| Android | 0.1.523 | 2 | 13.11 |
| iPhone | 1.1 | 14 | 4.12 |
| iPhone | 1.2.0 | 13 | 8.12 |
| iPhone | 0.1 | 10 | 29.11 |
| iPhone | 1.2.1 | 3 | 9.12 |
| Web | web | 29 | 9.12 |

Most Android devices (16 of 27) are on builds older than the redesign and not seen for more than a week: those are one-time or tester devices rather than active users. A device that updated appears under two versions (so rows exceed the platform totals).

## 4. Screens (Q7, devices that opened each screen)
| Screen | Devices | Web | Android | iPhone |
|---|---|---|---|---|
| home | 77 | 12 | 27 | 38 |
| map | 25 | 0 | 8 | 17 |
| about | 21 | 0 | 9 | 12 |
| meet | 19 | 0 | 5 | 14 |
| games | 18 | 0 | 4 | 14 |
| account | 13 | 8 | 5 | 0 |
| game (inside a game) | 12 | 0 | 2 | 10 |
| trip form | 12 | 0 | 1 | 11 |
| group | 11 | 0 | 1 | 10 |
| privacy | 9 | 9 | 0 | 0 |
| day (ski day) | 7 | 0 | 7 | 0 |
| sign-in | 4 | 0 | 4 | 0 |

## 5. Features (Q8, Q10; devices unless noted; see the generation caveat above)
| Feature | Devices | Android | iPhone | Notes |
|---|---|---|---|---|
| Map (`map_view` or screen) | 25 | 8 | 17 | old builds only |
| Runs: run card (`run_open`) | 13 (142 opens) | 6 | 7 | old builds only |
| Runs: flight over a run (`run_fly_start`) | 12 | 6 | 6 | current builds too |
| Lift status or weather (`status_view`, `weather_view`) | 30 | 8 | 17 (web 0) | `status_view` 25, `weather_view` 21; old builds mostly |
| Group (screen `group`) | 11 | 1 | 10 | sign-in 3 devices (iPhone) |
| Meetups (`meet_pick`, `meet_share`, `meet_clear`) | 11 | 5 | 6 | |
| Ski day recording (`dayrec_start`) | 12 | 6 | 6 | stopped: 7 devices (Android 3, iPhone 4) |
| Games started (`game_start`) | 10 (93 starts) | 2 | 8 | by game, in starts: school 35, snowball 29, fresh 14, descent 8, merge 7 |
| Food | not measured | | | no food event exists in `docs/GROWTH.md` (see proposal 3) |

New games (Yaniv, אליאס) shipped with Android 0.1.1303 and iPhone 1.3.0, so they have no baseline: zero is the "before".

## 6. Per version, main actions (Q9; non-web)
| Platform | Version | Devices | Map views | Run opens | Status or weather | Ski day starts | Game starts |
|---|---|---|---|---|---|---|---|
| Android | 0.1.533 | 11 | 11 | 57 | 15 | 3 | 28 |
| Android | 0.1.1213 | 7 | 0 | 0 | 0 | 2 | 0 |
| Android | 0.1.1141 | 4 | 0 | 0 | 0 | 1 | 0 |
| Android | 0.1.283 | 3 | 5 | 33 | 8 | 0 | 33 |
| iPhone | 1.1 | 14 | 17 | 22 | 49 | 2 | 16 |
| iPhone | 1.2.0 | 13 | 0 | 0 | 6 | 4 | 1 |
| iPhone | 0.1 | 10 | 24 | 30 | 60 | 0 | 15 |
| iPhone | 1.2.1 | 3 | 0 | 0 | 0 | 1 | 0 |

## Compare after the launch
Same view and the same window length, after the first post: devices by platform (table 1), "active on 2+ days", Israeli time zone devices, Android first opens with `utm_source` per group, and the "Launch" dashboard https://eu.posthog.com/project/291066/dashboard/1195488 for views and store clicks per group. Expected bias: the promo audience is Hebrew and Israeli, so `he` and `Asia/Jerusalem` should rise.

## Proposals for the manager (contract changes; I did not make them)
1. **Country:** `$geoip_country_name` is empty since 1.11.2026 (maybe the project IP setting changed; DevOps to check). Without it the dashboard tile "מדינות" and the Launch country tile show nothing. If the privacy stance is to drop IP, a coarse `country` field from the page or app language and time zone would need the architect and Pini.
2. **Redesigned apps send fewer screen and feature events:** no `map` screen, `run_open`, `status_view` or `map_view`, although the contract in `docs/GROWTH.md` lists them. Either the redesign replaced them (then the contract should name the new events) or it lost them. Ask the Android and iPhone owners before the launch, or the after-launch picture of the map, run card and lift status will look like a drop.
3. **Food and group-ski features have no events** (food map, ski recording share, game results). Add them only through the contract (architect and Pini).
4. **Referrer on `/app`:** the page beacon has no `$referrer`, so the referrer split in the plan cannot exist; `link_source` is the per-group view. Adding a coarse referrer would be a contract change.
5. **Internal marker on the trip** (already in the 3.12 readout, recommendation 3).

## Query ids (all on `real_events`, window above; HogQL)
- Q1: devices, events, opens by `platform`: `SELECT platform, uniq(distinct_id), count(), countIf(event='app_open') FROM real_events WHERE timestamp >= '2026-11-09' AND timestamp < '2026-12-09 15:00' GROUP BY platform`
- Q2: new vs returning: `w` = per device min timestamp in window and distinct active days (`uniq(toDate(timestamp))`), joined to `f` = per device first timestamp in all of `real_events`.
- Q3: `uniq(distinct_id)` by `lang`. Q4: by `country`. Q5: last `$timezone` per device from `events`, devices restricted to those in `real_events`.
- Q6: by `platform, app_version` with `max(timestamp)`. Q7: `event='screen_view'` by `screen`. Q8: by `event`, device counts per platform. Q9: per version counts of `screen='map'`, `run_open`, `status_view` and `weather_view`, `dayrec_start`, `game_start`. Q10: `game_start` by `game`.
- Dashboard tiles used: "מכשירים פעילים", "מכשירים חדשים", "חוזרים" on the real users dashboard agree with Q1 and Q2 (79 devices on 8.12 before today's web visits).
