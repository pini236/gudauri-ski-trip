# Push setup: instructions for Pini's account agent (19.12.2026)

Pini's own agent holds the Apple, Firebase, Supabase dashboard and GitHub access. The manager session has no connection
to Apple, Firebase, Google Cloud or GitHub Actions secrets (the proxy refuses `actions/secrets`), and does not want to see
secret values. Companion to `PINI-STEPS.md` (same names, same values).

**Standing word (Pini, 19.12.2026): when the agent reports that the five Supabase secrets and the GitHub secret are in
place, the manager applies migration `20261216230000_push_tokens.sql` and deploys `api` from `main` (all seven files,
including `push.ts`) with no further approval.** Then the manager checks and reports. Nothing else goes live on this word.

## Instructions for the agent (paste as is)

```
TASK: Set up push notifications for the Gudi app (accounts and secrets only). Do exactly these steps, and report names and IDs only.

SECURITY RULES:
- Never paste a key, a .p8 file, a service-account JSON or google-services.json into any chat, message, file in a repo or commit. Put each value only where this document says.
- Keep the downloaded files (.p8, service-account JSON, google-services.json) in Pini's password manager as a backup. Do not delete any key, profile or file.
- Do not submit anything to App Store or Google Play. Do not deploy or change any Supabase function, table or migration. Change nothing else in any account.

PART A - Apple (developer.apple.com, Team ID ZX5CTJ88UA, App ID io.github.pini236.skiapp)
1. Certificates, Identifiers & Profiles > Keys > "+". Name: "Gudi push". Tick ONLY "Apple Push Notifications service (APNs)". Continue, Register.
2. Download the .p8 immediately (Apple allows it once). Write down the 10-character Key ID.
3. Identifiers > the App ID above: confirm "Push Notifications" is enabled. Do not change anything else.
4. Profiles: open the App Store distribution profile for this App ID and confirm it lists Push Notifications. If it does, change nothing. If it does not, STOP and tell Pini before regenerating anything (it would replace the profile used by TestFlight builds).

PART B - Firebase (console.firebase.google.com)
1. Add project "Gudi". Google Analytics: OFF.
2. Add an Android app twice: package io.github.pini236.skiapp (store) and package io.github.pini236.skiapp.test (preview). Skip the SHA step and the SDK steps.
3. After both apps exist, download google-services.json once (it holds both).
4. Project settings > Cloud Messaging: "Firebase Cloud Messaging API (V1)" must be Enabled. If not, enable it.
5. Project settings > Service accounts > Generate new private key (JSON file).

PART C - Put the values in place (only these places)
Supabase project "ski-app" (id vanuhuzuhnljvcoihvys) > Edge Functions > Secrets. Create exactly these five secrets:
- APNS_KEY_P8 = the whole .p8 file, including the BEGIN and END lines
- APNS_KEY_ID = the 10-character Key ID
- APNS_TEAM_ID = ZX5CTJ88UA
- APNS_TOPIC = io.github.pini236.skiapp
- FCM_SERVICE_ACCOUNT_JSON = the whole service-account JSON
GitHub repo pini236/gudauri-ski-trip > Settings > Secrets and variables > Actions > New repository secret:
- GOOGLE_SERVICES_JSON_B64 = google-services.json encoded as base64 on ONE line (Linux: base64 -w0 google-services.json ; Mac: base64 -i google-services.json | tr -d '\n')

PART D - Report to Pini, in Hebrew, short, names and IDs only (never values)
1. The APNs Key ID.
2. Whether the App Store profile already lists Push Notifications (yes or no).
3. The Firebase project ID.
4. That the five Supabase secret names and the GitHub secret name now exist (you may list the names).
5. Anything that did not match this document. If something does not match, stop and report. Do not guess.
```

## What the manager does after the report (in order)

1. Live apply, read-only checks first: `list_migrations` (live has `live_share`, not `push_tokens`), then the migration, then set its
   history version to `20261216230000` (see `server/README.md`, "Push to group admins", step 1). Check:
   `select private.limits() ->> 'push_tokens_per_user'` is `10`; `select count(*) from public.push_tokens` is `0`.
2. Deploy `api` from `main` with all seven files (`deno.json`, `index.ts`, `actions.ts`, `push.ts`, `weather.ts`,
   `mta_status.ts`, `trail_keys.ts`), compare the deployed files to the repo by hash, check `/api/weather` and `/api/status`
   answer 200, run the Supabase security advisors. Rollback: `api` from `d54bc4f0` plus the drop list in `server/README.md`.
3. Merge `claude/push-ios` only after the Apple key exists and the profile check says Push is present; then TestFlight on the
   standing permission (decision 112) and an Android preview build with `GOOGLE_SERVICES_JSON_B64`. A real notification test needs
   one of Pini's phones and a join request on one of his groups.
4. Later, after the builds exist: the signing fingerprints for restricting the Firebase API key in Google Cloud (given to the agent).
5. Still Pini's: the Apple and Google store labels, the store submissions, the final look at the iPhone permission wording.
