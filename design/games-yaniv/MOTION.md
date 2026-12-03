# Yaniv: the motion spec (3.12.2026)

The reference is the prototype (`prototype/src/game.js`, `style.css`); this table is what it does, so three builders can match it without reading the code.
Budget: 60 frames per second on a mid-range phone. Everything moves by transform and opacity only; no blur, no backdrop filter, no layout animation.

## Curves

| Name | Curve | Use |
|---|---|---|
| **land** | `cubic-bezier(.2, 1.25, .35, 1)` | anything that arrives and settles: a card into the hand, a throw onto the table, a button appearing. About 6 percent overshoot. |
| **out** | `cubic-bezier(.2, .8, .2, 1)` | anything that travels: deals, the stamp flying up, sheets |
| **in** | `cubic-bezier(.6, 0, .9, .4)` | anything that hits: the slapdown, the Assaf stamp. It accelerates into the table and stops dead. |
| linear | | the slapdown bar, the flash, the dim |

Compose: `tween(durationMillis, easing = CubicBezierEasing(...))`; a spring (`dampingRatio 0.62, stiffness 380`) is an acceptable stand-in for **land**. SwiftUI: `.timingCurve(...)`; `.spring(response: 0.3, dampingFraction: 0.62)` for **land**. The site: the same cubic-bezier values.

## What stays still

The cloth, the route line, the seat labels and the number in the hand never move. Only cards, stamps, tokens and the lamp do. When a stamp lands, the table is the thing that does not move; that is why it reads as heavy.

## Every state change

| Event | What moves, in order | Length | Curve | Cost |
|---|---|---|---|---|
| Deal | each card from the deck to its seat, 48 ms apart, face down; then my five turn up left to right, 55 ms apart, and slide into sorted order | 250 per card; whole deal about 1.9 s for three players | out, then land | cheap (one layer per card) |
| The open card | from the deck to the middle, turning over on the way | 260 | land | cheap |
| Lift a card (tap) | up 24, scale 1.05, long shadow in | 180 | land | cheap |
| Cards that can join | up 9, no scale | 180 | land | cheap |
| Put a card back (tap again) | down, shadow out | 180 | land | cheap |
| A new choice (tap a card that cannot join) | old ones down and the new one up together | 180 | land | cheap |
| Long press (380 ms) | the best group that holds the card lifts together | 180 | land | cheap |
| The place to throw lights | dashed outline in, then a slow breath (1.2 s loop) | 200 | | cheap |
| Drag | the dragged card under the finger; the rest of the group follow at 90 percent with 60 ms lag; all tilt by 0.04 degree per point of sideways travel | live | | cheap |
| Let go below the line (84 points, or slower than 0.55 points/ms upward) | back to the hand | 180 | land | cheap |
| Throw | the group flies to the middle and fans (25 points apart, 4 degrees each); the previous throw slides up 56 and shrinks to 0.78; six specks of paper dust | 230; the sound and haptic on frame 200 | land | cheap |
| What may be taken | the deck's top card and the takeable cards get a breathing ring (1.1 s loop); takeable cards also rise 5 | ring only | | cheap |
| Take | the card to its sorted place in the hand, the others make room; a ring on it fades over 1.1 s | 260 | land | cheap |
| End of my turn | the old throw sinks under the new one and dims; my hand drops 8 and dims to 60 percent | 260 | out | cheap |
| A bot thinks | a ring in its colour breathes around its label | 0.4 to 1.5 s by personality | | cheap |
| A bot throws | cards from its fan to the middle, growing and turning over | 300 | out | cheap |
| A bot takes from the table | the card to its seat (shown face up for 240 ms so everyone sees which), then into the fan | 300 + 240 | out | cheap |
| A bot takes from the deck | a back from the deck into its fan | 240 | out | cheap |
| Tap during the bots | every running motion finishes at once and waits are skipped until my turn | 0 | | |
| Slapdown window | the drawn card hangs over the hand (scale 1.16, tilt -4), glowing; the stamp `הדבק!` pops in; a bar empties | 220 in; 2,500 window | land; linear | cheap |
| Slapdown | the card hits the middle; 22 short lines burst outward, 12 specks; the place outline bumps 12 percent | 150 hit; 260 bump | in; land | cheap |
| Window missed | the card slides into the hand with the "new card" ring | 220 | land | cheap |
| Reshuffle (deck empty) | the buried throws fly back to the deck, a riffle | 320 | out | cheap |
| **The call** | see the next section | | | |
| Next round | rows fade, all 54 cards gather to the deck in nine waves 12 ms apart, a riffle, then the deal | 320 + deal | out | medium (54 layers at once, for a third of a second) |
| A sheet (pause, rules, table) | up from the bottom, scrim in; the game's clock stops | 340 | out | cheap |
| Setup to table | cross-fade | 350 | linear | cheap |
| End of game | the table fades, the winner's stamp, the standings, 80 specks if it is me | 350 | | cheap |
| Sort button | the hand re-orders in place | 260 | land | cheap |
| A lift speaks | a paper bubble pops from its label and fades after 1.9 s | 200 in, 250 out | land | cheap |

## The call, the reveal, Assaf: beat by beat

Times are from the tap on `יניב` (or from the moment a bot calls). Four players; add about 1 s per extra player.

