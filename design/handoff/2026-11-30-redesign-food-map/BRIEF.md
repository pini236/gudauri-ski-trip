# Brief for the designer: the food screen with a mountain you can move, and the meetup entry (Pini, 27.11.2026)

Canvas first (rule 7), Pini approves, then one builder. Tool chain: the last section of `design/redesign/README.md` and the newest tools in
`design/redesign/tools/` (`dp_boards.py`, `sm_boards.py`). The approved food screen is the `FD` boards and `design/handoff/2026-11-26-redesign-ux-pass/part-4-food.md`.
Pini's screenshot: `docs/handoff/2026-11-30-pini-reports/food-screen.jpg` (tab "על ההר · 25", the mountain behind the sheet, two pins visible).

## P.27, the food screen: the mountain must be movable

Pini: "I would like to be able to see the mountain and move it, to see where the food places are. Right now it is stuck, like in the picture, and I cannot see anything."

What the code does today (`app/android/app/src/main/java/io/github/pini236/skiapp/redesign/LiveFood.kt`):
- The "על ההר" tab lists 25 places over a sheet 396 dp tall (about 47 percent of the screen); pins are drawn only when they fall in the strip above the sheet, so
  most of the 25 are off screen. The full-screen layer over the mountain is a scrim, so the mountain cannot be panned, zoomed or turned. The "בכפר" tab (village picture) has 0 places today.
- The mountain behind is the picture or the live model, whichever the user chose. The picture cannot pan; places beyond the ridge are not on it.
- A bug found in the same screenshot, already fixed in code (30.11): the picture/live and where-am-I buttons, the "צד Kobi" tag and the top pill showed over the sheet.

Questions to answer in the boards (day and night, Hebrew and English, with a recommendation):
1. How does the sheet let the mountain be used: a lower resting height (a "peek" with the first row and the tabs) that the user drags up, or a smaller fixed sheet, or the list
   as a strip of cards over the mountain (like the runs shelf)? The pins must follow the camera while it moves; the list scrolls on its own.
2. What frames the mountain when the tab opens: all the food places at once (fit to pins), then free movement. Choosing a row or a pin frames that place above the sheet.
3. Picture or live: places outside the picture cannot be shown on it. Either the tab always uses the live model (the "live for a moment" rule of Z05, then back), or the picture
   gets pins only for what it shows. Pick one; say what the user sees and what the switch does here.
4. Which map controls stay on this screen (where-am-I is useful to find food near you; compass; the picture/live switch probably not) and where they sit so they never touch the sheet.
5. The back button must not sit on the top pill (it did on the countdown ring); decide the top of this screen.

## P.28, "create a meetup": easier to find?

Pini: "Maybe I should put the option to create a meetup somewhere as accessible as the other abilities in the menu, or maybe I just did not see that it is already accessible."

Entry points today: the station sheet's "נפגשים כאן" (`LiveLifts.kt:225`, shown when you open a lift station), the group sheet's meetups tab (`LivePeople.kt`), and the village pin
"מפגש" (`LiveVillage.kt:229`). The menu (`LiveMenu.kt`, the UX pass part 1) has a trip tile, six tiles with live lines and a footer, and no meetup tile.
Board two or three options (a menu tile with a live line such as the next meetup or "קבעו מפגש"; a button inside the group tile's sheet; leave as is and teach it with a first-run hint)
and recommend one. A meetup is a station, a time and a share to the group (`LiveMeet.kt`); do not invent new meetup features. The group is a gated feature (sign-in), so say what a guest sees.

## Output

Boards `FM00` onwards in the canvas (page "מסך האוכל והמפגש"), a handoff folder `design/handoff/2026-11-30-redesign-food-map/` (parts for the builder, the strings list for the content session
`session_019k19PuDmyzecDEFv7DGcdx`), a `docs/STATUS.md` row and log line (max three lines), and a report to the manager session (`session_01SJ69hvPgsv988fpVSzFq8z`) in at most ten lines. Anything
that touches the shared `Stage` interface (the mountain's camera while a sheet is open) goes to the architect (`session_01JUxNys6FzfkFTAFyHbWLCkMg5M`) before code, not before the boards. English everywhere except
the product text and the replies to Pini, which go through the manager.
