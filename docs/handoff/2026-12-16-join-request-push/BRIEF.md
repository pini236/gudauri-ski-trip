# Push notification to a group admin on a join request (brief, 16.12.2026)

Pini, 16.12.2026 (to the manager, direct): "Build the push notifications end to end; Firebase and Apple I will add tomorrow." Earlier the same day (via the data session): tell a group admin when a join request arrives, and measure whether the user allowed notifications. Everything must be built so that when Pini adds the Apple key and the Firebase project (17.12), it works without more code.

## What the code check found (manager, 16.12)

- Neither app has remote push. Only local meetup reminders exist: Android `meet/Reminders.kt` (asks `POST_NOTIFICATIONS`), iPhone `Meet/NotifAsk.swift` and `Meet/Reminders.swift`. No Firebase Cloud Messaging, no APNs token registration, no token table on the server.
- The Apple App ID already has the Push Notifications capability on (`docs/APPLE.md`); nothing else is set up.
- Join requests are rows in `public.join_requests` (`pending`, `approved`, `rejected`, `cancelled`), created in `server/supabase/functions/api/actions.ts` by `join_group` (line about 551, approval invites) and `request_reclaim` (line about 580). Admins are `group_members.role = 'admin'`. Admins see the requests only by opening the group page.
- Data session, 16.12: 6 join requests have waited on the group "Gudauri 2027" since 15:23 Israel time, all pending, and nobody can tell whether an admin saw them. PostHog events carry no user id.

## Proposal for the architect (rule 11: new external service, token on the server, privacy, two platforms)

1. **Delivery.** Android: FCM HTTP v1 (the only route). iPhone: recommended direct APNs from the edge function (token auth with the `.p8` key as a secret, no Firebase SDK in the iPhone app, no extra third-party SDK to declare); alternative FCM for both (one send path, but the Firebase iOS SDK and the APNs key uploaded to Firebase). The architect chooses. Free tier either way.
2. **Token table.** One row per device token: `user_id`, `platform`, `token`, `lang`, `updated_at`; written only by actions `register_push_token` and `unregister_push_token`, never readable by a client, deleted with the account and when the provider answers "invalid token". Server contract and tests first.
3. **Trigger.** After a pending join request is inserted (`join_group`, `request_reclaim`), the function sends to every admin of that group except the requester. Collapse: at most one push per group per 10 minutes, with a collapse key. The send step must never fail the join action.
4. **Payload privacy.** Recommended: no names and no group name in the visible text ("there is a new request to join your group", in the admin's language), only an opaque group id in the data to deep link. The architect decides whether even the id may travel.
5. **Tap.** Opens the app on the group's requests tab.
6. **Permission ask.** Only for an admin, at a moment of value (a group that requires approval, first time the admin opens the requests tab or after creating such a group; the canvas decides). Android 13+ runtime `POST_NOTIFICATIONS`, iPhone `requestAuthorization`. Never at first launch, never for a non-admin.
7. **Measurement.** One event `notif_permission {state: granted | denied | already | skipped}` per decision, no ids, contract row in `docs/GROWTH.md` before code. Nothing about the content of a request.
8. **Works without the keys.** With no secrets the send step does nothing and logs once; the apps build and run without `google-services.json` (the Firebase plugin applied only when the file exists, registration skipped without it); the iPhone build carries the Push entitlement only if the profile allows it (DevOps and Pini check the provisioning profile). When Pini adds the keys, no code change.
9. **Secrets.** Set by Pini in the Supabase function secrets (FCM service account JSON, APNs key, key id, team id, topic); never in the repo or the chat. Where `google-services.json` lives (repo or CI secret) is the architect's call.
10. **Policy and labels (Pini's gates).** A new sentence in the privacy policy (a push token is stored with the account only to notify admins and is deleted with it), Google Play Data safety and the Apple App Privacy label (Device ID, linked, App Functionality). Pini approves every policy text.
11. **Live and release.** Migration and function deploy only on Pini's word. Needs a new store version on both platforms; target the same versions as the group live location (submission about 1.1.2027), the iPhone build before 20.12 if possible.

## Questions for the architect

(a) Route for iPhone: APNs direct or FCM. (b) What may travel in the payload. (c) Token table and account deletion. (d) Trigger inside the action or a database trigger with `pg_net`. (e) Rate limit and collapse. (f) `google-services.json` in the repo or a CI secret. (g) Anything that makes the sentence in item 10 wrong or incomplete. Reply as a verdict in `docs/ARCHITECTURE.md` in the usual form, and tell the manager within about 30 minutes.

## Build plan after the verdict (the manager opens the sessions; branches only, the manager merges)

- **Design (rule 7):** canvas page `push`, small: the ask card for an admin, the notification text in he/en/ru/ka, a badge on the group tile for an admin with pending requests (works without push). Pini approves on the canvas.
- **Server (PS):** migration, two actions, send step with a fake provider in tests, `docs/GROWTH.md` row, contract section, fixture for the collapse rule. Nothing applied to the live project.
- **Android (PA) and iPhone (PI):** after the group live location builders merge (same group sheet files), after the canvas approval.
- **Policy text:** one sentence in four languages, Hebrew to Pini.
- **Pini's two manual actions (17.12):** an APNs key in Apple Developer and a Firebase project with the two apps; the manager writes short Hebrew steps once the route is chosen.
