# Usage readout (3.12.2026)

Source: PostHog EU project 291066, view `real_events`, 2.10.2026 to 2.12.2026, anonymous aggregates only (SQL counts, no ids). **Sentry was not available in the session; the manager added it afterwards (last section).** Counts under 30 are small: no percentage conclusions.

## Summary
1. 107 distinct real users, 2,671 events: web 54, Android 29, iPhone 24.
2. Weekly active users stay small (about 6 to 12 per platform per week); no growth trend since the Android launch (23.10) or iPhone launch (6.11).
3. Returning: only 14 of 107 were active on 2+ days (web 3, Android 6, iPhone 5); 7 users span 7+ days. Small samples.
4. Language (users, not exclusive of country): en 71, he 43 (many with no country), ru 12, ka 1. Country known for about 40: Israel 16, United States 19 (likely Pini's friends or tests, not separable), others 3.
5. Most used: home (78 users), map (38), meet (27), about (25), games (22), group (19). Run card opened by 23 users (376 times, web heavy: 209).
6. Lift status viewed by 38 users (most popular feature after the run card); weather 20; games 11 users but 110 plays.
7. Day recording: 7 users started, 3 stopped (2 Android, 1 iPhone); too few to call a drop-off.
8. Group join 6 users, sign-in 9, group create 1: the social flow is barely used.
9. Version spread on Android is wide (0.1.283 and 0.1.533 are old and still the largest); iPhone is on 1.1 (13) and 0.1 (11).
10. Not answered: crash-free rate, Sentry issues, store downloads/ratings.

## Tables (period 2.10 to 2.12.2026, `real_events`)
| Platform | Users | 2+ active days | Run card | Day rec start/stop | Group join | Sign-in |
|---|---|---|---|---|---|---|
| web | 54 | 3 | 6 | 0/0 | 3 | 5 |
| Android | 29 | 6 | 10 | 5/2 | 2 | 3 |
| iPhone | 24 | 5 | 7 | 2/1 | 1 | 1 |

Weekly users (last 3 weeks, 15.11 to 29.11): Android 3, 6, 7; iPhone 9, 6, 6; web 3, 0, 10.
Top events by users: status_view 38, run_open 23, weather_view 20, lift_open 15, meet_pick 15, map_view 13, theme_set 12, lang_set 12, game_start 11.

## Data quality
- Pini and friends are probably a large share; the view excludes `is_internal` and pre-launch testers but I could not separate friends from strangers.
- Manager check (3.12.2026): the headline counts reproduce (web 54, Android 29, iPhone 24 users; 1,094 + 890 + 687 = 2,671 events). The earliest web event in the view is 2.10.2026, so there is no September data (the line that said so was wrong). A US cluster looks like crawlers or tests (11 + 8 users).
- About 57 en and 22 he users have no country: country is unreliable.
- Never seen in the data: `story_view` once, `video_play` once, `app_download` twice; check the contract in `docs/GROWTH.md` for events that never arrive (not done here).
- Android `first_open` column exists but I did not break out D1/D7: the sample is too small.

## Recommendations (ranked)
1. Connect Sentry read access to a session and redo question 5 before submission (small).
2. Read store numbers from Play Console (Statistics: installs, active devices, crash rate in Android vitals) and App Store Connect (App Analytics: units, retention): needed to compare with 107 users (small, Pini).
3. Add a clear "test user" marker for Pini's friends' phones on the trip, so the trip numbers are separable (small).
4. On the trip measure: day recording start to stop to share, and lift-status views per day, without coordinates (small).
5. Fix the dayrec drop-off investigation only after the trip data; today 7 starts is too small (none).
6. Retire old Android versions (0.1.283, 0.1.533) via a minimum version nudge if they still have most events (medium).
7. Group/meetup entry needs better discovery (already in STATUS items 25 and 26) (medium).

## Open questions for Pini
- Which of the US users are your friends or tests?
- Can a session get a Sentry token (org `piniz`, read scope) so crash data can be added?

## Sentry (added by the manager, 3.12.2026, after Pini re-signed in; read only)
- Org `piniz`, window 90 days, unresolved issues. **gudi-ios: 0 issues. gudi-web: 0 issues.** **gudi-android: 5 issues, 1 to 3 events each, none from a store build:** `GUDI-ANDROID-C` (a CI "qa check", test noise), `-A`, `-B`, `-9` (ANRs; `-9` checked: environment `qa`, release `0.1-spike`, an x86 emulator, sideloaded, US), `-8` (a `coerceIn` exception, 23.11, 1 event, not checked).
- Store releases `0.1.1141` and `0.1.1213` show 0 new issues. No release has session data (`firstEvent` empty), so **no crash-free percentage can be computed**; the honest statement is "no crash events from store builds", not "100% crash-free".
- Caveats: iPhone crash reporting only starts with 1.2.0 (not public yet), so 0 on iPhone means nothing yet; with about 29 Android users a clean Sentry is weak evidence. Open: ANR `-A`, `-B` (24.11, `art::DumpNativeStack`) were not classified; `-8` should be looked at once.