| Time (ms) | Beat | Picture | Sound | Haptic |
|---|---|---|---|---|
| 0 | **The stamp leaves the thumb.** | The stamp flies from the button (or from the caller's seat) to the upper middle, growing from 0.5 to 1.16 and settling at 1.0, tilted 5 degrees. The seats, the deck and the pile fade; the lamp closes to the middle column (a dark vignette, 320 ms). | a rush of air; three rising notes | rise |
| 460 | It lands. | 16 specks in cream and amber. | a knock | |
| 880 | **The caller's hand.** | A row slides in under the stamp: seat mark, cards, sum. The cards fly into the row (30 ms apart), then turn up one by one, 100 ms apart; the sum counts with them and turns amber: the number to beat. | a wooden tick per card, rising with the sum | tick per card |
| about 1,900 | **Each other hand, around the table.** | Same, 135 ms per card. A hand that is higher than the call dims to half. | ticks | ticks |
| last hand | **The held breath.** | Before its last card: nothing moves for 560 ms. Then the card, 250 ms per card for this hand. | two low heartbeats | soft |
| +0 | *If the hand is equal or lower:* **240 ms of nothing.** | The count has stopped on the fatal number. | silence | |
| +240 | **Assaf.** | The red stamp comes from above the screen (from below, from my own side, when I am the one who caught the caller) at 2.5 times its size and hits the cream stamp in 180 ms, accelerating. On the hit frame: one shake (11 points, decaying, 340 ms), a warm flash (42 percent, 110 ms), 40 lines and 46 drops of red ink, the cream stamp knocked aside and half faded, **and the lamp swings on its cord for 1.7 s** (3.4 degrees, decaying). The catcher's row gets a cream frame and red-edged cards; the caller's row turns red. The catcher's seat mark sits on the corner of the red stamp. | the drum, then the low fall | slam |
| +1,060 | **The 30.** | A red `+30` leaves the stamp and lands on the caller's sum, which counts up in six ticks. | six ticks, the last louder | thump |
| | *If nobody caught the caller:* | The cream stamp swells once (1.2), 60 specks in cream and amber, the caller's row gets a cream frame. 900 ms. | four notes, rising, ringing | rise |
| +1,800 | **The stamp steps aside.** | It shrinks to 0.42 and docks at the top; the route slides down into the space where the seats were, with its numbers. | air | |
| then, per player | **The points ride.** | The row's sum becomes `+N` (or an amber `0`); a chip flies from the row to that seat's token (340 ms); the token runs along the route (280 ms + 13 ms per point, 1.1 s at most), its number counting. | wooden ticks climbing, a knock at the stop | thump for my own |
| | An exact landing | 260 ms pause, a burst of 26 specks, a bell, the token slides back down in 620 ms; the row shows the new total in amber. | bell, a falling slide, a knock | double |
| | Past the limit | The token stops at the peak and turns grey; the row dims. | a low fall | slam if it is me |
| end | **It waits.** | One dry line from a lift (a paper bubble), and the button `עוד סיבוב`. Nothing leaves the screen until the player taps. | | |

Rules of the sequence: it is never skipped and never shortened before the verdict; a tap during "the points ride" finishes the riding at once; an app switch freezes it and it resumes from the same beat; with reduced motion the same beats and pauses run with cross-fades (no flight, shake, flash, swing or particles), because the pauses are the drama.

## Effects budget

| Effect | Where | Particles | Notes |
|---|---|---|---|
| Lamp dust | always | 16 | off in reduced motion and when the battery saver is on |
| Paper dust | a throw | 6 | |
| Slap burst | slapdown | 22 lines + 12 | |
| Stamp specks | the Yaniv stamp lands | 16 | |
| Ink | Assaf | 40 lines + 46 drops | the only heavy effect; under one second |
| Clean call | nobody caught the caller | 60 | |
| Landing | exact landing | 26 | |
| Win | the end, when it is me | 80 | |

Never more than 90 particles alive. One canvas (the site), one `Canvas` composable (Android), one `Canvas`/`TimelineView` (iPhone); circles and short lines only.

## Where a platform is harder, and the cheaper equal

| Motion | Hard where | Cheaper equal |
|---|---|---|
| A card turning over in flight (3D flip) | SwiftUI: `rotation3DEffect` on 54 views is fine; Compose: `graphicsLayer { rotationY; cameraDistance }` is fine. The site: fine. | If a device drops frames in the deal: swap the face at the half-way frame with a scale-X squeeze (1 to 0 to 1) instead of a true 3D turn. |
| The uneven stamp edge | A live SVG or shader filter on a moving view costs frames everywhere. | Ship each stamp as a bitmap per language at 3x (about 14 images). The prototype's filter is only a stand-in. |
| The lamp swing | A large gradient layer rotating. Cheap on all three if it is its own layer. | On a weak device: swing 1.0 s instead of 1.7. |
| The screen shake | Compose and SwiftUI: an offset on the root of the game screen only, never the system bars. | |
| Shared-element flight of the stamp from the button to the middle | Easy on the site; in Compose and SwiftUI draw the flying stamp in an overlay layer and hide the button on frame 0. | |
| 54 card layers gathering at once | 320 ms of 54 moving layers: measure on the test phone. | Gather only the visible cards; the rest are already under the deck. |

## Reduced motion, large text, left hand

- Reduced motion (the system setting, or the game's switch): no flights (cards cross-fade to their new place in 120 ms), no shake, no flash, no swing, no particles, no breathing loops (rings are steady). All pauses stay.
- Large text: words and numbers outside the cards grow by about 25 percent (labels 16.5, buttons 22, sums 33); the cards do not change, their numerals are already 27 points.
- Left hand: the call stamp and the sort button swap sides; nothing else mirrors.
