# Store images for the launch: iPhone and Google Play

Asked by Pini on 8.12.2026 (the plan of 8.12: store images run in parallel; the games come last). Sonnet, medium effort.
Branch `claude/store-images-relaunch`. **Nothing is uploaded to any store and nothing is pushed to `main`** (the build-85 same-code gate; the iPhone shots run from the branch).
Background: `docs/handoff/2026-12-06-promo-launch/STORE-NOTES.md`, section 4.

## A. iPhone (`app/ios/qa/store/store.txt`, `ios-store-shots.yml`)

1. Re-shoot the whole set from current `main` (build 1.2.1 and the games port): he, en, ru, the two Apple sizes in the file header.
2. Scene 08 (games) is outdated: replace it with the new games page (look at `app/ios/qa/shots/games-review.txt` for the working routes).
3. Add the three scenes the notes say are missing and good: the menu, the ski pass page, the recording card.
4. **Yaniv table and the Yaniv reveal scenes are added to the list but shot LAST**, after the manager says the card art is final (an illustrator is drawing new court figures; a shot taken now would be redone). Write the scene lines now, mark them `# WAIT art`, and do not run them.
5. Result: a contact sheet (one image per language) on an artifact for Pini to choose, ten per language at most (Apple's limit). Look only at the contact sheet and at any scene that looks wrong.

## B. Google Play

1. The five images in `design/round9/export/store/` date from 2.10.2026 (before the redesign). Find how they were made (`design/round9/`, `docs/PLAY.md` line 158, the Play listing languages) and say in one paragraph what the repeatable way is now.
2. Produce a new candidate set of five to eight phone images from the current preview build with the `android-qa` emulator (a part or a scene list; `android-store-smoke.yml` and `app/android/qa/` show what exists). Same screens as the iPhone set where the app has them: the mountain, the "now" sheet, lifts status, a meetup, the group, the games page, the day recording. Languages as the listing has them.
3. Same rule: the games table shots wait for the art. Candidates on an artifact for Pini; no upload.

## Rules

Registered row in `docs/STATUS.md` (the manager wrote it). When done: a log line of at most three lines, the report in this folder (`REPORT.md`, at most one page), and tell the manager in at most ten lines. Do not run a full `ios.yml shots=all` or `android-qa` (the manager runs those on the final SHA). Stop at about 200K tokens.
