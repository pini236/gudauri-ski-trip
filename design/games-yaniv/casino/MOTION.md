# Yaniv, the card room: what moves differently (3.12.2026)

Base: `../MOTION.md`. Every event not listed here moves exactly as in the first design. The reference is the test copy (`../prototype-casino/src/game.js`, the branches behind `CLUB()`, and `club.css`).
The feel in three words: **riffle, flick, snap.** Coated cards on felt: they launch fast, glide to a stop on the nap, land a little askew, and click when they are turned or tucked in.

## One new curve

| Name | Curve | Use |
|---|---|---|
| **flick** | `cubic-bezier(.05, .7, .1, 1)` | a card or a plate launched across felt: most of the distance in the first fifth of the time, then a long glide to a stop, no overshoot |

Compose: `tween(ms, easing = CubicBezierEasing(.05f, .7f, .1f, 1f))`. SwiftUI: `.timingCurve(0.05, 0.7, 0.1, 1, duration:)`. **land**, **out** and **in** stay as they are.

## Every change

| Event | What moves, in order | Length | Curve | Cost |
|---|---|---|---|---|
| **Riffle** (every new round; the reshuffle when the deck runs out) | 1. the deck is cut: two halves slide 31 points apart and tip 10 degrees each way. 2. the halves fall into each other, one card from each side in turn, 8 ms apart, each card straightening as it lands. 3. the deck squares up with one press | 150, then about 430 + 95, then 130; about 0.9 s in all | out, in, land | 54 layers, transform only; fine on a mid-range phone, and the only moment all 54 move |
| **Deal** | each card is flicked from the deck, 44 ms apart, spins half a turn in flight and stops a little askew (up to 11 degrees at a seat, 4.5 in front of the player). The back reads the same either way up, so the half turn is dropped unseen after it lands | 210 per card | flick | cheap |
| **Picking up the hand** | the player's cards close into one packet, then fan open left to right, 38 ms apart, each turning face up with a snap | 130, then 210 per card | out, land | cheap |
| **Lift a card** | as before, and the card tilts 2.5 degrees; one foil glint crosses it | 180; glint 620 | land | the glint is one gradient layer per lifted card, moved by transform |
| **Throw** | the cards are flicked to the middle and glide to a stop, each up to 7.5 degrees askew and up to 3 points off its place; they keep that angle while they lie there | 300 | flick | cheap |
| **Take** | the card travels as before; as it is tucked into the hand it gives one snap (7 points up and 6 degrees, back to rest); one glint | snap 210, starting 170 after the take | land | cheap |
| **Yaniv is called** | the plate is slid from the thumb (or the seat) across the felt, turning from 16 degrees to its resting 5, and stops; no scale overshoot. The foil of the word catches the light once every 3.2 s while the plate is up | 540 | flick | one layer; the foil is a moving gradient inside the letters (in a build: a highlight picture masked by the word, moved by transform) |
| **Assaf** | the red plate comes down as before (180, in). On the frame it lands: the shake, the flash, the lamp **and its shade** swing together, and every card lying face up hops 9 to 15 points and settles | hop 300 | in, then land | at most 20 card layers hop; dust and sparks in ivory, brass and the deck's red, same counts as before |
| **Next round** | the cards are swept back to the deck as before; the riffle belongs to the deal that follows | 320 | out | |

## What does not change

The reveal's order and pauses, the held breath before the last card, the points riding the route, the slapdown window, sheets, buttons, every haptic (`../HAPTICS.md`).

## Reduced motion

No riffle movement (its sound and a 300 ms pause stay), no spin in the deal, no tilt or hop, no swing, no shake, no glint, no foil, no particles. Cards cross-fade to their new place. The order and the pauses of the reveal stay.

## Buildability

- Everything is transform and opacity on existing layers, except the foil of the word on a plate (a background position in the prototype; a masked highlight in a build).
- The felt's nap is an SVG noise filter in the prototype: ship one tile picture. The lamp shade is one small vector on the layer that already swings.
- No blur, no backdrop filter, no shader.
