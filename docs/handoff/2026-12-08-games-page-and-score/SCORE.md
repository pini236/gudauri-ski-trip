# Session 2: the Yaniv score display, final (design)

Read `COMMON.md` first, then `docs/handoff/2026-12-03-games-round2/SCORE.md` (problem and fixed test).

**Starting point:** branch `claude/games-score-redesign` (pushed; not merged): `design/games-yaniv/prototype-score/` has six displays behind a switch (`pad`, `rank`, `flip`, `snow`, `lift`, and today's `route`), with the sounds and haptics of each. The earlier session ended before its README and stills page; the work in the branch is the base. Start your branch `claude/games-yaniv-score-final` from it. Do not edit the default prototype (`design/games-yaniv/prototype/`) in place.

**The problem Pini named (8.12.2026):** in the default style the top line with dots ("the route") does not show, in real time, how many points I have and how many the others have. Numbers must be big and readable at a glance, for 2 to 6 seats, in light and large text, with no colour-only coding.

**What to do:**
1. Build **the concept Pini described** and put it first: a rotating drum or wheel of numbers (a "spiral that turns"), one per seat, that ticks audibly as the number changes, so the change is both seen and heard. Compare it honestly with the flip board (`flip`) of the test copy; if the flip board already is what he means, say so and improve it instead of adding a second near-duplicate. Keep it in the default style's language (ink on cloth and paper).
2. The in-play strip (the top band) is the critical part: who has exactly how many points, who leads, who is close to the limit, what just changed. Then the round-end moment and the end of the game.
3. The fixed test: five seats with 12, 47, 48, 133 and 168 (limit 200), a round with Assaf (+30) and an exact landing (100 to 50). Also two seats and six seats. Show it as stills and as the real animation.
4. Sound and haptics for every number change (a tick per step, a slower end, distinct for up and down, an Assaf hit, a landing), with a reduced-motion version and a sound-off version that still reads.
5. **אליאס** (second priority, after Yaniv is solid): its team climb has the same problem. If the same idea fits, adapt it, keeping the game's own look (snowball clock, ink on cloth); otherwise recommend one of the existing progress concepts (`design/games-explain/prototype-progress/`). Teams: 2 to 4, three at 2, 9 and 10 of 12 with a station in between.
6. Builder impact: Compose, SwiftUI, browser, what is cheap, the change in builder-days against the route, and the lines to change in `docs/handoff/2026-12-03-games-yaniv-build/` and the אליאס handoff.

**Deliverables:** a playable copy of the default Yaniv with the new display (private artifact, new link; the switch against today's route may stay for comparison), a stills page, `design/games-yaniv/score/README.md`, the changes list, at most four questions for Pini with recommendations. Model for this session: the strongest available, high effort (decisions 94 and 97).

## Added 8.12.2026: card face precision (Pini), CANCELLED the same day

Pini meant the Yaniv **tile picture** on the games page (the 7 sat on the card's inner frame), not the real card faces: the cause was an SVG `<text>` start-anchored under `dir="rtl"`, fixed by the games-page session. Only a 5-minute check remains here: grep your prototype's SVG `<text>` for start anchoring under rtl and fix any found.
