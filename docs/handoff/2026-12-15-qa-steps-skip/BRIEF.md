# Android QA steps that skip silently (ledger P-16), 15.12.2026

Context only; the way is yours.

In `app/android/qa/run.sh` the season, menu and "discover" steps are written as `waitlog ... && { ... }`: when the log line they wait for never comes, the step is skipped without a word and the run stays green, so it proves nothing. Found when the menu tile height assertion (ledger P-4) did not run in a green `android-qa` redesign run. Earlier today `run.sh` also defined `core`, `redesign` and `redesign3` twice (bash keeps the later one); check that nothing else is dead.

**Wanted:** a step whose log line does not come must show itself: a visible `SKIPPED` line in the log and, for the steps that carry an assertion, a failure. Then one `android-qa` redesign run on the branch showing the menu height assertion actually ran and passed (or fails for a real reason, which you report).

**Limits:** `app/android/qa/` only, no app code, no strings. Branch `claude/qa-skip-visible`; the manager merges after the run. Do not change what passes today for a good reason: if a step is meant to be optional, mark it so. Model Sonnet, effort medium; close the session when done.
