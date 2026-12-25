# Waiting for Pini: the single list for the dayrec round (opened 25.12.2026 06:10Z)

Why this file exists: Pini said (25.12.2026 06:04Z, relayed with its `prev_id`, via the data session) that questions to him were getting lost and gaps were forming. This is the complete list: open questions, decisions taken without asking him per detail, changes against the design he approved, and what was postponed. Each open item has the question, the manager's recommendation and what happens if he does not answer. The manager updates this file at every change.

Standing rule from the same message: any question or decision that needs Pini is sent to him immediately, as its own message starting with "question for Pini" (in Hebrew), and is never left only for a closing summary. The manager does not build on an open question as if it were answered.

## A. Open now

| # | Question | Recommendation | If he does not answer |
|---|---|---|---|
| A1 | Board DD67: in the gap between two recordings of one date, show hours only, no new text (branch `claude/days-by-date-design` `74dffcf1`, not merged) | Yes | The gap row is not built. Does not block the flip of the rest. |
| A2 | Do descents outside Gudauri set records? | Gudauri only, same rule on both phones (needs one fixture case) | Stays as built: counts on Android today, no promise both phones match. |
| A3 | Cut-off for the days-by-date list and the merged day screen (D19: no fallback). Manager's estimate (not measured): evening 2.1.2027 | Confirm | If it is not green on both phones with the golden test by then, the store build keeps today's list. |
| A4 | Server checkpoints every 15 minutes during a recording: code is merged and OFF (`DayCheckpoint.LIVE`, `DayCheckpointRules.live`), nothing live. Needs his word, then the architect re-reading the real migration, then the live apply (migration, history version, `private.limits()`, `api`), then a new build with the switch on, and the contract line "no app sends them before they are live" removed first | Decide after the days list is green | Nothing is saved mid-recording; a recording lost before its end stays only on the phone. |
| A5 | Deploy `/privacy` (Hebrew text he approved 24.12, merged, NOT deployed; its effective-date line becomes the deploy date) | Deploy before any store submission of a build with the server save | The old text stays live; such a build cannot be submitted. |
| A6 | Store versions: do NOT upload or submit Android `0.1.1553` or iPhone 1.3.3 build 105 (they still delete a recording on their own) | New build only after the lanes merge and the flag is flipped | n/a |
| A7 | Recording-card line about saving the route with us. He said no sentence for now; the architect's view is that submission needs one. He accepts the risk (as on 22.12) | Decide the wording before submission | Submission risk stays open. |
| A8 | Apple age-rating questions (location sharing, dating) before 15.1.2027 | Answer in App Store Connect | Apple blocks or flags the next submission after the deadline. |
| A9 | Google Play declarations (location permissions, Data safety, content rating) and the Apple privacy label: not confirmed that his agent did them; not checked in the consoles | Confirm what was actually done | Possible rejection at submission. |
| A10 | First real proof on a phone that the server save works: his short home recording made no row (by design: a day with no descent is not sent while the old deletion rule is in the build). Option: one day with fake GPS before the flight | Do one | The first proof is the trip itself (11 to 14.1). |
| A11 | Khada and the old Snow Park chair stay on the map until removal is certain. MTA's inventory lists no Khada lift; OSM still draws both. Removal is his call | Keep until certain | They stay. |
| A12 | The top pill text after opening day ("opening was planned", cut line) is wrong. A new wording needs a canvas board first (rule 7) | Order the board | The wrong text stays. |
| A13 | Tone of "the story of the day" (round 29, question 11): three tones, four languages ready | Choose | The current text stays. |
| A14 | ru and ka texts (days list, privacy, screens) are unread by a speaker. Is there a reader? | Find one | Ships unread. |
| A16 | Label for a recording that starts after midnight (00:12 is shown under "Morning"; applies to the one-recording page on both phones; architect: a design call) | Add "Night" for hours after midnight | Stays "Morning". |
| A17 | End screen of the example day: a small "Example" tag and the length shown 3:28:18 where the design shows 3:05 (hours and minutes). Reported by the builders, not seen by the manager on a phone | Follow the design, no tag, hours and minutes | Stays as built. |
| A18 | iPhone "delete everything": Pini said add it if only a button and an existing API; the builder found it is slightly more (existing `deleteAll` leaves each recording's story file; it also deletes a recording being made now; not drawn on the iPhone boards, only Android DD1). Sent to him as a question 25.12 06:13Z. Recommendation: after the trip | After the trip |
| A19 | Found by reading (not reproduced): Android `DayStore.deleteAll()` (`DayLog.kt:239`, called from `DayList.kt:316`) deletes every day file including a recording in progress. User-initiated, two taps. Cheapest guard: hide the line while recording, in `DayList.kt` (no recorder file) | Fix in a small Android commit, separate from the iPhone button | Stays. |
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

## C. Changes against the design he approved

1. iPhone merged day screen has no mountain card (board DD50 is Android only).
2. iPhone has no swipe delete in "Other recordings": delete is inside the opened recording, two taps.
3. iPhone: the check that one recording looks like today covers the data only, not the screen (two small flag-off view hunks).
4. New board DD67 (A1).

## D. Postponed (all in `docs/ROADMAP.md`)

Restore screen for the user (he said not needed); Android pressure samples and iPhone barometer in GPS holes (after the trip); saved day length and clock after a kill (not now); screen reader on screens opened over the mountain; a no-signal descent drawn as a lift-style dotted line; a day whose closing line was cut in half; the small upload fix after an early sign-out; the 00:12 "Morning" label design call.

Older items from earlier rounds stay in `docs/STATUS.md`, "Everything waiting for Pini", and `docs/handoff/2026-12-15-clear-the-table/LIST.md`.

## E. Answers received 25.12.2026 06:11Z (relayed with `prev_id`, long message, dictated; read by the sending session and by the manager)

- A3: no cut-off date, "it will come out in time". No plan for a build with the old list. The manager writes to him at once if anything endangers the board.
- A4, A5: yes to the 15-minute save, to go live with the new version together with the `/privacy` deploy, after the architect re-reads the real migration. The architect was asked (06:15Z). Store upload is not part of it (his). The live apply itself will be asked for explicitly, as its own step.
- A10: the phone test before the flight is theirs. The manager gives exact steps when a build exists.
- A12: closed. The server fix of 21.12 made the status job run all day, so the "opening was planned" text stays only when there is no fresh report. Reopen only on evidence that users still see it.
- A13: closed, stale: Pini chose the insights voice on 31.10.2026.
- A14: unclear end of his message; the sending session confirms with him. Stays open.
- A8, A9: he does the Apple and Google Play consoles himself and asked for a detailed Hebrew step-by-step guide for each question: `docs/handoff/2026-12-25-store-consoles-guide/GUIDE-HE.md` (written 25.12.2026, not checked against the consoles; open: Fitness label, the card line, Apple age answer for location sharing is YES now).
