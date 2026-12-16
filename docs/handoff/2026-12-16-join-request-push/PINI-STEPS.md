# Pini's manual steps for push (17.12.2026)

Source of truth for the names the server and CI expect. Pini does every step himself; nothing here is a secret to paste into chat or into the repo.
Architect conditions: `docs/ARCHITECTURE.md` M-16. Server builder: branch `claude/push-server`.

## Apple (APNs key)

1. https://developer.apple.com/account, Certificates, Identifiers & Profiles, Keys, `+`.
2. Name `Gudi push`, tick `Apple Push Notifications service (APNs)`, Continue, Register.
3. Download the `.p8` file (Apple allows the download once). Write down the Key ID (10 characters).
4. Nothing else on Apple's side: the App ID `io.github.pini236.skiapp` already has Push Notifications (`docs/APPLE.md`), the Team ID is `ZX5CTJ88UA`. DevOps checks that the provisioning profile carries it.

## Firebase (Android)

1. https://console.firebase.google.com, Add project `Gudi`. Google Analytics: off.
2. Add an Android app twice: `io.github.pini236.skiapp` (store) and `io.github.pini236.skiapp.test` (preview). Skip the SHA step for now.
3. Download `google-services.json` once, after both apps are added (it then holds both).
4. Project settings, Cloud Messaging: `Firebase Cloud Messaging API (V1)` must read Enabled.
5. Project settings, Service accounts, Generate new private key: a JSON file (a secret).

## Where each value goes

| Value | Where | Name |
|---|---|---|
| Contents of the `.p8` file (all lines, with BEGIN and END) | Supabase, project `ski-app`, Edge Functions, Secrets | `APNS_KEY_P8` |
| The Key ID | same | `APNS_KEY_ID` |
| `ZX5CTJ88UA` | same | `APNS_TEAM_ID` |
| `io.github.pini236.skiapp` | same | `APNS_TOPIC` |
| Contents of the service account JSON | same | `FCM_SERVICE_ACCOUNT_JSON` |
| `google-services.json` as base64 (`base64 -i google-services.json | pbcopy` on the Mac) | GitHub, repo, Settings, Secrets and variables, Actions | `GOOGLE_SERVICES_JSON_B64` |

The two non-secret Supabase values (`APNS_TEAM_ID`, `APNS_TOPIC`) can be set by the manager at the live apply, on Pini's word.

## After the first builds exist

Restrict the API key of the Firebase project in Google Cloud Console (APIs & Services, Credentials) to the two package names and their signing fingerprints. The manager supplies the exact fingerprints once the store and preview builds exist.

## What stays with Pini

- The secrets above (the manager never sees a value).
- The word to apply the migration and deploy `api` on the live Supabase project.
- The approval of the policy sentence (four languages) and the store labels: Apple App Privacy `Identifiers, Device ID, linked, App Functionality, not tracking`; Google Play Data safety `Device or other IDs, collected, App functionality, optional, not shared, deletable`.
- Submitting to the stores.
