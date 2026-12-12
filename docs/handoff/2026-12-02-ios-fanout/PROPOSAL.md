# Proposal (a): fan the iOS manual run out to three jobs (for the architect)

Status: proposal only, no code on `main`. A process change to `ios.yml`: needs the architect's review before merge (CLAUDE.md rule 11).

## Why
24 h measurement (`docs/OPERATIONS.md`, "iOS Mac runners: measurement of 1.12.2026"): a manual run (`workflow_dispatch`) has a median of 21 min and a worst case of 47 min, almost all of it in one job: build about 8 to 10 min, then the screenshot step (one cold launch of about 6 s plus the shot per line, up to 22 min for four to five lists), then the app tests (about 4 to 6 min). The queue wait is small (median 0.1 min, p90 5.1).

## Proposed shape (manual runs only; push and PR runs stay compile only, unchanged)
1. Job `build` (`macos-26`): select Xcode, XcodeGen, build for the simulator exactly as now, run the two gates (variant, no test bundle), upload `Gudi.app` as an artifact (about 20 to 60 MB, 1 day retention).
2. Jobs `shots` (`macos-26`, `needs: build`, a matrix of three): each downloads the artifact, boots a simulator, installs, shoots its share of the lists. Lists are split by line count (greedy, from `app/ios/qa/shots/*.txt`, the same `shots` input, the same blank-shot retry); each uploads `ios-screenshots-<n>`.
3. Job `tests` (`macos-26`, `needs: build`, parallel with the shots): the existing "App tests" step with its own derived data (its own compile of the test target, about 4 to 6 min), plus the progress line and the quiet-simulator step added on 1.12.2026.
4. Job `gather` (`ubuntu`, `if: always()`): merges the screenshot artifacts into `ios-screenshots` (same name as today, so builders and the reviewer notice nothing) and fails if a shot job failed.

## What does not change
No gate is loosened: variant gate, no-test-bundle gate, blank-shot retry, `!cancelled()` upload, 60 min job cap (each job gets its own cap, 25 min for shots). Signing, secrets and uploads stay out, as the architect's conditions on 30.11.2026 require.

## Expected gain, honest range
Manual run wall time from about 21 min (median) to about 12 to 14 min: build 8 to 10, then the longest of three shot jobs (about a third of the shot time plus 2 min boot and download) in parallel with the tests. Runs with four or five lists gain most (22 min of shots become about 8). The cost: Mac minutes go up (three simulator boots instead of one, about +4 to 6 min per run); minutes are free here. The free plan allows 5 concurrent macOS jobs; three shot jobs plus tests make four, so two manual runs at once would queue. Each extra job also waits in the same `macos-26` pool, so on a busy night (p90 queue 5 min, worst 10) the gain shrinks. Recommendation: three shot jobs, not five.

## Risks
- A shot that needs a fresh simulator state may behave differently when run in a different job than its neighbours (today they share one boot); the blank-shot retry covers the cold-launch flake only. Mitigation: lists are independent files already; one trial run comparing the shots of the old and new layout.
- Artifact hand-off of `Gudi.app` adds about 1 min.
- Needs `actions/download-artifact` and a matrix split script (about 30 lines of shell/python); both pinned by SHA like the other actions.

## Notes on (b) and (c)
(b) `macos-15` compile-only push check: the image has Xcode up to 26.3, not the pinned 26.6; it starts within seconds while `macos-26` can queue 7 min (probe run 46764129162). Only if the architect accepts an older SDK for a compile smoke test; it would not replace the `macos-26` job on `main`.
(c) Builders: 38 of 81 SHAs had both a push run and a manual run. For UI branches do the manual run only and push with `[skip ci]` in the commit message; push runs stay for rules-only parts.

## Decision needed (Pini, morning of 2.12.2026)
Whether it is still a bottleneck after the night; if yes, the architect reviews this and DevOps builds it on a branch with one comparison run before merge.
