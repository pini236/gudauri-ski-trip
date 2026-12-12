# I11a part 2: delete list

Rule from the brief: delete only files the audit marks superseded, and only when nothing reaches them. The audit (`docs/handoff/2026-11-30-ios-parity/AUDIT.md`) rarely uses the word "superseded"; the rows below are the ones that say the old screen is replaced.

## Proposed for deletion

| File | Audit row | Why nothing reaches it |
|---|---|---|
| `Gudi/Home/HomeView.swift` (`HomeView`, `HomeHead`, `HomeLink`, `HomeAction`, `PhaseChip`, `DayNightButton`, `LangTag`) | A-002 (iOS opens on the old home; the mountain is the opening screen, decision 67), A-100 | Its only user was the `else` branch of `GudiApp`, removed in part 1 (`54f47b1`). `grep -rw` for each type finds no other file. |

## Kept although now only HomeView used them (the audit does not say superseded; they are the source for redraws)

| File | Audit row | Note |
|---|---|---|
| `Home/Hero.swift` | A-100 (Pini gate: does the panorama survive) | `Pano` is used by the Descent and Snowball games; `Hero` by `GroupPage`/`JoinScreens`. |
| `Home/Pass.swift`, `Home/TripPass.swift` | A-104 (menu trip tile: redraw the existing pass), A-166 | Kept as the source of the redraw. |
| `Home/SeasonBoard.swift` | A-166 | Same. |
| `Home/Signs.swift` | none | `SignShape`/`SignColors` used by Meet, Map, Games. |
| `Home/LangSheet.swift` | A-112 | Used by `AboutScreen` and `ShellView`. |
| `Map/MapScreen.swift`, `Map/RunPanel.swift`, `Map/LiftPanel.swift`, `Map/Overview.swift`, `Map3D/*` | A-098, A-099, A-104, A-123 | The `.map` route still opens them; A-098 and A-508 say they must not be lost until the new stage covers them. |
| all of `Gudi/DayRec/*` | A-526 | The ski day is shipped; nothing there is old-only. |
| Sign in with Apple, meetup swipe-delete, `Reminders.sync`, group offline copy, `/j/` and `/join/` links, the games, `Bests.swift`, `ReplayScreen` | the brief's must-not-lose list | untouched. |

## Shot lists

`qa/shots/home.txt` is deleted (every line opened the old home; its `-` route now opens the shell, which other lists already shoot). Lines with route `-` in `a11y.txt` and `i1b.txt` stay: they now show the shell. Existing shots: sign in (`people-signin`), join link (`people-join`), a game (`games.txt`). No shot: meetup swipe-delete (needs a list with a meetup in it; listed in the report).
