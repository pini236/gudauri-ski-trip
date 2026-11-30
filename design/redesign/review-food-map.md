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
