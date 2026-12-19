# Group live location: the consent card, round 2 (design only)

Owner: manager session. Designer: Opus, high effort. Canvas page `grp` (https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2), new boards after `GL19`, handoff section "Round 2" in `design/handoff/2026-12-15-group-location/README.md`. Branch `claude/group-location-design-2`. **No code.** Rule 7: nothing is built until Pini approves the canvas; rule 11: the architect reviews the consent structure (the manager asks him in parallel).

## What Pini said (17.12.2026, Android preview 0.1.1480, Hebrew, screenshot `pini-android-card-17-12.jpg` in this folder)

He opened the app after the server went live and met the consent card. Translated:
1. "It is not explained enough." The three small icons and the line under the title do not tell a person what will happen.
2. "I had to approve every group I am in separately, so I got several approval cards one after another." (He is in four groups; the server logged four `live_share_consent` calls within ten seconds.)
3. "We need a better experience: more natural text explaining what happens here, and a better structure for the approval, for one group and for several groups. Maybe even show the group members in small."

## What the card is today (read it in the app code and the QA shot, do not trust this list)

Title `app.loc_card_title` "לשתף מיקום עם הקבוצה?", the group name under it, a small map strip with a "?" circle, three icon lines (`app.loc_card_who` only the group's members, `app.loc_card_what` your name and location, `app.loc_card_when` only while the app is open in Gudauri), a line `app.loc_card_until` "until 16 Jan, one touch to stop", a purple button `app.loc_join`, and "not now". One card per group, shown one after another.

## What to design

1. **One flow for one group and for many.** One group: one card. Several groups: ONE card (or one step), not a queue of cards. It lists every group by name, each with its members shown small (circles with initials or the avatars the app already has, a count past four or five), so the person sees who will see them. A group joined later gets a card of its own, once.
2. **Consent stays explicit and per group on the server** (architect M-14/M-15; the five rows `live_shares` are per user and group, and the app may send one `live_share_consent` per chosen group, so no server change is needed). The yes must name the groups it covers. Nothing is on by default, no yes is hidden inside joining or inside a "continue". Show two options and recommend one: (A) a row per group, none chosen until the person taps, then one button "share with the N chosen groups"; (B) one button that visibly names all listed groups ("share with all 4"), with an easy way to take a group out first. The manager asks the architect which is allowed; design both, mark the recommendation.
3. **Plain, natural Hebrew that explains what happens**, short, not poetic (CLAUDE.md): what the group sees (my name and a dot on the map), when (only while the app is open and I am in Gudauri), how long (until the day after the trip), how to stop (one tap on the pill, or in settings). If the UI is clear the text can be short: let a small picture do part of the explaining (for example the strip with the member circles, my own circle highlighted). Four languages: he, en, ru, ka; ru and ka are for the content check.
4. **Settings and later changes:** per group, from the group sheet and from the pill; show how the person changes the choice of groups after the first card.
5. **The empty and edge states:** one group only; a group with only me in it; a group of 20 or more (the members row must not grow without limit); a guest; permission denied; outside Gudauri today (the card still appears, the pill later says "outside").

## Do not break (the no-go lines, from the architect and Pini)

Not on by default; the yes is not hidden in joining; nobody else switches my sharing on; nothing is sent in the background or with the screen off; nothing is sent without the pill on screen; no history, heading, speed or altitude; no point outside the Gudauri area; non-members see nothing; no people search; consent never carries to the next trip without a new card. No location, coordinates or group ids go to PostHog or Sentry. The six approved policy sentences (M-15 section 4) stay true; any card wording that changes their meaning goes to Pini.

## How to work

Build only from the shipped app: read the Android code (`app/android/**/LiveLoc*`, the card, the pill) and the Android QA shots of the card, and draw with the same components (as in `GL19`). A board with a wrong chrome is rejected by Pini. Use the real strings as a base and list every new or changed key (`app.loc_*`) with the four languages in the handoff. Measure the Hebrew text with the app fonts (he, en, ru, ka) as in the "New this season" boards.

## Deliver

Boards on page `grp` (replace the card boards in place, keep the old ones as "round 1" boards if useful), the handoff "Round 2" with: the chosen structure, strings, states, what changes in code per platform (Android and iPhone), and at most three questions for Pini on the first board. A short report to the manager (`session_01SJ69hvPgsv988fpVSzFq8z`): what you decided, what is open, canvas version. Branch only, the manager merges. Update the STATUS row when done.
