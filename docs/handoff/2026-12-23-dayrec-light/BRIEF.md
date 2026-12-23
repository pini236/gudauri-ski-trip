# Ski-day recordings, light version: one small summary row per day (23.12.2026)

Pini decided on 23.12.2026: **the light design, with the run and lift sequence.** This replaces the built file upload (private bucket, signed URLs, three files per day). Nothing of the light design is built yet; the file upload is merged but OFF and nothing is stored anywhere.

## Why, in Pini's words (read this before building)

He wants to be able to open a user's recording, especially the first recordings people make, and **check that everything worked as it should**: did the recording run properly, did the analysis work, did the descent finish or break, did the day close. He does **not** need the exact place and does **not** need to know who the user is. Roughly right is fine. So the summary is built around "did it work", not around the route. The architect's verdict that fixes the limits is in `docs/ARCHITECTURE.md`, follow-up 6 (go with conditions). It wins over this brief.

## The hard rule (unchanged, Pini: "the most sensitive and important feature in the app")

The upload never affects the recording in any way. No edit to the recorder (Android `dayrec/DayRecService.kt`, `DayLog.kt`, `DayEngine.kt`, `DayAnalysis.kt`, `DayRec.kt`, `IdleWatch.kt`, `MotionMeter.kt`, `ImpactBuffer.kt`; iPhone `Gudi/DayRec/DayRecorder.swift` and its engine). The summary is built only from what the recorder and the analysis already wrote (the result JSON and the stop reason in the day file). **No new measurement in the recorder**: if a field below needs one, leave the field out and tell the manager. Never read a day file while a recording is active. The existing recording tests and QA pass unchanged.

## What replaces what

