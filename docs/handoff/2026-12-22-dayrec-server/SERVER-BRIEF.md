# Ski-day recordings upload: server builder brief (22.12.2026)

You build the SERVER part only. Branch `claude/dayrec-server`. Branch only: the manager merges after a green `server` CI, and the live apply happens only on Pini's word after the architect re-reads the real migration. Model: Sonnet, medium effort.

## Read first (on main)

1. `docs/ARCHITECTURE.md`, the row **"Ski-day recordings stored on the server"**. It is the final spec: private bucket `dayrec`, table `public.dayrec_uploads`, actions `dayrec_upload_begin`, `dayrec_upload_done`, `dayrec_delete`, limits in `private.limits()` (4 MB gzipped per recording, 6 recordings per user per day, 60 per season), the kill-switch flag `dayrec_upload`, retention to 31.5.2027, deletion, account delete, `merge_guest`, events, store forms. Where this brief and that row differ, the row wins.
2. `docs/handoff/2026-12-22-dayrec-server/BRIEF.md` (why, the hard rule that the upload never touches the recording, the PostHog events, how Pini views a day).
3. `server/CONTRACT.md`, `server/README.md`, `server/CLAUDE.md`, and the patterns in `server/supabase/migrations/20261215120000_live_share.sql`, `20261216230000_push_tokens.sql` and `server/supabase/functions/api/`.

## Order of work (the app builders wait for the contract)

1. **First, within the first hour:** push to the branch the `server/CONTRACT.md` section for the three actions (request and response shapes, error codes including `off`, `too_big`, `rate`, what the signed URLs are, idempotent re-send of a `rec_id`) and the `docs/GROWTH.md` rows for `dayrec_upload` (properties and `result` values exactly as in the architect row; no location, speed, run name or time of day; `off` at most once a day). The GROWTH table is in Hebrew: match its style. Then message the manager (`session_01SJ69hvPgsv988fpVSzFq8z`, at most ten lines, branch head included) so the Android and iPhone builders can open. Additive only.
2. **Shared fixture** `tools/fixtures/dayrec-upload.json` with a reference rule under `tools/` (same pattern as `live-share.json`): the app-side decision for one finished day file. Inputs: the day is finished or not (a recording is active), recorded before this version or not, gzipped size, network (wifi, mobile, none), flag state (on, off, unreadable), attempts so far, already sent. Outputs: `upload`, `wait_wifi` (over 1.5 MB gzipped on mobile), `wait_conn`, `skip_old` (a day recorded before this version is never uploaded), `skip_active`, `skip_off`, `done`. The apps run these cases in their own tests.
3. **Migration** (one additive file): the private bucket with no client storage policy at all, the table with row security on and no client policy, the limits and the flag in `private.limits()` (**flag default OFF**: the manager turns it on in a separate step on Pini's word), the retention job (31.5.2027 as a constant) that removes rows and objects.
4. **Actions** in `api` under the caller's identity: `dayrec_upload_begin` (checks flag, size, rate; writes the row; returns one short-expiry signed upload URL per file), `dayrec_upload_done`, `dayrec_delete`. Re-sending a `rec_id` overwrites. Account deletion must also remove the Storage objects (a cascade alone leaves them); `merge_guest` moves the rows and the object paths.
5. **Tests** (Deno and pgTAP): flag off answers `off` and writes nothing; every cap; idempotent re-send; over the cap returns `too_big` and keeps nothing partial; anon and authenticated users cannot read or write the table or the bucket directly; `dayrec_delete` and account delete leave no row and no object; guest merge moves them; signed URLs expire fast. Fixture cases run on the reference rule.

## Hard limits

- **No action on the live Supabase project.** Do not apply the migration, deploy a function, or run write SQL against the live project, even if Supabase tools are available to you. Local and CI only.
- No change to the apps, the site, `i18n/`, or other server areas. You never touch recorder code (it is not in your area anyway).
- No location, coordinates, file content or user ids in any log line, PostHog or Sentry event.
- The wording of any text shown to users is not part of this task.
- Any doubt about a limit or a rule in the architect row: stop and ask the manager.
- When done: mark your STATUS row free and report to the manager in at most ten lines (branch head, CI result, what the fixture covers).
