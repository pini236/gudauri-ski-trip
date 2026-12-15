# Group live location: members see each other on the mountain (Pini, 15.12.2026)

## UPDATE 15.12.2026 evening: Pini wants it SIMPLE (this overrides rules 1 and 2 below where they differ)

Pini: "Not too complicated. It must feel good for the user and be simple, without turning on many things. It should just work for whoever joins the group."

Direction for designer and architect (the architect rules on what is safe; the designer draws the simple version):
- **One consent, once per group,** at the moment of creating or joining a group (one short card: what others see, that it works only while the app is open on the mountain, one tap to pause). After a yes it is **automatic**: no duration picker, no extend, no switching on at every app start.
- On the mountain: members' dots with names appear by themselves. A small always-visible state (a pill or the dot row) shows "sharing with the group", one tap to pause, one tap to resume.
- Safety that stays, because stores and ages 13 to 17 need it: group members only, foreground only, inside the Gudauri area only (server), rounded point, no history, block and report, leaving the group stops it at once, no strangers, no search for people.
- Open for the architect: what replaces the timer, the off-at-start rule and the "new member pauses every share" rule (leaked invite code) in a simple form; whether a one-time consent per group is enough for Apple and Google and for minors.
- The three questions to Pini shrink: a person who declines the card does not see others (recommended, simple reciprocity); anonymous members can take part (recommended); a member who has not agreed shows as a quiet line in the group list, not on the map.

## Pini's request (his words, translated)

"A group member can see the location of the members of the groups I am part of, of course everyone whose location is on."

Meaning: in a group, anyone who turned their own sharing on shows as a point on the mountain to the other members of that group. Nobody is ever forced to share.

## What already exists (do not redo)

- The safe design is the architect's proposal M-9 section 3: `docs/ARCHITECTURE.md`, search "אנשים על המפה: שיתוף מיקום חי בקבוצה" (around line 712). Table `live_positions`, one row per person, rounded point, no history, server-enforced area, duration and rate, reciprocity, re-consent when a member joins. It was never approved or built.
- Legal and store notes: `docs/handoff/2026-11-01-people-on-map-legal/README.md` (not legal advice). Consent, report and block inside the app, new privacy-policy line, Apple privacy label and Google Data safety change.
- Today "where am I" keeps the location on the phone only (decisions 58, 59, m-7; `app/android/.../redesign/LiveWhere.kt`, `app/ios/Gudi/Map/`). **This feature changes that rule only for people who turn sharing on.**
- Groups, members and admins: `docs/USERS.md`, `server/CONTRACT.md`, Android `redesign/LivePeople.kt`, iPhone `app/ios/Gudi/Group/`.

## Rules for every session on this

1. **Opt-in per person, per group, timed.** Nothing is shared by default. Sharing stops by itself (30, 60 or 120 minutes), and by one tap. Off again on every app start (like "where am I").
2. **Only members of the group see you,** and only members who are also sharing see each other (recommendation, reciprocity; this is open question 1 below).
3. **No history, no heading, no speed in the payload.** One rounded point, only inside the Gudauri area.
4. **No location in PostHog or Sentry** (check every network request, as in m-7).
5. **Guests (no account) cannot use it.** No strangers, no search for people, ever.
6. Nothing is built before Pini approves the canvas (CLAUDE.md rule 7) and the architect gives a verdict (rule 11). Live-server migration, privacy-policy text and store labels are Pini's gates.
7. Text in the UI: native, short Hebrew; no explanatory lines when the UI is clear (CLAUDE.md, "Spectacular, text and power"). Four languages (he, en, ru, ka). Group members include ages 13 to 17.

## Open questions for Pini (put them on the canvas, one board, with a recommendation each)

1. Must I be sharing to see others? Recommendation: yes (reciprocal), so nobody watches without being watched.
2. Who can switch it on for a group: each person for themselves only (recommended), or an admin enables the feature for the group first and each person then turns on their own?
3. Does a group member who is not sharing show at all in the list (as "not sharing") or stay invisible? Recommendation: a quiet line, no names pressure.

