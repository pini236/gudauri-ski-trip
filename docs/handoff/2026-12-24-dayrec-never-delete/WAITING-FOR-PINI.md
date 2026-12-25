# Waiting for Pini: the single list for the dayrec round (opened 25.12.2026 06:10Z)

Why this file exists: Pini said (25.12.2026 06:04Z, relayed with its `prev_id`, via the data session) that questions to him were getting lost and gaps were forming. This is the complete list: open questions, decisions taken without asking him per detail, changes against the design he approved, and what was postponed. Each open item has the question, the manager's recommendation and what happens if he does not answer. The manager updates this file at every change.

Standing rule from the same message: any question or decision that needs Pini is sent to him immediately, as its own message starting with "question for Pini" (in Hebrew), and is never left only for a closing summary. The manager does not build on an open question as if it were answered.

## A. Open now

| # | Question | Recommendation | If he does not answer |
|---|---|---|---|
| A1 | **ANSWERED 25.12 06:18Z (DECISIONS 16):** a plain gap shows no row; a row only when a recording in the gap did not work, with its reason | done: design update, then code | n/a |
| A2 | **ANSWERED 25.12 06:18Z (DECISIONS 16):** records only from Gudauri, same rule on both phones | done: fixture case, then code | n/a |
| A3 | **CLOSED 25.12 06:11Z (DECISIONS 17.4):** no cut-off date. Manager tells him at once if anything endangers the board. | n/a | n/a |
| A4 | **ANSWERED 25.12 06:11Z (DECISIONS 17.3):** yes with the new version and the `/privacy` deploy; architect GO (follow-up 19); the live apply itself still needs his explicit word, as its own step. | n/a | n/a |
| A5 | **ANSWERED 25.12 06:11Z (DECISIONS 17.3):** deploy together with the new version; the deploy itself on his word when the build is ready. | n/a | n/a |
| A6 | Store versions: do NOT upload or submit Android `0.1.1553` or iPhone 1.3.3 build 105 (they still delete a recording on their own) | New build only after the lanes merge and the flag is flipped | n/a |
| A7 | **WORDING CLOSED 25.12 08:41 Israel (DECISIONS 23):** `נתוני הגלישה לפי המיקום נשמרים אצלנו לצורך בקרה ושיפור השירות`, on the card ONCE per user (NOT on every recording, DECISIONS 26) with an accept button and a link to the privacy policy; architect follow-up 23 passes it. Left: a board (rule 7), then four languages and both phones (lane L18, DECISIONS 25 R9). Condition: `/privacy` live before any build that shows it | Board, then build | Submission blocked without the line. |
| A8 | Apple age-rating questions (location sharing, dating) before 15.1.2027 | Answer in App Store Connect | Apple blocks or flags the next submission after the deadline. |
| A9 | Google Play declarations (location permissions, Data safety, content rating) and the Apple privacy label: not confirmed that his agent did them; not checked in the consoles | Confirm what was actually done | Possible rejection at submission. |
| A10 | **CLOSED (DECISIONS 17.5):** the phone test before the flight is Pini's; the manager gives exact steps when a build exists. | n/a | n/a |
| A11 | Khada and the old Snow Park chair stay on the map until removal is certain. MTA's inventory lists no Khada lift; OSM still draws both. Removal is his call | Keep until certain | They stay. |
| A12 | **CLOSED (DECISIONS 17.6):** fixed on the server 21.12, no board needed. | n/a | n/a |
| A13 | **CLOSED (DECISIONS 17.9):** decided 31.10.2026 (insights voice). | n/a | n/a |
| A14 | **CLOSED (DECISIONS 24):** ru and ka texts approved as they are, no speaker read them, no reader is sought. | n/a | n/a |
| A16 | **ANSWERED 25.12 06:21Z (DECISIONS 18):** a recording that starts after 00:00 belongs to the new day; one that starts before midnight and ends after belongs to the previous day, with what is after midnight shown last. The "Night" label was not decided by him; the team decides (no new label for now) | done: fix in both day pages | n/a |
| A17 | **CLOSED (DECISIONS 24):** he did not understand the question and neither approved nor declined; the approved boards already draw the end screen with no "Example" tag at the top and the length without seconds, so both phones are fitted to the boards (the manager's reading, not his approval); the tag on the example day's own card stays. Small fix attached to lane L17 (Android rider) and the next iPhone lane touching the end screen (DECISIONS 25 R2 and R5). | Fit to boards | n/a |
| A18 | ANSWERED 25.12 08:32 Israel (DECISIONS 19): iPhone "delete everything" waits until the current round of fixes closes (next item after the round, not "after the trip"). Builder findings are in `docs/ROADMAP.md` | Answered | Closed. |
| A19 | Found by reading (not reproduced): Android `DayStore.deleteAll()` (`DayLog.kt:239`, called from `DayList.kt:316`) deletes every day file including a recording in progress. User-initiated, two taps. Cheapest guard: hide the line while recording, in `DayList.kt` (no recorder file) | **Registered 25.12 06:55Z: rider on lane L17 Android (its own commit), DECISIONS 25 R2.** Not built | Stays. |
| A20 | ANSWERED 25.12 08:33 Israel (DECISIONS 20): the iPhone day-screen mountain waits until the current round of fixes closes, second after "delete everything"; both are in `docs/ROADMAP.md`, "Right after the current round of fixes" | Answered | Closed. |
| A21 | CLOSED 25.12 08:37 Israel (DECISIONS 22, the sending session's reading of his question): a recording whose analysis failed gets no new text, only its hours (DD65); the existing reasons of "Other recordings" are the ones used | Closed | Closed. |
| A22 | **DD77 ANSWERED 25.12 09:18 and 09:22 Israel (DECISIONS 26): the card shows ONCE (not before every recording), also once to whoever approved before, on the first open of the new version; the architect re-checks, the designer redraws DD70 to DD79; no builder. Design of DD70 to DD79 APPROVED except DD77 (07:24Z, DECISIONS 26 item 5); left: architect check, DD77 and the first-open case redrawn, `/privacy` live.** Was: recording card with the data line is DRAWN (canvas `days`, DD70 to DD79, `455e5fd0` on `claude/days-by-date-design`, not merged): asked 25.12 ~06:55Z (relayed). Open: DD77, the card then opens before EVERY recording (today only until location is allowed), so one more tap each time; he approved the line and the policy link; he also picks all day or one descent there | Yes, as approved | No builder opens (rule 7); `/privacy` live is a condition before any build that shows the line |
| A23 | **ANSWERED 25.12 09:19 Israel (DECISIONS 26): not now; after the finished version is in the stores, check whether it reproduces and fix only if it does (ROADMAP); no session opened.** Was: small fix, Android store code, found by reading (not reproduced): `DayMountain.kt` keeps `ridge`, `story`, `shareOnly` in `rememberSaveable` keyed by the file and does not check a restored value against the key, so a closed page's state can open over the next day; same pattern fixed in `DateDayUi.kt`. Asked 25.12 ~06:56Z (relayed): open a fresh Opus 5.6 session for it, branch `claude/day-saveable-fix`, test copied from `DateDayTest.aKeptDateIsOnlyOfItsOwnRecording` | Yes, before the trip (unflagged code, so his word) | Not opened |
| A24 | **ANSWERED 25.12 09:29 Israel (DECISIONS 26 item 11): `כן, כמו שהמלצת`: someone who closes the card without approving records as usual, it stays on their phone, nothing is sent, the card shows again at the next recording until they approve. Architect follow-up 28 agrees and adds: only recordings that started after the acceptance are sent.** | Closed | Closed |
| A25 | **CLOSED 25.12 09:36 Israel (DECISIONS 26 items 15 and 16: he approved the full question, closing a card before a recording does NOT start it): Pini approved all the designs (DD70 to DD89, `אישור`, `להקליט רק בטלפון`, the redrawn boards) and said a person who does not accept can record; the sending session shows the reading on his card. Any correction from him comes at once.** | - | - |
| A26 | **CLOSED 25.12 10:21 Israel (DECISIONS 26 item 19): Pini chose ONE Android version with everything, the new days list included, not waiting for the iPhone version. Plan and order in that item.** | manager | done |
| A28 | **OPEN, to bring to him (via the data session): the live server step is DONE (25.12, his `מאשר` and `אשר פריסה`: migration applied, `api` v27 live). Still open, two separate words from him: the `/privacy` deploy (R11) and the Google Play console answers (R14); then his phone test on the preview (R15) and his own Play upload. The version is built with the list on (flip branch `claude/flip-days-android`, QA running) and the saves off until he allows turning them on.** | manager | after the flip commit |
| A29 | **ANSWERED 25.12 14:59 Israel: "תוסיף" (DECISIONS 26 item 26). Builder estimates first; if big it comes back to him as a question. Original question:** the iPhone film of a merged date has no ridge strip with seams between the recordings (board DD51 has it, Android has it).** Add it now, or leave the iPhone film without it? (he answered "add now" only for the descents and the metres, DECISIONS 26 item 24) | Add it only if the builder says it is a small hunk in its own files; otherwise after the trip (the film still works without it) | The iPhone film stays without the strip. |
| A30 | **ANSWERED 25.12 15:00 Israel: "תתקן" (DECISIONS 26 item 26): one small iPhone change after the film and delete-all merge, before the trip, no store upload. Original question:** two small bugs in the iPhone app that is already in the stores, found by the R6 builder by reading (R28, R29): (1) the one-recording replay opens with no skier dot and the camera far away until you play or drag; (2) on the Georgian share picture the headline and the last label run off the edge.** Fix both in one small iPhone change after the film and delete-all branches merge, before the trip? | Yes: both are small, the dot is the same wait the date film now has, the text only needs to shrink to fit | They stay as they are (the iPhone store build keeps them). |
| A31 | **ANSWERED 25.12 15:14 Israel (13:14:53Z): `מאשר את העיצוב` (DECISIONS 26 item 27); approved as drawn, the build still waits for the end of the round. Original question:** approve the boards of the mountain picture on the iPhone day screen (R8), `DD98` to `DD105`, canvas page `days`.** One recording, night, two recordings, text 2.0, English, states, behaviour. The picture is FIRST on the page, above the numbers (Android's order), a tap opens the film, no new text; a no-signal descent has no line on the mountain (its place is unknown), only in the timeline | Approve as drawn; the build keeps the order he set (after the round, then a Mac slot) | The build does not start. |
| A27 | **CLOSED 25.12 10:21 Israel (DECISIONS 26 item 20): Pini approved `DD90` to `DD97` (including the 6 second return to rest); the 0.7 second ignored tap stays the designer call. Build brief written; it opens after L17 iPhone merges (shared list files) and a Mac slot is free.** | manager | done |
| A15 | Manual cleanup: temporary Supabase function `push-diag`, merged branches on GitHub | Delete | Harmless. |

## B. Decided without asking him per detail (so he knows)

1. Trip-day count: distinct dates with at least one descent in Gudauri (architect ruling, follow-up 12); can change numbers against the old summary rule.
2. iPhone: each finished recording enters the history by itself (W7); numbers change for someone who opened only some stories.
3. Analysis version raised from 2 to 3: phones redo a saved result when a day is opened, never while recording.
4. A descent with no GPS (drop 50 m or more, hole under 30 minutes) is now saved.
5. iPhone sign-in race fix merged: sign-out is not queued (architect accepted). Race never reproduced, not on a device.
6. Android live clock counts from the tap (he said yes). Saved day length and the clock after a kill: he said not now.
7. Order of lanes and who merges what: the manager.
8. A day with nothing to tell (25.12.2026 06:12Z, Pini: "we set the behaviour, what follows from it you decide"): the merged date behaves like one recording does today (an empty story page), because the rule set is "one recording equals today's page", pinned by a golden test. Not offering a story on such a day is a good improvement but changes today's page on both phones, so it waits until after the trip (ROADMAP).
9. iPhone "delete everything" (Pini 25.12.2026 06:09Z, conditional): add it if it is only a button that calls an API that already exists; if it is more, tell him first. The A2 iPhone builder was asked to size it read-only. Not built yet.
10. Order of the "far from the mountain" sheet and the recording card (R27): the far sheet comes first and the card only after "record anyway"; the L18 Android builder's choice, the boards do not cover it; kept on both phones; my recommendation is to keep it.
11. iPhone film of a merged date (R6): the descents and the metres so far are being added to match the approved board DD51 (DECISIONS 26 item 24); his words came without the question they answer, so this is done on the approved board, not on his words.

## C. Changes against the design he approved

1. iPhone merged day screen has no mountain card (board DD50 is Android only).
2. iPhone has no swipe delete in "Other recordings": delete is inside the opened recording, two taps.
3. iPhone: the check that one recording looks like today covers the data only, not the screen (two small flag-off view hunks).
4. New board DD67 (A1).
5. iPhone film of a merged date against DD51 (R26): no ridge strip with seams (question A29); it keeps the iPhone replay look (3D map, speed, clock, slider) instead of the Android look; no way into the film for a date whose recording has no saved moments (Android offers the button "the day in a minute" on the date's mountain card; the iPhone merged day has no such card, so it is a new button on an approved screen with no board: it joins the queued iPhone mountain card, R8, and needs a board first). Owner: the R6 builder for the descents and metres (coded, not pushed), R8 for the entry, the manager for the strip question; nothing else is built.

## D. Postponed (all in `docs/ROADMAP.md`)

Restore screen for the user (he said not needed); Android pressure samples and iPhone barometer in GPS holes (after the trip); saved day length and clock after a kill (not now); screen reader on screens opened over the mountain; a no-signal descent drawn as a lift-style dotted line; a day whose closing line was cut in half; the small upload fix after an early sign-out; the 00:12 "Morning" label design call.

Older items from earlier rounds stay in `docs/STATUS.md`, "Everything waiting for Pini", and `docs/handoff/2026-12-15-clear-the-table/LIST.md`.

## E. Answers received 25.12.2026 06:11Z (relayed with `prev_id`, long message, dictated; read by the sending session and by the manager)

- A3: no cut-off date, "it will come out in time". No plan for a build with the old list. The manager writes to him at once if anything endangers the board.
- A4, A5: yes to the 15-minute save, to go live with the new version together with the `/privacy` deploy, after the architect re-reads the real migration. The architect was asked (06:15Z). Store upload is not part of it (his). The live apply itself will be asked for explicitly, as its own step.
- A10: the phone test before the flight is theirs. The manager gives exact steps when a build exists.
- A12: closed. The server fix of 21.12 made the status job run all day, so the "opening was planned" text stays only when there is no fresh report. Reopen only on evidence that users still see it.
- A13: closed, stale: Pini chose the insights voice on 31.10.2026.
- A14: closed 25.12 06:42Z (DECISIONS 24): ru and ka approved as they are.
- A8, A9: he does the Apple and Google Play consoles himself and asked for a detailed Hebrew step-by-step guide for each question: `docs/handoff/2026-12-25-store-consoles-guide/GUIDE-HE.md` (written 25.12.2026, not checked against the consoles; open: Fitness label, the card line, Apple age answer for location sharing is YES now).

## F. Where every open task is registered (25.12.2026 06:55Z)

The task register is in `DECISIONS.md` section 25 (R1 to R21): each task, its owner or lane, its state and what it waits for. STATUS has the lane rows. If something is in neither, it is missing: tell the manager.
