# iOS: new trip form and new group in the new design (branch claude/ios-trip-group)
Items:
- I-14: the first row ("פתיחה") of the trip-pass sheet, and the season sheet, open the OLD `Trip/TripFormScreen.swift` (`ShellSheets.swift:53,49`, `model.go(.trip)`). Android opens `LiveTripForm` (`LiveTripForm.kt`). `LiveTripPassView` and the place/flight/date sheets exist on iPhone, the full form does not.
- I-20: "create group" opens the OLD `Group/AdminScreens.swift` `NewGroupScreen` (`ShellSheets.swift:63`, `MeView.swift:141`). Android has `NewGroupScreen` in the people layer (`LivePeople.kt:951`, `PLayer.NewGroup`).
Build both in the new design from Android and re-point the entries. Keep the data and server calls as they are (contract `server/CONTRACT.md`; no contract change).

## Rules
- Read `CLAUDE.md`, `app/ios/CLAUDE.md`, your Android reference file and the map `docs/handoff/2026-12-03-ios-fixes-old-screens/MAP.md` (on branch `claude/ios-old-screens`; read it with `git show origin/claude/ios-old-screens:docs/handoff/2026-12-03-ios-fixes-old-screens/MAP.md`). Ledger rows: `docs/handoff/2026-12-03-ios-feedback/LEDGER.md`.
- These are parity builds: the Android screen is already approved, so build the iPhone version to match it (layout, behaviour, text keys from `i18n/strings.json`, four languages); no new design decisions. Where Android leaves something open or the iPhone needs a different pattern, list it for the canvas instead of inventing.
- Branch only, never push to `main`; do not edit `.github/workflows/`; nothing goes to Apple. CI `ios.yml` runs on push: read only the failing step, do not poll. Other builders edit `Shell/ShellView.swift` and `ShellSheets.swift` (shelf, exits, old-screens): keep edits there to the minimum entry re-pointing.
- A visual build needs the design reviewer (`session_017QrNw7nFaumJ4hZW4rcMnk`, `design/redesign/REVIEW.md`) before merge; the intake session arranges it.
- Do not edit the ledger or STATUS. Report to the intake session `session_017QrNw8mQWfB26HS1F2HSfK` in at most ten lines (ids, branch and SHA, CI, open points), then stop.

