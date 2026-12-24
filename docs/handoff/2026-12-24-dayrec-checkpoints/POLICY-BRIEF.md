# Policy text: "during and after" (P3), 24.12.2026

Owner: a policy-text session (Opus 5.6, Pini's choice for this change), branch `claude/dayrec-policy-checkpoints`, docs and the generated policy page only, no app or server code. Read first: `docs/PRIVACY.md` (the ski-day section, lines about "after a ski recording ends, a short report of it is sent", about line 118 and 120), `docs/handoff/2026-12-22-dayrec-server/STORE-FORMS.md`, `docs/handoff/2026-12-24-dayrec-never-delete/DECISIONS.md` (D2, D3, W2).

## Why
The approved text says a short report is sent **after** a recording ends. Pini approved that the app sends the same short report **while the recording runs** too: about every 15 minutes and at the end, so a lost or failed recording can still be shown (and for our own analysis). What is sent does not change: a short summary with no coordinates and no clock times (health of the recording, totals, the order of runs and lifts), a random identifier created by the app, no name or email, linked as already written.

## Do
1. Change the policy text in four languages (he, en, ru, ka) to say the report is sent **during and after** the recording. Keep every other approved sentence as it is. If the 15 minutes belong in the text, put them in a sentence the user understands; your proposal.
2. Rebuild `site/privacy.html` with `python3 tools/build-privacy.py`; the sync test must pass (`tests`).
3. Check the store notes: `docs/PLAY.md`, `docs/APPLE.md` and `STORE-FORMS.md` (Play Data safety: location precise linked? Apple Coarse Location linked?). Say whether the labels change (they should not, the same data) and fix the draft sentences that say "after".
4. **Not deployed**: `/privacy` goes live only by a manual deploy on Pini's word. The new Hebrew goes to Pini through the manager **before** it is merged to `main`; the policy changes only with his approval. ru and ka are not read by a speaker; say so.
5. No sentence is added to the recording card in the app (Pini's earlier decision; the architect's note about the store risk stays open).

## Report to the manager
Branch and commit, the exact Hebrew sentence(s) changed (old and new), whether any label changes, what is unread by a speaker.
