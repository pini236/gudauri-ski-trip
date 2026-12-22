# Ski-day recordings upload: policy text and store forms draft (22.12.2026)

Docs only. Branch `claude/dayrec-policy`. Sonnet, medium effort. Nothing is deployed (the site is deployed by hand only, on Pini's word), nothing is submitted to any store.

Read first: `CLAUDE.md`, `docs/handoff/2026-12-22-dayrec-server/BRIEF.md`, the architect row "Ski-day recordings stored on the server" in `docs/ARCHITECTURE.md` (its "Store forms" part is the spec), `docs/PRIVACY.md`, `docs/PLAY.md`, `docs/APPLE.md`.

## 1. The policy (four languages: he, en, ru, ka)

`docs/PRIVACY.md`, the paragraph "Ski recording (app only)" and every line that says the recording or the location is stored only on the phone or not sent to us. After this change: after a recording ends, the day's precise route (the samples, the phone's result and the moments) is sent to our server and stored linked to the user's account or guest id, so we can analyse the data and check that the recording works properly (Pini's words). It is stored privately and only we can read it; kept until 31.5.2027 and then deleted; deleted earlier when the user deletes the recording or the account; not used for advertising and not shared except with our infrastructure provider (match the policy's existing processor lines). Days recorded before this version are not uploaded (the architect recommends it; Pini has not decided: flag it in your report). Rebuild `site/privacy.html` with `python3 tools/build-privacy.py` and keep the sync test green.

Hebrew is plain, native and short, in the voice of the existing policy. ru and ka are unread by a speaker: say so. **Pini approves the Hebrew before anything merges** (the policy changes only with his approval).

## 2. Store forms draft

`docs/handoff/2026-12-22-dayrec-server/STORE-FORMS.md`, text Pini or his agent can paste:

- Google Play **Data safety**: Location, precise, collected, not shared, purposes App functionality and Analytics, required; how users delete it (the app and account deletion).
- Google Play **location permission and foreground-service declaration** text in `docs/PLAY.md` (around line 263): replace the phone-only claims.
- **Apple App Privacy**: Precise Location, linked to the user, purposes App Functionality and Analytics, not used for tracking.
- App Store description, reviewer notes and Play description lines that say everything stays on the phone (`docs/APPLE.md` around lines 460, 681, 711; `docs/PLAY.md` around lines 351 and 374), with replacement lines in he, en, ru.
- A short list of what the architect's row says must change in the apps (permission strings), so Pini sees the whole set.

## Report

To the manager `session_01SJ69hvPgsv988fpVSzFq8z`, at most ten lines: branch head, what changed, open questions. Mark your STATUS row free when done.
