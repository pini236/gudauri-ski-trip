# iPhone feedback ledger (opened 3.12.2026)

**The single place for everything Pini finds while testing the iPhone app (1.2.0 and after).** Created because on 26-27.11 many asks were lost (see `docs/handoff/2026-11-27-pini-ledger.md`: asks never recorded, approved designs left on branches, "fixed" items never merged). The conversation is not the memory; this file is.

## Rules (for whoever receives Pini's messages)

1. **Write first, then reply.** Every message from Pini is split into atomic items (one problem or ask each). Each item gets the next id (`I-n`) and a row here, and the file is pushed to `main` (docs only, `[skip ci]`) **before** the reply. Even a passing remark is a row.
2. **Echo back.** The reply to Pini starts with the numbered list of what was recorded, in Hebrew, one short line each, so he sees at once what was captured and what was not. If he says "you missed X", X becomes a row.
3. **Type decides the route.** `bug` (the app does something wrong): fix, no approval needed. `parity` (iPhone differs from an Android decision, per `docs/PARITY.md`): fix to match Android. `design` (changes how it looks or behaves): canvas first, Pini's approval, then build (CLAUDE.md rule 7). `idea`: also a line in `docs/ROADMAP.md`, "small items" (rule 3). `question`: answer, state `ANSWERED`.
4. **States** (an item is open until `VERIFIED`): `NEW` (recorded) > `ROUTED` (owner session named) > `FIXED-BRANCH` (branch and SHA; still open) > `ON-MAIN` (merged, SHA) > `IN-BUILD` (build number) > `VERIFIED` (Pini confirmed on that build). Also `ANSWERED` and `DROPPED` (only with Pini's word and the reason).
5. **Reconcile.** At the end of every day and before every build or store upload: (a) re-read Pini's messages of the period from the session transcript and check each one has a row (`N messages, M items, 0 missing`); (b) list `claude/ios-*` branches with commits not in `main` and match them to rows; (c) list every row not yet `VERIFIED`. Report the counts to Pini.
6. **Builds carry ids.** Each simulator or TestFlight build is announced with the ids it contains, so Pini can verify exactly those.
7. **A fix batch is one builder session per area** (Sonnet), with the design reviewer (`design/redesign/REVIEW.md`) on anything visual and the QA run of `ios.yml`. Nothing goes to Apple without Pini.
8. **Saving tokens (Pini, 3.12.2026; CLAUDE.md rule 12).** The intake session only records, routes, reconciles and reports. For every fix task decide, each time, whether a new session is cheaper than doing it here: a task that needs reading code, more than a few file edits, or a long CI loop gets its own session (Sonnet, effort medium or low, a brief of at most ten lines plus a handoff file), archived when it ends. Several small items in one area go to one session as a batch. Broad code searches go to an Explore agent. No research agents and no repeated design reviews without a real need. The intake session itself is replaced by a fresh one when it passes about 200K tokens or a compaction (the ledger carries everything over). Tell Pini in one short Hebrew line when a new session was opened for a task and why.
9. Monday board "Gudauri 2027": one item for this ledger, updated once a day and at the end of each batch (CLAUDE.md rule 8); no copying of rows there.

## Rows

| id | date | Pini said (short) | meaning | type | blocks 1.2.0? | state | owner | evidence |
|---|---|---|---|---|---|---|---|---|
| I-1 | 3.12 | "אין כפתור חזור בהרבה מקומות באפליקציה... איך זה יעבוד באייפון או במכשירים שאין מחוות" | Many iPhone screens may have no visible back or close control; users without gestures (Switch Control, Voice Control, AssistiveTouch, motor limits) cannot leave them. The system has no back button on iPhone. | bug (accessibility), maybe design for the look of the control | to decide after the audit | ROUTED | manager (audit by an Explore agent running) | audit result pending, then a canvas board if screens lack an exit |
| I-2 | 3.12 | "מה עם התמונות של האייפון עם העיצוב החדש לחנות?" | The 2.12 store screenshots were mostly old screens; need a set from the new shell. | design (store assets) | yes, before submitting | ROUTED | manager | `ios-store-shots.yml` run 47079901343 on branch `claude/ios-store-shots-new` (11 scenes, en/he/ru, 2 sizes); Pini picks |