- Table `public.dayrec_days(rec_id uuid pk, user_id uuid references auth.users on delete cascade, day date, platform, app_version, summary jsonb, created_at)`, row security on, no client policy (service role reads), summary at most 16 KB.
- One action `dayrec_day_put` (upsert by `rec_id`, server-side allow-list check, `bad_shape` otherwise), plus `dayrec_day_delete(rec_id)` and the existing delete-all. Same caps as before: 6 per user per day, 60 per season, global 500 per day. Gone: Storage bucket, signed URLs, `dayrec_uploads`, the trash queue and trigger, the hourly quota job, the sweep of unfinished uploads.
- `dayrec_config` answers `{"upload": false, "summary": <flag>}`. **`upload` is false forever**, so builds that carry the old uploader never send anything. New builds read `summary` (flag default OFF, the manager turns it on in a separate step on Pini's word). `dayrec_upload_begin`, `_done` and the old `dayrec_delete` stay as no-ops answering `off` (old builds must not see an error).
- A new migration, one file, first asserts that the bucket has 0 objects and `dayrec_uploads` has 0 rows (raise if not), then drops the bucket, the table, the trash queue and trigger, unschedules `dayrec-quota-hourly`, repoints the retention job (31.5.2027) at `dayrec_days`. The daily keepalive sweep loses its recording part. Account delete, `merge_guest` and the 30-day groupless-guest cleanup (guests with a row are exempt until the retention date) move to the new table.

## The summary, draft allow-list v1 (the architect is checking it; the server builder keeps it in ONE file so a change is cheap)

```
{ "v": 1,
  "health": { "end": "user|idle|outside|crash_recovery|full|auto|unknown",   // how the recording ended (the existing stop reason)
              "rec_s": int, "points": int, "coverage": 0..1 (2 decimals),
              "gaps": {"n": int, "total_s": int, "max_s": int},
              "baro": bool, "analysis": "ok" | <code from a fixed list>, "mode": "day|..." },
  "totals": { "descents": int, "lifts": int, "ski_dist_m": int, "drop_m": int, "ski_s": int, "lift_s": int,
              "lift_rise_m": int, "max_kmh": int|null, "falls": int,
              "stops": {"rest": int, "queue": int, "long": int},
              "offpiste": {"n": int, "drop_m": int, "dist_m": int} },
  "seq": [ {"k": "lift|run|rest|queue|long|walk|ascent|drive", "n": ["<our key>", ...], "s": int, "cut": true?}, ... ] }   // at most 200 items
```

- `seq` is the order of what the person did: a lift (key of our lift), a run (one item per leg of a descent, the keys of the runs it passed, empty `n` when off-piste or unmatched), a break (`rest`), a queue, and so on. **Seconds only, no clock times.** Keys are our own keys from `site/data` (lowercase ascii, digits and hyphens, at most 40 characters), never free text.
- `cut: true` marks an item interrupted by a recording gap, or an item that reaches the end of a recording that did not end by the user. This is what answers "did he finish the descent". The shared reference rule decides exactly when it is set.
- **Never in the summary:** coordinates (`lat`, `lon`, `max_at`, fall and stop positions), any timestamp or clock time (`t0`, `t1`, `start`, `end`), device model, OS version, user text, the moments text, names of people. The day is one `date` in the row, not in the summary. A summary with any other key is refused with `bad_shape`.
- The `dayrec_upload` event keeps `result`, `attempts`, `ms`, `reason`, platform and version, and **drops `kb`** (architect). No location, run name or time of day in any event or Sentry error.

## Order of work

1. **Server builder (first):** within the first hour push to `claude/dayrec-light-server` the `server/CONTRACT.md` section (shapes, error codes `off`, `bad_shape`, `rate`, the exact allow-list) and the `docs/GROWTH.md` rows, and tell the manager. Then the migration, the actions, the tests (flag off answers `off` and writes nothing; every cap; idempotent re-send; any extra key or coordinate or timestamp is `bad_shape`; row over 16 KB is `bad_shape`; anon and authenticated users cannot read the table; delete, account delete and guest merge; the migration refuses to run when a row or object exists). Fixture `tools/fixtures/dayrec-day.json`: valid and invalid summaries, with a reference check under `tools/` (same pattern as `live-share.json`). **No action on the live project**, local and CI only.
2. **App builders (after the contract is on the server branch):** Android `claude/dayrec-light-android` (owns the shared files: strings, PARITY rows, and the mapping fixture `tools/fixtures/dayrec-summary.json` with its reference rule `tools/dayrec/summary.py`: result JSON in, summary out, so both platforms produce the same summary from the same result), iPhone `claude/dayrec-light-ios` (merges the Android shared commit). Reuse the existing worker, identity creation, config read and sent-mark code from the merged uploader; replace the gzip and signed-URL path with one `dayrec_day_put` call; delete the dead file-upload code. Only a finished day (analysis file exists, or the cut file finished by `finishCut`) is summarized, never while a recording is active, never a day recorded before this version. A re-analysis must not produce a second row (`rec_id` upsert). Tests: the mapping fixture, the four recording tests from `docs/handoff/2026-12-22-dayrec-server/BRIEF.md`, the unchanged recording QA.
3. **Policy builder (now, docs only):** rewrite the dayrec paragraph of `docs/PRIVACY.md` (he, en, ru, ka), the store forms draft and the Play and Apple texts in `docs/handoff/2026-12-22-dayrec-server/STORE-FORMS.md`, `docs/PLAY.md`, `docs/APPLE.md`. The merged text says the day's precise route is sent: that is no longer true and must not ship. Facts to state: after a recording ends, a summary is sent (how the recording went, totals for the day, and the order of the lifts and runs with how long each took; no coordinates and no clock times), linked to a random identifier the app creates (no name, no email), stored privately, readable only by us, kept until 31.5.2027, deleted with the account or on request. Architect: Google Data safety **Location, precise**, collected, not shared; Apple App Privacy **Coarse Location, linked**, not tracking. The Hebrew goes to Pini before anything merges. `/privacy` is NOT deployed and must not be before this text is merged.

## Viewing (the manager, not a builder)

Service role only, no admin page, no key in any page. On Pini's request the manager reads the days with SQL and gives him a plain Hebrew list per recording: platform and version, how it ended, length, gaps, whether the analysis worked, counts, the order of lifts and runs, and a flag on anything that looks wrong (ended not by the user, big gaps, analysis failed, no descents, a cut descent). Private, never published, no copy in the repo.

## Not in scope

The card line wording (store-submission gate, Pini approves; he prefers a line that says `הנתונים`), the live apply (migration, `api` deploy, the switch: each on Pini's word), old recordings on phones (never uploaded), new recorder measurements such as the location permission level or battery optimization at start (ROADMAP).

Report to the manager `session_01SJ69hvPgsv988fpVSzFq8z` in at most ten lines: branch head, CI result, what the fixtures cover, where you were unsure. Sonnet, medium effort. Nothing goes to Google Play or TestFlight from a builder; nothing is tried on a phone or device: say so.
