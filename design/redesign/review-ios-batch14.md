# Design review: iPhone batch 14 (I11a, the shell is the only app)

Reviewer: design reviewer session, 2.12.2026. Read only, no code changed.
Run 46811240133 (main `f3e732fd`, 75 shots); looked at the shell dock and the people shots.

## Verdict: GO

- **Must-not-lose list, all present:** Sign in with Apple (black "Continue with Apple" in `people-signin-he`, "Save with Apple" in `people-me-guest-he`) with Google under it; the meetup delete icon (trash next to the bell on the second meetup, `people-meetups-he`); the join link screen (`people-join-he`: group, dates, members, name field, "I'm already in the group"); invite code and WhatsApp share (`people-invite-he`); account page with sign-out and delete account (`people-me-account-he`).
- **Shell dock** (`shell-dock-he-day`): pill, Kobi tag, picture/live and location buttons, record, runs button with count, menu: as before.
- **Members and flights** (`people-members-he`, `people-flights-he`): the admin approve/decline card, member rows with flights, outbound/return flight cards: as before.

## Check (not blocking)

- In `people-meetups-he`, `people-members-he` and `people-flights-he` the area above the group sheet is plain cream, with no mountain behind it, while `people-gate-he` and `people-signin-he` show the mountain. If the group sheet sat over the mountain before I11a, a DEBUG-only path that drew the stage behind it may be gone; compare one pre-I11a shot. If it was always a full page in QA, nothing to do.
