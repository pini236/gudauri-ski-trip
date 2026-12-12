# Handoff: the food screen with a movable mountain (P.27) and the meetup entry (P.28)

Canvas version 102, page "מסך האוכל והמפגש (30.11)" (`foodmeet`), boards `FM00` (summary and questions), `FM1`-`FM10` (P.27), `FM11`-`FM17` (P.28).
Source `design/redesign/tools/fm_boards.py`. **Waiting for Pini.** Nothing here is built; the builder starts only after his answer (rule 7).
Measured in the design tool only, not on a phone. The mountain in the boards is drawn on the picture under the same camera; in the app it is the live model.

## P.27: the food screen

Today (`redesign/LiveFood.kt`): a 396 dp sheet over a scrim; the mountain cannot pan, zoom or turn; pins only in the strip above the sheet.

**Recommended A: a low sheet (peek) that is dragged up; the mountain above it is free.** (`FM1`-`FM4`, English `FM9`, `FM10`)
- Peek height 214 dp: grab, title "אוכל ושתייה", the two tabs, the first row and a fade into the second. Detents: peek 214, half 452, and the card height 176 when a place is chosen.
- The scrim goes. Above the sheet the mountain takes the normal gestures (pan, pinch, turn). Pins are attached to the camera (projected every frame), drawn only above the sheet's top edge. The list scrolls on its own.
- Opening the tab: the camera frames all the tab's places in the space between y 60 and the sheet top (fit to pins, 450 ms ease-out), then it is free.
- Choosing a row or a pin: the camera glides (450 ms) so the place sits in the middle of the free space, slightly zoomed in; the pin grows (`sel`) with its name; the sheet becomes the place card (name, kind, where, "ניווט", "שיתוף", X). X returns to the list at peek and keeps the camera where it is.
- Dragged to half: the camera does not move; pins under the sheet are hidden; the mountain above still moves.
- "איפה אני" (round 48, glass) rides 12 dp above the sheet's top edge at the end side and moves with it. A tap frames you and the nearest places, adds names to the pins in view, and sorts the list by distance. Without a location: as the existing where-am-I states (S04).
- **Picture or live (Q3):** the "על ההר" tab always uses the live model, under the "live for a moment" rule of Z05 (the picture cannot move and has no places beyond the ridge: Truso, Kobi). Leaving the screen returns to the picture if that was the user's choice. No switch on this screen.
- **The top (Q4, Q5):** back at the top start corner (52 dp from the top); the compass at the top end corner (a tap turns north up). Not on this screen: the top pill, the picture/live switch and the "צד Kobi" tag (the 30.11 fix already hides them over the sheet; here they are gone for the whole screen), so the back button never sits on anything.
- "בכפר" stays the approved village picture (FD). **Check:** the app shows "בכפר · 0" and "על ההר · 25", while `site/data/places.json` through the FD split gives 16 in the village and 9 on the mountain.
- Reduced motion: camera moves become a cut with a 150 ms fade.

Alternatives drawn: B cards in a strip over a full-screen mountain, with chips and a "רשימה" button (`FM5`, `FM6`); C a fixed 300 dp sheet (`FM7`, `FM8`).

**Architect before code:** the mountain's camera while a sheet is open (gestures through to the `Stage` above a sheet, a fit-to-points call with a bottom inset, projecting pins from the camera, the forced live mode). This is the shared `Stage` interface.

## P.28: the meetup entry

Today: "נפגשים כאן" in the station sheet (`LiveLifts.kt:225`), the meetups tab of the group sheet (`LivePeople.kt`), the village "מפגש" pin (`LiveVillage.kt:229`); nothing in the menu (`LiveMenu.kt`).

**Recommended A: a "+ מפגש" button on the "הקבוצה שלי" tile.** (`FM11`-`FM13`, English `FM17`)
- A 36 dp accent pill at the tile's top end corner (where the avatars were; the avatars go, the tile's line already carries the next meetup). Tap area 44 dp. Opens the existing meetup flow (`LiveMeet.kt`: station, time, share), nothing new.
- The rest of the tile opens the group sheet as today.
- Lines: a meetup is set: "נפגשים 13:00 · Goodaura" (exists, `app_vill_grp_meet`); a group without a meetup: "6 חברים · אין מפגש קרוב" (new).
- Guest or no group: no button (a meetup belongs to a group); the tile stays "הזמנת חברים לטיול" and opens the group gate.

Alternatives drawn: B a "המפגש הבא" strip under the trip tile, with the same button (`FM14`, `FM15`); C no change and a one-time hint on "מפגש חדש" when the group sheet first opens (`FM16`).

## Strings for content (`session_019k19PuDmyzecDEFv7DGcdx`), after Pini approves

| Key (proposed) | Hebrew | English | Use |
|---|---|---|---|
| `app.menu_meet_btn` | מפגש | Meetup | the pill on the group tile |
| `app.menu_meet_btn_a11y` | מפגש חדש | New meetup | screen reader |
| `app.menu_grp_no_meet` | {n} חברים · אין מפגש קרוב | {n} friends · no meetup yet | tile line (plural) |
| `app.map_north_a11y` | צפון למעלה | North up | the compass, screen reader |

Russian and Georgian by content. All other texts exist (`app_vill_food`, tabs, "ניווט", "שיתוף", "איפה אני").
