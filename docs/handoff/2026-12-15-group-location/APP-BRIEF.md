# Group live location: app builders (Android and iPhone), 16.12.2026

Pini approved the canvas (page `grp`, version 28) and the six policy sentences on 15.12.2026 ("approved, open the builders"). The server part is on `main` (`d54bc4f0`), **not applied to the live project**. The apps are built now and ship in one store version each by about 1.1.2027 (Pini submits). Read first: `CLAUDE.md`, `docs/STATUS.md` (rows), `app/android/CLAUDE.md` or `app/ios/CLAUDE.md`.

## The spec (read these, do not re-derive)

- `docs/ARCHITECTURE.md` **M-15** (the simple version; wins) and **M-14** where M-15 is silent: sections "Both apps", "Privacy and stores", no-go lines.
- `design/handoff/2026-12-15-group-location/README.md`: the design in short, accessibility, all `app.loc_*` strings (he, en, ru, ka; ru and ka are for the content check), the open items. Boards `GL00` to `GL19` on the canvas page `grp` (https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2).
- `server/CONTRACT.md` section "Live location": the actions, the read query, the rows, the errors.
- `tools/fixtures/live-share.json` (rules `tools/liveshare/rules.js`, words in `tools/fixtures/README.md`, "Live location"): `points`, `states` and `share_states` are yours to prove on each app's own code. **An app never decides who sees whom: it draws what the server returned.**
- Pini's rule (CLAUDE.md): no explanatory lines when the UI is good; native Hebrew, short; the design is the canvas, do not improve on it. Anything the canvas does not show: do the smaller thing and list it in the report.

## No-go lines (the feature does not ship if any is broken; each needs a test or a grep check)

1. On by default, a pre-checked box, or a yes hidden inside the join form. The card is its own sheet; "not now" keeps the person in the group.
2. Anyone but the person switching their sharing on.
3. Any sending while the app is in the background or the screen is off. The sender runs only while a map screen **with the pill on screen** is in the foreground.
4. History, heading, speed or altitude in what is sent. Send the point rounded on the phone (4 decimals) and the accuracy rounded up to 10 m, nothing else.
5. A point outside the Gudauri box (the server rejects it too; the phone does not send, and shows the one line).
6. Location, coordinates or group ids in PostHog, Sentry, logs or breadcrumbs. Allowed events only: `loc_share_start {groups_count}` and `loc_share_stop {reason}` (rows in `docs/GROWTH.md`).
7. Consent carried to the next trip: when `consent_until` has passed the card is shown again.
8. With sharing off, "where am I" stays on the phone: **a unit test pins that no network call is made with sharing off.**

## Ownership (the A-W5 / I-W3 precedent)

- **Android owns the shared files** and pushes them first, in its first commit: the `app.loc_*` strings in `i18n/strings.json` (all 52; the error codes of the Live location section move into the errors table with their messages; run `python3 i18n/check.py`; never run a generator with `i18n/strings.json` as the output file, an earlier mistake), the people-marks fixture `tools/fixtures/people-marks.json` with a reference rule under `tools/` (stack, count circle, names when they do not collide, me on top, slide aside, stale at 60 s, gone at 10 minutes; the same shape as `food-clusters.json`; designer's note 3), and `docs/PARITY.md` rows for every capability (same commit as the code).
- **iPhone does not edit those files**; it merges the Android shared commit (`claude/group-location-android`) into its branch before its first strings use and tells the manager if it needs another key.
- Each app builds the same behaviour: same states, same words, same timings (300 ms move, 150 ms fade for reduced motion, stale 60 s, gone 10 minutes, poll every 15 s while the map with the pill is visible, send every 15 s when moved more than 20 m else every 60 s, balanced accuracy, no send when accuracy is worse than 200 m).

## What each app builds (all of the canvas boards GL1 to GL16)

1. The card (`GL4`) after creating or joining a group; a "not now" box in the group sheet and a line in the menu tile; the card again when consent ended.
2. The sender (separate small component, one location source shared with "where am I", rounding on the phone), the always-visible pill with pause and resume, the one-time "{name} joined the group" line, the states of `GL13` (trip over, no permission, no signal, outside the area, left or removed).
3. Member circles with first names on the live model and on the picture fallback, the mark rule (stack, count, names), stale and gone, the edge chip for a member off screen (decision 109 rule), the list by distance with the place line from `site/data/places.json`, the person card (`שנינו על המפה`, `מפגש כאן` using the existing meetup flow, the three dots).
4. The group page when I am on the map (`GL12`), block and report (`GL14`, `GL15`: block is server-enforced `live_block`; report opens an email to the support address with the name, the group and the reason, never a position), the invite hint line (`app.loc_invite_hint`) where an invite is shared, large text (`GL16`), TalkBack and VoiceOver as the README lists.
5. Permission: the existing when-in-use permission only. **No "always", no new Android permission, no foreground service.** iPhone: `NSLocationWhenInUseUsageDescription` gains a mention of sharing; **propose the wording in he, en, ru and ka in the report and do not merge it before Pini approves it** (the current text is English only).
6. Tests: the fixture cases on each app's own code, the rules above, the no-network-with-sharing-off test, and one QA scene per main state for the screenshots (card, pill, members on the mountain, stale, paused, trip over). `android` and `iOS` runs green before any merge request.

## Order and limits

- Branch only (`claude/group-location-android`, `claude/group-location-ios`); the manager merges after green runs and the design reviewer. Nothing goes to Apple, TestFlight or Google Play from a builder.
- **Nothing is applied to the live server by anyone but the manager, on Pini's word.** Until then the apps are tested against the fixture, a stand-in and the server CI; if a real call is needed, stop and ask the manager.
- Not in scope: the site, background sharing, per-group colours beyond two, the privacy policy text (a separate session), store labels (Pini at submission).
- Report to the manager at the end only, at most 12 lines: what is built, what is not (honest), the runs, the wording for the iPhone permission, anything the canvas did not show, the frame cost if measured.
