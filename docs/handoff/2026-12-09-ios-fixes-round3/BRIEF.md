# iPhone fixes, round 3: the session Pini sends iPhone fixes to (manager, 9.12.2026)

Pini (9.12.2026): "Open an iPhone fixes session." He now tests iPhone **1.3.0 build 90** (TestFlight, `main` `7df75444`: round 2 fixes, the games and their design fixes) on his own iPhone and writes the findings to this session, in Hebrew. This session replaces round 2 (`session_017QrNw8ZMxy1VL1rQ5UHEks`, 342K tokens, archived). Model: Sonnet, medium effort. No agents, no research, no repeated design reviews.

## The ledger
`docs/handoff/2026-12-03-ios-feedback/LEDGER.md` stays the single place (100 KB: do NOT read it whole). Read only its "Rules" section (the top, 9 rules: write first, echo back, type decides the route, states, reconcile) and then grep the rows you need (`grep -n "IN-BUILD\|FIXED-BRANCH\|NEW\|ROUTED" ...`). **New findings start at `I-59`.** Push the ledger to `main` (docs only, `[skip ci]`) before replying to Pini, after merging `origin/main`.

## Context you need (what build 90 is)
- Build 90 = `main` at `74c53287` (the tested code) plus docs only. It carries 1.2.1 build 89 (round 2 and the two crash fixes) and the games with their design fixes. Not tried on a device by anyone before Pini.
- Still open from before (ledger and `docs/STATUS.md`, "Open now" A.10): I-32 and I-49 (search screen before recording), I-37 (max speed shows a dash), I-1 part 2, the white thumb ring, the AX2 recording title wraps, and from the games review: IY3 (the turn chip, needs a shared key and an Android change: ask the manager), IE4, the AX2 header chip of the games page.
- Crash hunt hardening for I-57 and I-58 (GUDI-IOS-2 and 4) is on `claude/ios-crash-hunt` (`f9b59bba`), NOT in any build. Do not merge it; ask the manager if Sentry shows the crash again on 1.2.1 or 1.3.0.

## For every fix Pini sends
1. **Write it first** as a ledger row (`I-n`, date, Pini's words in Hebrew in quotes, one English line of what it means, type: bug, text, parity, design, idea), push, then **echo it back** in one or two plain Hebrew lines. Hebrew only in replies to Pini, never Hebrew and English in one sentence.
2. **Route it:**
   - Small bug, text, rule or logic: fix it yourself on `claude/ios-fixes-round3` (from `main`), push after each fix, mark the row FIXED-BRANCH with the SHA.
   - Visual precision, motion or a new look (anything that changes how a screen looks): do not build it. Mark the row DESIGN and send the manager one line (`session_01SJ69hvPgsv988fpVSzFq8z`); the manager decides: canvas first, Pini approves, then an Opus builder.
   - A parity gap with Android (`docs/PARITY.md`): fix to match Android if small, else tell the manager.
   - An idea for later: row IDEA and one line in `docs/ROADMAP.md`, small items.
3. **Reconcile** before every build the manager asks for: every row has a state and nothing Pini sent is missing.

## Rules
- English everywhere except replies to Pini. Product text in four languages via `i18n/strings.json` (never run a generator with that file as its output: outputs go to the scratchpad); `python3 i18n/check.py`; no duplicate keys.
- There is no Swift compiler here. The `iOS` run on GitHub is the first compile: after a push read only the failing step or the FAIL lines, do not poll, do not download full logs.
- Any push to `main` that touches non-docs files makes the last full `ios.yml shots=all` run stale (the TestFlight same-code gate). You push only to your branch; the manager merges and runs the full gate. Nothing goes to Apple, TestFlight or any store without Pini.
- No new measurement events; names and results are never sent. Merge `origin/main` before every push.
- Update `docs/STATUS.md` with a log line of at most three lines when a batch is pushed; register nothing else.
- Keep context small: this session stops at about 200K tokens (CLAUDE.md rule 12): write the state into the ledger and tell the manager, a fresh session continues.
- Report to the manager at most 8 lines when Pini says the round is done: branch, head SHA, `iOS` run id, rows fixed, rows waiting and why.
