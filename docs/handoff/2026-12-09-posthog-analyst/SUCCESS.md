# What success means for the promo launch (installs and usage)

Written 9.12.2026 by the PostHog analyst for the first post on 10.12.2026. Baseline numbers are from `BASELINE.md` (same folder; view `real_events`, 9.11 to 9.12). Everything marked **assumption** is a planning guess to be replaced by the first 24 hours of real data. There are no outside benchmarks here.

## 1. What counts, per platform
| Term | Android | iPhone | Web |
|---|---|---|---|
| **Link view** | `app_link_view` with `link_source=<group>` | same | same |
| **Store click** | `app_download` (`trigger` = `redirect` on a phone, `badge` on a tap) | same, `store=appstore` | same |
| **Install (counted)** | `app_open` with `first_open=true`, `source=store`, `utm_source=<group>` (installed and opened) | **not in PostHog.** Only App Store Connect units per campaign (needs the `pt` token) | not an install |
| **Install proxy** | none needed | new iPhone devices per day (first event ever in `real_events`), total only, no group | |
| **Activated** | the same device has at least one core event within 24 h of its first event | same | |
| **Retained** | `app_open` on a second calendar day (UTC) | same | |

Core events that exist in the redesigned builds (seen in the last 30 days): Android `run_fly_start`, `dayrec_start`, `meet_pick`, `meet_share`, `run_share`, `lift_open`, `video_play`, plus `game_start` from 0.1.1303; iPhone `run_fly_start`, `dayrec_start`, `game_start`, `weather_view`, `story_share`. Not used because the new builds do not send them: `map_view`, `run_open`, `status_view`.

What each cannot show:
- A store click is not an install. An install that is never opened is invisible (Play Console only).
- A reinstall or a second device counts as a new device. A person is never counted, only a device.
- Group events (`group_join`, `sign_in`) are near zero in the new builds (3 iPhone sign-ins in 30 days), so "joined a group" is not a success measure yet.
- No session data: activation is "did a core event", not time spent.

**Baseline activation (new app devices, 9.11 to 9.12, from `real_events`):**
| | New devices | Core event within 24 h | Opened on 2+ days |
|---|---|---|---|
| Android | 26 | 15 (58%) | 3 (12%) |
| iPhone | 38 | 24 (63%) | 5 (13%) |
| Total | 64 | 39 (61%) | 8 (13%) |

Caveat: these include old builds and the testers' friends, so they are a rough anchor, not a target.

## 2. Realistic ranges for one group of 1,800 members
Model (all **assumptions**): link views in 14 days = 2%, 5% or 10% of members (low, mid, high); 85% of views are on a phone and redirect at once (the rest are desktop and WhatsApp Web); phones split 41% Android and 59% iPhone (the baseline device mix); click to first open (Android measured, iPhone estimated) is 40%, 55%, 70%; 70% of all views come within 24 h and 90% within 72 h; installs follow views the same way.

| 1,800-member group | 24 h | 72 h | 14 days |
|---|---|---|---|
| Link views (low / mid / high) | 25 / 63 / 126 | 32 / 81 / 162 | 36 / 90 / 180 |
| Installs, both platforms (iPhone estimated) | 8 / 29 / 75 | 11 / 38 / 96 | 12 / 42 / 107 |
| of which Android first opens (measured) | 3 / 12 / 31 | 4 / 16 / 40 | 5 / 17 / 44 |
| Activated (61% of installs) | 5 / 18 / 46 | 7 / 23 / 59 | 7 / 26 / 65 |
| Back on a second day (about 13%) | | 1 / 3 / 8 | 1 / 5 / 14 |

For other group sizes scale by members ÷ 1,800 (views per member is the part that varies most between groups). Meaning against the baseline of 94 devices in 30 days: the mid case for this one group adds about 42 devices, so roughly 45% on top of a month of existing usage. Several groups on the same day add up, but their overlap is unknown (assumption: some people sit in several groups).

## 3. Read first at 24 h, and decision rules
| # | Number (Launch dashboard https://eu.posthog.com/project/291066/dashboard/1195488) | Meaning |
|---|---|---|
| 1 | Link views per group ÷ group size | Reach of the message. About 2% to 10% is the planning range; under 1% means the post was not seen (timing, no preview, buried) |
| 2 | Store clicks ÷ link views | Not a message signal: phones redirect at once, so clicks follow phone views. Expect high (assumption: about 85%). Low means mostly desktop and WhatsApp Web views, or the page script did not run |
| 3 | Android first opens ÷ Android store clicks | The store-page signal. Under about 30% (assumption) after 24 h with enough clicks (30 or more) points at the store page, the install, or the first open, not the message |
| 4 | Activated share of new devices (baseline 61%) | First-run experience. Far below baseline means people open and leave |
| 5 | Sentry crashes and new iPhone devices per day | Safety check, first 48 h |
| 6 (72 h) | Second-day opens (baseline 13%) | Whether they come back |

Rules (do not act on fewer than about 30 views or 15 clicks; the numbers are too small):
- Many views of one group, and the other groups quiet: the message or the group is the difference, compare the posts.
- Views per member low everywhere: the post, preview image or timing. Check the share preview first.
- Clicks high and Android first opens low: the Play listing (the Play images date from 2.10), a slow first open, or an install that failed. Look at the Play Console funnel before changing anything.
- First opens fine and activation low: the first screen after install; read the new-build core events one by one.
- Activation fine and day-2 low: expected at first (baseline 13%); only a worry at 14 days.
- A sudden spike in new iPhone devices with no link views: someone shared the link elsewhere or the store listing was featured.

## 4. What we cannot measure, and what to do
| Gap | Mitigation (no contract change) |
|---|---|
| iPhone installs per group | App Store Connect, campaign per `ct` value, aggregated and a day late, and only after Pini sets the `pt` token. Until then use new iPhone devices per day against the baseline (about 1 a day) |
| Which group an iPhone device came from | Stagger the posts (different days or hours) so a spike can be tied to one group; keep a post log with times |
| Installs that are never opened | Play Console (installs and acquisition by `utm_source`) |
| Map, run card and lift status use in the new builds | They send no such events (see `BASELINE.md`, proposal 2). Judge usage by `run_fly_start`, `dayrec_start`, `meet_pick`, `game_start`; do not compare map or run-card counts with the old baseline |
| Country | Empty (see `BASELINE.md`); use the language and time zone, and the group's own known audience |
| People, not devices | Not possible by design (anonymous). Read every number as devices |

Proposals for the manager and the architect (not done by me): a coarse referrer on `/app`, an install source for iPhone (not possible without an ad id; the store tool is the only way), and group events in the new builds if "joined a group" should count as success.
