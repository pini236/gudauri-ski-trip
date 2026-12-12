# Branch cleanup list (2.12.2026)

`merged-branches.txt` has 52 remote branches, one per line. Deleting them loses nothing: every one is an ancestor of `main` (all its commits are in `main`), its last commit is older than 24 hours, it has no open pull request, and no STATUS row marks it as active.

Kept on purpose (do not delete): `main`, `preview/*`, `claude/fervent-carson-sukay8` (the manager session's own branch), `claude/prestore-qaretry` (STATUS says it waits for the Android upload), every branch merged in the last 24 hours (`claude/ios-i10`, `ios-i11a`, `ci-sentry-dsym` and the like: delete them in a day or two), and every branch NOT merged into `main` (225 of them, including `claude/android-film-memory` and `claude/ios-fontlab`: they may hold unmerged work, to be reviewed one by one).

How to delete (Pini, on the Mac, in the repo folder):
```
git pull
git push origin --delete $(cat docs/handoff/2026-12-02-branch-cleanup/merged-branches.txt)
```
The cloud session cannot delete branches: the environment proxy refuses both the GitHub REST path and the web path.

## Added 2.12.2026 (share preview)
- `claude/share-preview-wide`: DEBUG-only wide QA routes for the share image. **Must never be merged to `main`**; delete in the cleanup.
- `claude/share-preview-r38` and `preview/share-preview-r38`: merged into `main` as c4955c6a; delete after the live `/app` check passes.
- `claude/vercel-ignore-docs` (DevOps, c0f8df41): the Ignored Build Step proposal, never merged and not needed after decision 93 (no automatic deployments); delete in the cleanup.
