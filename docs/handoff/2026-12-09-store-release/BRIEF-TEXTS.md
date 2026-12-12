# Store texts and the step page for the games release (Sonnet, medium)

Branch `claude/store-texts-games`, docs only. Context: `PLAN.md` in this folder. Nothing is sent to any store.

## Write (in this folder)

1. `APPLE-1.3.0-PASTE.md`: what Pini pastes in App Store Connect for iPhone version **1.3.0**: What's New in **he, en, ru** (Apple limit 4000 characters; keep each short), the review notes (updated from `docs/handoff/2026-12-06-promo-launch/STORE-NOTES.md` and `docs/handoff/2026-12-03-ios-1-2-0-submission/PASTE.md`: the app now has games, they work offline and need no account, אליאס is Hebrew only, no new permission, no new data collected), the promotional text only if the story changed, the App Privacy label statement (unchanged: games results stay on the phone, `game_start` and `game_end` are in `docs/GROWTH.md` and inside the policy per the architect, 8.12.2026), the screenshot upload order (ten per language, the scene list comes from the store images session `session_017QrNw9ZGYKofeQAVrtGSY9`), manual and phased release.
2. `PLAY-RELEASE-PASTE.md`: Google Play release notes **he, en, ru** (500 characters per language), for everything since the last live version (read `docs/PLAY.md` and STORE-NOTES for what is live; changes since include the back control, the pre-season sheet, the new games page, Yaniv and אליאס with number wheels and results kept on the phone), the listing languages the console wants, data safety and content rating statements (unchanged, say why), and the image slots.
3. `CHECKLIST-PINI.md`: numbered steps for each console, in the order Pini clicks, with the choice "1.2.1 is still in review: wait, or cancel it and submit 1.3.0" explained in two lines. Build numbers and the TestFlight state are filled in by the manager: leave `BUILD` and `AAB_VERSION` placeholders.
4. A **single Hebrew step page as an artifact** (RTL, phone first, one copy button per paste block, the same order as the checklist; the earlier example is https://claude.ai/artifact/35Qp6DN7ZSiYJZuEg9TtXm). Load the artifact design guidance first.

## Rules

Texts follow CLAUDE.md: a native Hebrew speaker's Hebrew, clear and informative, short, not poetic; no explanatory fluff; what it is and what it does. The same in en and ru (the Russian read by Pini is not possible: mark ru as unread). Do not promise anything not in the build (the court figures are the existing drawn ones; no online rooms, no descent redesign). Do not read or write secrets. English everywhere except the product text and the step page.
Finish with a log line (at most three lines) in `docs/STATUS.md`, and at most ten lines to the manager (`session_01SJ69hvPgsv988fpVSzFq8z`). Stop at about 200K tokens.
