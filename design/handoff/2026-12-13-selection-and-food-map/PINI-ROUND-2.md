# Pini's answers on the canvas page `sel` (13.12.2026) and the changes they ask for

From the manager session. Pini looked at the page (https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2, `SF00` to `SF13`) and wrote two points. Everything else on the page is NOT yet answered (the lift look, the default chip): do not treat it as approved.

## 1. The run shelf, Kobi (L-2): go to that side of the mountain

Pini (Hebrew, as sent): "when you get to the Kobi run it should show the run itself, meaning move to that side of the mountain."

- Kobi is a run (not a lift, not a side tag). Arriving at it by the shelf must show the run itself on screen, which means moving to the other side of the mountain (the Kobi side), not only highlighting it.
- The board `SF6` says "switch to the live model inside the flight". Check how the app really handles the two sides (the picture stage has faces, and the "צד Kobi" tag exists on the mountain screen: `PictureStage.kt`, `LiveMountain.kt`, and the iPhone `PictureStage.swift`, `LiveStage.swift`). Redraw the behaviour as "the view crosses to the Kobi side" in whichever way the app really does it (switch of face, or live model, or both), with how the transition looks, how the user learns which side they are on, and how they get back. Update `SF5` to `SF8` and the README text.

## 2. Food (L-1): the "Village" chip keeps a movable map, village in focus

Pini (as sent): "for food, when you filter only the village there should still be movement, only that what is in the village is in focus and the rest is not, or the designer has other solutions."

- With the "Village" chip the map must stay movable (pan, zoom, turn) like with "All". The village places are in focus (full pins, readable names, tappable); everything else is quiet (dimmed or smaller, not hidden or not tappable, your call). The camera starts framed on the village but is free.
- Draw this, and give one or two other solutions if you see a better one (for example the village list on the sheet with the mountain places as small quiet dots, or a soft veil over the part of the map outside the village). Recommend one. Update `SF9` to `SF13` and the README text; the "Mountain" chip should follow the same rule (mountain in focus, the rest quiet), and "All" shows everything in focus.
- Keep the rest as it was: chips instead of tabs, counted clusters, the village picture off this screen.

## Rules and output

Design only, same rules as the first brief (`docs/handoff/2026-12-13-launch-feedback-selection-design/BRIEF.md`). Edit the same canvas page `sel` and the same handoff README (add a "Round 2" section at the top: what changed and why); keep the earlier boards unless they are now wrong. Register your row in `docs/STATUS.md` before starting and free it at the end, push docs to `main`. Then send the manager one message of at most 8 lines with what changed and the questions that remain for Pini (the lift look and the default chip are still open). Do not message Pini, do not start builders.
