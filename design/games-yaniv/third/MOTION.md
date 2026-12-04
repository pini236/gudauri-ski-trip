# Midnight: what moves differently from the default (4.12.2026)

The default's motion spec (`design/games-yaniv/MOTION.md`) holds for everything else: curves, lengths, the deal, the throw, the slapdown, the call and the reveal. This table lists only what Midnight changes. Reference: `prototype-third/src/game.js` (`glint`, the Assaf moment), `night.css` and `fx.js`.
Budget: 60 frames per second on a mid-range phone. Only transforms, opacity and gradient offsets move; no blur and no layout animation.

| What | When | Length and curve | How | Reduced motion |
|---|---|---|---|---|
| **Foil glint** | a card turns face up, is lifted (picked or joined), or arrives in the hand (a take; the deal) | 620 ms (520 ms on a lift), ease in-out (quadratic). It starts with the card's own move, at 40 percent of its length | the foil's one band of light slides along the card's 58° axis, from -1.3 to +1.3 band widths, then rests at the middle. In a deal the cards glint one after another as they land | none: the band rests at the middle |
| **Fire flicker** | always, on the table | a 3.7 s loop, linear, 14 irregular steps between opacity 0.47 and 0.71 | the fire picture (screen blend) over the base picture | still, at 0.6 |
| **Sparks** (replace the default's dust motes) | always | 16 sparks, each rising 26 to 60 points per second for about 200 to 280 points, drifting right and twinkling, then reborn at the stove | the same 16-particle budget as the default's dust motes, from the stove at the lower left | none |
| **Light on the signs** | while a big sign (`יניב`, the title, the winner) is up | a 3.4 s loop, ease in-out, the band crossing once and resting | the foil word's gradient moves across it | still |
| **Assaf: the stove flares** | the seal lands | 1.9 s, `cubic-bezier(.15,.8,.25,1)`: up to full in 9 percent, a second lick at 34 percent, then out | a brighter copy of the fire picture on top; 26 sparks rise from the stove (46, 790) and 22 from the seal | a soft 1.2 s glow up to 0.55 opacity, then out; no sparks |
| **Assaf: the seal** | the seal lands | the default's stamp curves (180 ms in, a 300 ms 9 percent swell) | the same moves; the seal is wax, not ink | as the default |
| **The lamp swing** | (the default's Assaf moment) | | **not in Midnight**: there is no hanging lamp; the stove answers instead | |
| **Bursts** | the call, the slapdown, Assaf | the default's lengths | paper dust in snow and silver, ink in ember | none |

**Cost notes.**
- The glint is two gradient offsets per moving card. In Compose and SwiftUI, animate the gradient's start and end points, or offset a gradient inside a mask; do not redraw the card's paths per frame.
- The flicker is one opacity on one full-screen layer.
- The sparks share the default's canvas and particle budget: at most 48 extra particles, for 1.5 s.
