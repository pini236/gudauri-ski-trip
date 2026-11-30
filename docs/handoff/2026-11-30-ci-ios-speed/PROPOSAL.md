# iOS CI speed: proposal for the architect (DevOps, 30.11.2026, before code, rule 11)

Area: `.github/workflows/ios.yml` only (branch `claude/ci-ios-speed`). Nothing is built yet.

## Measured today (runs of `ios.yml`, 30.11.2026, job times from the Actions API)
| What | Measured |
|---|---|
| `core` (GudiCore logic tests, Mac) | runs 1.5-2.0 min, but **waited 5.1 min** in 46443027053 and 46448859733, 15+ min queued in 46452504985, always behind the app job |
| `app` job, push (no screenshots) | 14.9-17.3 min: simulator build 10.3-12.5 min, app tests 4.9-5.0 min, XcodeGen 1.1 min |
| `app` job, manual (screenshots) | 22.0 min (46427684594) to **32.5 min** (46443027053): build 6.0-12.5 min (no cache), **screenshot loop 21.9 min** (127 launches x about 10 s, all parts' lists every time), tests 2.6 min |
| `app` job wait for a Mac | 0.1 min on a quiet hour, **10.1 min** (46435254886, 46443027053) when two or more iOS runs overlap |
| manual app jobs cancelled mid-run | 3 (46445712785, 46440081966, 46429396824): group `ios-<ref>` has `cancel-in-progress` for every ref but `main`, and a later push to the same branch cancels a running `workflow_dispatch` |
Reading: the repo is public, so Mac minutes cost nothing, but standard macOS runners are limited in number at once (GitHub's documented cap for the free plan is 5 concurrent macOS jobs; not measured here). Our waits of 5-10 min show the builders' branches and manual runs reaching it; the 2-minute logic job is the one that pays for it.

## Proposal (in the order of gain per effort)
1. **GudiCore tests on ubuntu** (leave the Mac queue; about 2 min saved of every push's wait, and no Mac used by the cheapest check). The package is already written for it (`Package.swift` header "also on Linux"; `canImport(Compression)` guard in `PeakContract.swift`; `FoundationNetworking` import). Needs: a Swift 6.0 toolchain on `ubuntu-24.04` (the `swift-actions/setup-swift` action pinned by SHA, or the `swift:6.0` container: a new third-party piece, so your review) and a check that the Linux test run covers `PeakContract` without `Compression` (decode may be skipped there). Keep the macOS `core` as a job that runs on `main` only, so the Apple build of the package stays tested.
2. **A `shots` input** on `workflow_dispatch` (names of lists, e.g. `stage` or `type,home`; default `all`, as today): the loop reads only those `app/ios/qa/shots/*.txt`. A builder's one-part check drops from 22 min of shots to about 1-3 min. 142 lines in 12 lists today.
3. **Concurrency by event**: group `ios-<ref>-<event>` (and `ios-<ref>-dispatch-<run_id>` for manual runs) with `cancel-in-progress` only for `push`; a push never cancels a manual run, a manual run never cancels a push. The cost is two runs on one branch at once on the Mac (more queue), which item 1 and 2 pay back.
4. **Cache** of the SwiftPM and DerivedData folders (`actions/cache`, key from `project.yml`, `Package.resolved` and the app's Swift file hashes, restore-keys by project): the build of 6.0-12.5 min should fall to about 3-6 min on a warm key; risk: stale products, so the key must include the Xcode version and the file hashes. Measure on two runs before it stays.
5. **Bigger or more Mac runners**: standard `macos-26` only on this plan. GitHub's larger macOS runners (`macos-26-large`, `-xlarge`) are billed per minute and need an organization plan; we are a user account on a public repo, so likely not available without a plan change. I have not found a price I can quote from here; Pini decides cost, and I would ask GitHub's billing page, not guess. I recommend not buying until items 1 to 4 are measured: after them a typical branch check is `core` on Linux (2 min) plus a Mac `app` job of about 8-12 min only when app files changed.

## Questions for the architect
- Item 1: is a Linux toolchain action acceptable (pinned SHA, as the other actions), or do you prefer the `swift:6.0` container image?
- Item 4: cache the simulator build products across branches (read from `main`'s cache), or only per branch?
- Item 3: OK that a manual run and a push of one branch may overlap?
