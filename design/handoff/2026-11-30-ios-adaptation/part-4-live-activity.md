# Part 4: lock screen and Dynamic Island (board IP4)

**Adapts:** L05 (schema of the lock screen, approved in round 4) and the ski day screens. Today `app/ios/LiveActivity/GudiLive.swift` shows live speed and max and has no button: replace.

## Content (`DayLiveAttributes.ContentState` gains what is needed; the architect reviews the contract)

- **Descending:** header "Gudi · מקליט · 51:50" (red dot, the clock is `Text(timerInterval:)`, not pushed); the run sign (plate colour, official number) + name + "כנראה" chip when not certain; line "ירידה 4 · מרבית היום 68.3 קמ״ש"; button "סיום". **No live speed anywhere outside the app.**
- **On a lift:** header "Gudi · על הרכבל Shino · עוד כ-5 דק׳" (minutes = the lift's ride time in the data minus the time on it, an estimate); purple line "הירידה שהרגע עשית"; sign + name + the descent's small line; "67.7 קמ״ש · 3:39 דק׳ · 535 מ׳ למטה"; "סיום".
- **One descent, ended by itself at the bottom:** header "Gudi · ירידה אחת · נשמרה" with a green check; sign, name, line, the numbers; no button. `ActivityUIDismissalPolicy.after(15 minutes)`; a tap opens the descent card.
- **Whole day stopped:** the activity ends immediately (`.immediate`); the end screen is in the app.
- Updated by the app only (no push), on activity changes (descending → lift → descending), not every second.

## Layouts

- **Lock screen:** one card, 14 from the sides, radius 24, dark tint `rgba(14,22,38,.94)` in both modes (readable on any wallpaper); text white; "סיום" a red capsule 36 high.
- **Compact:** leading = red dot + the run sign (on a lift: dot + lift icon); trailing = the clock. In Hebrew leading is the right side.
- **Minimal** (another activity holds the island): a red ring with a stop square.
- **Expanded:** the lock card's content in the island's 371 width, radius 44: sign, name, chip and the clock on the first row; numbers + "סיום" below.
- **"סיום":** a `Button(intent: StopDayIntent())` (`LiveActivityIntent`), stops and saves without opening the app. Architect review (rule 11) and the Apple Live Activity id/profile are prerequisites (APPLE.md 5.9).
- **Inside the app** the system does not show our own activity in the island; the time stays in the record button of the bar (RX3). Nothing in the app sits under the island (part 8).

## Strings

New (content): "ירידה {n}", "מרבית היום {v} קמ״ש", "עוד כ-{n} דק׳". Existing: `app.rec_now`, `app.rec_probably`, `app.rec_stop`, `app.rec_on_lift`, `moment.last_descent.title.1`, `app.run_saved`.
