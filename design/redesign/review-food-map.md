# Food screen and "+ meetup": design review

Design reviewer, 30.11.2026. Branch `claude/android-food-map` @ `7655da3f`, android-qa run 46435111031, part `redesign3`, shots 03 to 07. Against boards `FM00`-`FM17` and `design/handoff/2026-11-30-redesign-food-map/`. Read only.

## Blocker

- **F1. The "בכפר" tab (shot 03).** The 16 village pins float on a blurred, over-zoomed snow surface with no buildings, streets or names. A user cannot tell where any place is. The handoff says this tab keeps the approved village picture (FD), with the buildings and roads seen in the village view (shot 01). Either the village picture is not drawn under the food sheet, or the shot was taken before it loaded. If it is timing, one shot after the picture settles closes it.

## Fine, matches the boards

- "על ההר" tab (04): a low sheet at peek over a free live mountain, pins on the camera, tabs "בכפר · 16" and "על ההר · 9" (the split now matches `places.json`), back at the start corner, compass at the end corner, no top pill, switch or Kobi tag.
- Panned (05): the mountain moves above the sheet, and the pins follow it.
- Half (06): list of the nine mountain places, the "where am I" button above the sheet.
- Place card (07): the selected pin grows with its name, the card has "ניווט", "שיתוף" and X.

## Not verified

- **"+ מפגש" on the group tile:** no shot. The QA user is a guest (shot 02), so the button is correctly absent. A shot as a group member is needed.
- The two village pins cut at the right edge (known, the builder is fixing it); night; English; large text.

## Verdict

**NO-GO** until F1 is shown fixed (or shown to be timing), and one shot of the "+ מפגש" pill as a group member.

## Re-look, `6b565f5a` (run 46448070275, `redesign3`, shots 03, 06, 07), 30.11.2026

**F1 fixed. GO.** The "בכפר" tab now shows the village picture under the peek sheet: roads, lifts, buildings, the 16 pins on their buildings; no pin cut at either edge or left under the sheet (03). Mountain tab, half sheet and place card unchanged and fine (04, 06, 07).

- **The ~1.5x scale (builder's question):** acceptable as is. The buildings and pins stay sharp enough to read; only the snow below the village is soft, and a band above the sheet would waste the free space the design asked for.
- **Nit, not new:** the picture's own baked names (Georgian building names, "Gondola Tickets") sit next to the pins without a frame and touch them. They come from the village picture (seen in the 25.11 review), not from this change. For the designer's list.
- **Not verified:** the "+ מפגש" pill as a group member (unit test only; one shot in the next QA run is enough, not a hold), night, English, large text.
