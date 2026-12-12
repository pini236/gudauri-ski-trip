# Part 1: sheets and detents (board IP1)

**Adapts:** RK (run card), SV/SL (shelf), UX part 1 (menu), people, lifts and station, day dialogs (X01, X02), trip form.

## Rule

On the mountain the sheets are **ours** (custom SwiftUI views over the stage), drawn exactly as the approved Android boards. Forms and pages use the **system**.
Why ours on the mountain: the run card floats with its neighbours peeking and swipes sideways; the shelf grows out of the runs button; the stage reframes under each sheet; none of that is possible with `.sheet`/`presentationDetents`.

## iPhone details of our sheets

- **Grabber:** 36 x 5, radius 2.5, `ink2` at 42 percent, 6 from the top (the system size).
- **Floating:** a sheet at its resting height sits 8 pt from the sides and the bottom (the run card 18, as approved). Top corners 28 (approved); bottom corners concentric with the display: 55 - inset (47 for 8, 37 for 18). iOS 26: `ConcentricRectangle`/`.containerConcentric`; iOS 17-18: a fixed radius by the same formula.
- **Full height:** when pulled to full (run card open, group long lists) the sheet becomes edge-attached: left/right/bottom 0, top corners 28, bottom 0, content padding bottom 34 (home indicator).
- **Content bottom padding:** 26 in a floating sheet (indicator at 8 to 13 from the screen edge), so the last button clears it.
- **Motion:** follows the finger 1:1; release with the Android rules (`PullRules.settle`: a third of the height or 900 pt/s closes, 40 up opens); settle with `.spring(response: 0.35, dampingFraction: 0.86)`; above the top it rubber-bands (a third of the pull, at most 48). Reduced motion: no spring overshoot, 200 ms ease-out.
- **Inner scroll:** the sheet moves down only when the inner `ScrollView` is at its top (as `PullRules.takes`).
- **Background interaction:** as in the table: the mountain stays live above the run card, the shelf and the station; the menu, group and dialogs dim it and a tap on the dim closes (not X01).

## Which is which

| Surface | iPhone | Heights | Dismiss | Mountain behind |
|---|---|---|---|---|
| Run card | ours, floating 18 | low card (content) · open (top 124, edge-attached) | drag down | live above the card |
| Shelf (runs) | ours, out of the runs button | one, by content | drag down, the button | rises 120, stays full |
| Menu | ours, floating 8 | one, by content | drag down, tap above | dimmed; tap closes |
| Lifts and station | ours, floating 8 | one; list scrolls inside | drag down | live |
| Group | ours, floating 8 | head at 254 on every tab; scrolls inside | drag from the head | dimmed |
| Food and drink | ours | per FM (pending Pini) | drag down | per FM |
| Ski day sheets (standing, near a lift) | ours, floating 8 | one | as Android | live |
| X01 "היום נקטע" | ours, no grabber | one | **never** (only its two answers); `interactiveDismissDisabled` equivalent | dimmed, tap does nothing |
| X02 "לפני ההקלטה" | ours | one | drag, tap above | dimmed |
| Trip: date, time fields | **system** `.sheet`, `presentationDetents([.height(…)])`, native picker (part 6) | by content | drag, "ביטול" | the trip page |
| Group member actions | **system** `Menu` (as today) | - | tap outside | - |
| Share | **system** `UIActivityViewController` (as today) | medium, large | drag | - |
| Settings, account, about, language, sign-in pages | **pushed pages** (part 2) | full | back button, edge swipe | - |
| Story player | full-screen cover | full | swipe down, X | - |

Not changed: heights, paddings, contents and texts of the approved boards.
