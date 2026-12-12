# Design review: iPhone batch 8 (I7 food screen)

Reviewer: design reviewer session, 2.12.2026. Read only, no code changed.
Run 46787225194 (main `6717a479`), shots `food-*`. Compared with the food boards Pini accepted on 30.11.2026 (`design/handoff/2026-11-30-redesign-food-map/README.md`, A and A) and Android `LiveFood`.

## Verdict: GO on the screen's structure, with two fixes before Pini sees it on his phone

## Matches the boards

- **Peek sheet** (`food-peek-he-day`, `food-ru-day`): grab, title, the two tabs, the first row and a fade into the second; the mountain above is free.
- **Half** (`food-half-en-night`): full list with kind and place line and a chevron; the pins under the sheet are hidden.
- **Tabs and counts:** "on the mountain · 9" and "in the village · 16" (the 0/25 split is fixed), in he, en, ru.
- **Top:** back at the top start corner, compass at the top end (mirrors he/en); no top pill, no picture/live switch, no Kobi tag on this screen.
- **Place card** (`food-card-he-day`): the pin grows with its name, the card has name, kind, place, filled "Navigate", outlined "Share", X.
- **Menu** (`food-menu-pill-he-day`): food tile "25 places, in the village and on the mountain"; "+ Meetup" accent pill at the group tile's top end corner.
- **AX2** (`food-ax2-he-day`): title, tabs and first row grow and fit; the row text ends with an ellipsis, nothing overlaps.

## Fixes

- **FD1. The mountain is lit as night in the day shots.** `food-peek-he-day`, `-village-he-day`, `-card-he-day`, `-ru-day` have a light sheet (day) but a dark navy mountain. The live model takes its light from `Map3DEngine.setLight(date)` ("the app's day and night: now, noon or 22:00"); the run was at about 05:36 Gudauri time, so the food screen most likely passes the real clock instead of the app's day/night moment (day = noon). Pass the same moment the rest of the app uses; then the day shots must show the snowy mountain, as Android does. Check the film (`shell-film-he-day` in batches 5 and 6 was navy too; I missed it there).
- **FD2. Card zoom too tight.** `food-card-he-day`: the camera is so close that only dark terrain and one other pin are left; no run or station to say where the place is. The board says "slightly zoomed in": keep at least the nearest station and a run in view.

## Also

- **`food-ax2-he-day` shows the picture, not the live model** (sky, painted peaks). The board: the "on the mountain" tab always uses the live model. Confirm which mode the AX2 shot is in.
- **Known open from the builder, needed before release (not blocking this merge):** the village tab must be the approved painted village picture (today the live model zoomed on the village); where-am-I sort; the compass tap (north up); the group tile line (today "2027 · Gudauri"; the board: "{n} friends · next meetup" or "no meetup yet").
