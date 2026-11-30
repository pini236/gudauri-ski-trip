# DevOps task: the pre-store QA of the Android redesign (Pini wants to upload to Google Play as soon as it is safe)

You are a new DevOps session for this one task (the old DevOps session is past 700K tokens and is replaced, CLAUDE.md rule 12). Read first: `CLAUDE.md`, `docs/STATUS.md` (the DevOps row, the log of 25 to 30.11),
`docs/OPERATIONS.md` ("רשימת שחרור: לפני כל העלאה לחנות"), `docs/CI-AUDIT.md`, `app/android/qa/README.md`, `.github/qa-parts.tsv`, and `design/redesign/review-release.md` (the design reviewer's release-readiness pass of 26.11).

## The rule (architect, 25.11.2026)

Before every store upload: a manual run of **all** `android-qa` parts, including `redesign*` and `storesmoke`, **green on the same commit the `.aab` is built from**; a red part blocks the upload until it is fixed or Pini explicitly waives it. The store gate (`tools/check-android-store.sh`) and the `android-store-smoke` job run as usual.

## What to do

1. **Early run now (triage only).** Create the branch `claude/prestore-qa` at the current `main` head and dispatch `android-qa` with `scenario=all` on that branch (a branch run does not hold `main`'s concurrency group; `gh api -X POST repos/pini236/gudauri-ski-trip/actions/workflows/android-qa.yml/dispatches -f ref=claude/prestore-qa -f 'inputs[scenario]=all'`).
   Read only the failing steps and the FAIL lines; download a screenshot only to confirm a verdict.
2. **Classify every red part:** (a) a stale script (the UX pass of 27.11 removed or renamed things the old scripts tap, e.g. the village row "ערב בבקתה", the dock words), (b) a real app bug (give the shot, the log line and the file), (c) infrastructure (the emulator that vanishes while the day is drawn, the runner out of memory: find the cause in the system log, `dmesg`, the emulator config; fix it in the workflow), (d) a threshold that is too tight (the `redesign2` film 99th percentile 2050 against 2000 ms: say whether the number is real or noise, and propose the threshold with the evidence).
   You may fix (a), (c), (d) yourself: the pipeline is yours; for `app/android/qa/run.sh` register the row in the STATUS table first and keep each fix minimal. (b) goes to the manager, never fixed here.
3. **The final run.** When the manager tells you the final `main` SHA (after the Kobi fix is merged), run `scenario=all` again on a branch at exactly that SHA, and report the tally. Note: the `kobi` part is manual and not in `all`; run it too.
4. **Write `docs/handoff/2026-11-30-prestore-qa/RESULT.md`:** the SHA, one table (part, result, cause class, owner, what was done), what is waived and needs Pini's word, and a plain recommendation: upload yes or no.

## Rules

English everywhere. Report to the manager session `session_01SJ69hvPgsv988fpVSzFq8z` in at most ten lines after the early run, and again after the final run. Do not poll a run: continue other work and check once. Do not touch app code or the live services. Sonnet, medium effort.
