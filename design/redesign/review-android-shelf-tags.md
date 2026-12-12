# Design review: Android shelf tags

Reviewer: design reviewer session, 2.12.2026. Read only, no code changed.
Branch `claude/android-shelf-tags` head `1a5ec6a5`, run `android-qa` redesign 46769956234. Shots 45, 49, 51, 52.

## Verdict: GO (one small fix, not blocking)

- **Tag on its own run (Pini's bug): fixed.** 52: the "Tatra 1" pill sits on the leftmost long run with its dot on the line; 51: "Tatra 2" on its own line; 45 and 49: "Baby" on the green run.
- **Under the shelf: fixed.** 49: the run line and the rank disc pass under the shelf card and are cut at its edge; nothing draws over the cards or the chips.

## Fix (small, can follow)

- **T1. Rank discs on top of each other.** 52: disc 5 covers most of disc 1 where the two runs start at the same station, so "1" (the selected run) cannot be read. Draw the selected run's disc last (on top), and when two discs are closer than one disc width, push the later one along its own line by one disc.
