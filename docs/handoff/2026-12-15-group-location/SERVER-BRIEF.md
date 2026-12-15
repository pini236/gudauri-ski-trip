# Group live location: server builder brief (15.12.2026)

You build the SERVER part only: migration, actions, contract, shared fixture, reference implementation and tests. Branch `claude/group-location-server`. Branch only: the manager merges after a green server CI and the architect's review of the real migration.

## Read first (on main)

1. `docs/ARCHITECTURE.md` section **M-15** (the simple version, final for the build) and **M-14** (everything M-15 does not change: area box, 5 s rate, rounding, reciprocity, block, 15 s polling, cost, tests list).
2. `docs/handoff/2026-12-15-group-location/BRIEF.md` (why, and the rules).
3. `server/CONTRACT.md`, `server/README.md`, `server/CLAUDE.md`, the existing migrations in `server/supabase/migrations/` and the `api` function in `server/supabase/functions/api/` (patterns for actions, limits in `private.limits()`, row rules like `trips` and `scores`).

## Deliverables

- One additive migration: `live_positions`, `live_shares` (`user_id`, `group_id`, `consented_at`, `consent_until`, `paused`; no `expires_at`, no `paused_by_join`), `live_blocks`, the visibility SQL function used by the row rule, rate trigger, area check, composite cascade from `group_members`, `pg_cron` cleanup (positions 10 minutes after the last send, shares after `consent_until`). Constants for the Gudauri box in the migration and repeated in the fixture.
- Actions in `api`: `live_share_consent`, `live_share_pause {group_id?, paused}`, `live_share_withdraw`, `live_block`, `live_unblock`, with the error codes of M-14 and M-15.
- `server/CONTRACT.md` updated in the same commit (additive only), including the read query and the Realtime rows.
- Shared fixture `tools/fixtures/live-share.json` with a reference implementation under `tools/` (who sees whom, paused, stale 60 s as "last seen", gone after 10 minutes, blocked, outside the box, rounding, consent end, joiner visible as a dot) and the fixture cases the apps will run.
- Server tests: every negative in M-14 section 1 "Tests" plus the M-15 changes; membership deletion removes the share in the same transaction.

## Hard limits

- **No action on the live Supabase project.** Do not apply the migration, deploy a function, or run any write SQL against the live project, even if Supabase tools are available to you. Local and CI only. The live migration happens only on Pini's word, run by the manager, after the architect reviews the actual migration.
- No change to the apps, the site, `i18n/`, or other server areas. No location, coordinates or group ids in any log, PostHog or Sentry event.
- Mark your STATUS row free when done and report to the manager session (`session_01SJ69hvPgsv988fpVSzFq8z`) in at most ten lines with the branch head, CI result and what the fixture covers.
