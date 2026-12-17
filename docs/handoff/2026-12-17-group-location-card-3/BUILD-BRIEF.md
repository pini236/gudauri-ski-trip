# Group live location, round 3 build: Android and iPhone (17.12.2026)

Pini approved the canvas (page `grp`, version 38) on 17.12.2026 and said to build. His answers, all as recommended:

1. Entry from the group page to the members on the map: **C, the small drawn map** (`GL28`, `GL12`).
2. The new wording (table on `GL41`, change table in the handoff) is approved.
3. One `שיתוף מיקום` sheet with a switch per group (`GL27`) is approved.
4. The card is **A, every group checked when it opens** (the architect's go with conditions, drawn on `GL22` to `GL24`).

**One override of the canvas (Pini, 17.12.2026):** the paused text is `שיתוף המיקום נעצר`, not `שיתוף המיקום עצור`. It applies to `app.loc_paused` (he) and to every Hebrew place where the paused state is a sentence (the `GL27` row state included). The designer fixes the canvas and the handoff table in parallel; **this brief wins** until that lands. Other languages are unchanged.

## Read first (do not re-derive)

- `CLAUDE.md`, `docs/STATUS.md` rows, `app/android/CLAUDE.md` or `app/ios/CLAUDE.md`.
- `design/handoff/2026-12-15-group-location/README.md`: section "Round 2" (the card, partial failure `GL25`, a group joined later `GL26`, the sheet `GL27`, the entry `GL28`, the edges) and section "Round 3" (**the change table of the strings, the seven code points per platform, the fit measurements**). Boards on https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2, page `grp`, start at `GL37`.
- `docs/ARCHITECTURE.md`: **M-15** (the simple version), the 17.12 verdict on one consent card for several groups, and **the verdict on pre-checked rows (`e2e2d2c9`)**: its five conditions are no-go lines below.
- `docs/handoff/2026-12-15-group-location/APP-BRIEF.md`: the earlier build brief; its no-go lines, ownership and limits still hold, this brief only changes what is built.
- `server/CONTRACT.md` "Live location" and `tools/fixtures/live-share.json`: **the server does not change.** The apps call the same actions: `live_share_consent`, `live_share_decline`, `live_share_pause`, and the read query.

## What is on `main` today (so you know what you replace)

The first build (merged 16.12 to 17.12): one card per group (`GL4` style), the pill, the sender, member circles, the group sheet box, block and report, the strings reworded on 16.12. **The round 2 card (one card for one or many groups) is not built. This round builds it, with the pre-checked rows, and replaces the per-group card.**

## No-go lines (a test or a grep check for each)

The eight lines of `APP-BRIEF.md` all hold. New or sharpened by the architect's verdict:

1. The main button names the action and the scope (`לשתף מיקום עם 4 קבוצות`, one group: `לשתף מיקום עם קבוצה אחת`), follows the checked count, and is **disabled at zero** (`לשתף מיקום`). Never "continue". Unit test on the label and the enabled state per count.
2. The card asks nothing else: never shown inside the join or sign-in flow, never bundles another yes.
3. **Nothing is sent and no consent row is written before the press.** Test: opening, unchecking, re-checking and "not now" make no network call. At the press: one `live_share_consent` per still-checked group; one `live_share_decline` per unchecked group (as drawn).
4. A group row is a checkbox: whole row is the 44 dp target, `Role.Checkbox` (Android) or the checkbox trait (iPhone), the screen reader says `app.loc_card_row_a11y` or `app.loc_card_row_out_a11y`.
5. **`לא עכשיו` is a full button of equal weight and records nothing on the server** (no decline call). The app keeps a local mark so the card does not come back during that trip; the group page box and the `GL27` sheet still offer sharing. Test: "not now" makes no network call.
6. A group the person declined is **never shown checked on a later card**. Test with a fixture of two cards in a row.
7. Every group the card covers is visible by name before the press, no fold and no hidden scroll; with large text the card scrolls with both buttons after the last group (`GL33`). Taking one group out is one tap. A failed consent shows which group failed (`GL25`).

## What each app builds

Android and iPhone build the same behaviour, the same words, the same timings. The seven code points in the handoff "Round 3" section are the list; in short:

1. **The card** `GL22` to `GL26`: rows with a round check (all checked on open), the button that follows the count, `לא עכשיו`, the four plain lines, members small, partial failure, a group joined later (its own card), large text.
2. **The pill and the new-member line**: `app.loc_pill`, `app.loc_pill_n`, `app.loc_paused` (**`שיתוף המיקום נעצר`**); the new-member notice is no longer the pill's text but one line under it, two lines in ru and ka, once (`GL6`).
3. **The group page box** `GL12`: title and sub line, **the small drawn map (C)** as the entry (the whole tile is the button, label `app.loc_open_mountain`), the pause button full width, with two groups or more the line `app.loc_sheet_sub` and `app.loc_change`.
4. **The small map**: about 104 dp, the sharing members as their circles with the `Av` pattern, my blue dot, a flat or cropped picture background. **A fixed crop, no 3D pass and no extra live-model instance in the sheet** (frame cost). Members' positions come from the same read query as the mountain. When nobody shares or no point is inside the crop, draw the empty state of `GL28`. Report how you built it.
5. **The `שיתוף מיקום` sheet** `GL27`: a switch row per group, `app.loc_pause_all`. Switch off = `live_share_pause {paused: true}`; on for a paused group = resume; **on for a group never agreed, declined or ended opens that group's own card, never a silent consent.** Reached from the group page line, the group mode sheet, settings.
6. **The Members list role tag** (`GL12`, `GL40`): the tag moves beside the name on the name's line (22 dp pill, text centred, no border; the name ellipsizes, the tag never), ru and ka use the short key `group.admin`; the "on the map" sign becomes a small pin at the start of the place line. Plain members get no tag.
7. Menu tile line, group mode bar and title, edges, block and report strings per the change table.

Measure nothing new for PostHog or Sentry: events stay `loc_share_start {groups_count}` and `loc_share_stop {reason}` (`docs/GROWTH.md`); never a location, a coordinate or a group id.

## Ownership (the A-W5 / I-W3 precedent)

- **Android owns the shared files** and pushes them first, as its first commit: the strings of the handoff change table and the round 2 keys in `i18n/strings.json` (he, en, ru, ka exactly as the table; **`app.loc_paused` he is `שיתוף המיקום נעצר`**; ru and ka are for the content check, say so in the report), plural forms through each platform, and the `docs/PARITY.md` rows. Run `python3 i18n/check.py` and `python3 tools/check-site-i18n.py`; **never run a generator with `i18n/strings.json` as its output file** (an earlier mistake).
- **Keys that leave** (`app.loc_me_and`, `app.loc_choose_groups`, `app.loc_card_out*`, `app.loc_card_back`, `app.loc_card_who`, `_what`, `_when`, `_until`): do not delete them. List them in the report; the manager removes them after both apps compile without them.
- **iPhone does not edit those files.** It merges the Android shared commit (`claude/group-location-android-3`) into its branch before its first strings use, and tells the manager if it needs another key. The iPhone location permission wording is not in this round.
- If the shared fixtures need a new case (two cards in a row, a declined group), Android adds it to `tools/fixtures/` with its reference rule under `tools/`, in the same first commit; iPhone proves it on its own code.

## Order and limits

- Branches: `claude/group-location-android-3` and `claude/group-location-ios-3`, both from `main`. **Branch only.** The manager merges after green runs (`android`, `android-qa` `redesign3`, `iOS` with a `shots=` run for the new scenes) and a design reviewer look at the shots. Nothing goes to Apple, TestFlight or Google Play from a builder.
- Nothing is applied to or tested against the live server by a builder. The server is live (`api` v15); use the fixtures, a stand-in and the server CI. If a real call is needed, stop and ask the manager.
- Not in scope: the site, the server, the privacy policy text, store labels, the iPhone permission wording, push, the old per-group card (it goes away).
- QA scenes (one per state): the card with every group checked, with one unchecked, at zero, partial failure, a later card; `GL12` and `GL28` (the box, with the map and the empty map); `GL6` (the new-member line, he and ru); the `GL27` sheet; the role tag in ru; large text (`GL33`).
- Report to the manager at the end only, at most 12 lines: what is built, what is not (honest), the runs, how the small map was built, the frame cost if measured, the keys that leave, anything the canvas did not show.