## Task 1: design (Opus, high, canvas only, no code)

Session: group live location designer. Branch `claude/group-location-design`. New canvas page `grp` on the new canvas https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2 (repo `design/redesign/canvas2/`), handoff `design/handoff/2026-12-15-group-location/README.md`.

**Build the boards only from the shipped app,** read in its code and in its CI screenshots (Android `app/android/.../redesign/`, iPhone `app/ios/Gudi/`, QA shots of the last green runs). Pini rejected earlier boards that used the old site language; pins, cards, sheets, chips, flags and the top row must be the real ones. Read the previous handoffs for the process and the checks: `design/handoff/2026-12-13-selection-and-food-map/README.md`, `design/handoff/2026-12-13-services-layer-2/README.md` (section "Round 3").

Boards to deliver (both platforms are the same design; RTL Hebrew first, then check en, ru, ka):

- **Where it starts:** the entry on the mountain and in the group sheet. Pick one place that is easy to find and does not clutter the mountain.
- **First-time consent:** one short sheet: which group or groups, how long, what others will see (a dot and your name, nothing else), stop any time. No long legal text on the screen.
- **Sharing is on:** the persistent state (bar or pill with time left and a stop button), one tap to stop, an extend option.
- **Members on the mountain:** their points and names in the app's own marker language, per group colour if more than one group, collision rules with the existing flags and food pins (reuse `tools/maplabels/` rules), the stale state (no update for about a minute), a tap card with name, how long ago and distance from me, a way to frame them on the map.
- **The group page:** who is sharing now and who is not, in one calm list.
- **Edges:** a new member joins the group (re-confirm), time ran out, permission denied, no network, I am outside the Gudauri area (nothing is sent, say so in one line), I left or was removed.
- **Report and block** for a member, as the stores require, drawn in the app's own style.
- **Night, dark mode, large text, VoiceOver and TalkBack labels** for the new parts.
- **One board for the questions to Pini** with the recommendation on each, and one for the strings (all four languages, keys named `app.loc_*`).

Do not invent geometry or any data. Mock people are labelled as mock. Report when the canvas is ready, with the page link and the handoff, to the manager session; do not message Pini directly.

## Task 2: architect review (existing session `session_01JUxNys6FzfkFTAFyHbYdCe`)

Verdict within about 30 minutes, in `docs/ARCHITECTURE.md` (a new dated section): update M-9 section 3 to today's code and data (`server/CONTRACT.md`, `server/supabase`), then answer:

1. Server: the `live_positions` table, row-level rules, the area check, the cleanup job, the rate trigger, deletion on account deletion and on leaving the group; read path (query on open and poll every 15 seconds, or Realtime that only wakes a read); cost on the free plan for groups of about 6.
2. Contract: the new endpoints or table access, additive only, and the shared fixture for the visibility rule (who sees whom), so Android and iPhone cannot differ.
3. Both apps: foreground-only location (no "always" permission, no new service), where the location code must be shared with "where am I" without changing its privacy rule, battery.
4. Reciprocity and the re-consent when a member joins; invited-code leak; a removed member.
5. Privacy policy lines needed (draft the English sentence list only, Pini approves the text), Apple privacy label and Google Data safety entries, the two Apple age-rating questions (location sharing; Pini answers them by 15.1.2027), report and block requirement.
6. Release order: what must ship before 10.1.2027 to be usable on the trip, and what can wait.
7. Whether the site gets any read-only part (recommendation: no).

## After both are done

The manager gives Pini the canvas and the verdict in one message. Builders (Android and iPhone, Opus) open only after his approval of the canvas and the policy text, then the live-server migration (his word), a green full run per platform, and store versions. Nothing is posted or sent to a store without Pini.
