# Session 3: a score display you can read at a glance (both games)

Read `COMMON.md` first. **Folders `design/games-yaniv/score/` + `design/games-yaniv/prototype-score/` (a copy of the default Yaniv prototype with a switch among your score concepts) and `design/games-explain/progress/` + `design/games-explain/prototype-progress/` (the same for אליאס), branch `claude/games-score-redesign`.** New private artifacts for the playable copies and one stills page; send the manager the first link. Do not edit the default prototypes in place.

Read first: `design/games-yaniv/DESIGN-LANGUAGE.md` ("The route" section), `design/games-explain/DESIGN-LANGUAGE.md`, `docs/handoff/2026-12-03-games-yaniv-design/DESIGN.md` and RULES.md (scoring, exact landings 100 to 50 and 200 to 100, Assaf +30, limit 100 or 200), `docs/handoff/2026-12-03-games-explain-design/DESIGN.md` (the climb with two stations, three clock concepts), and the prototypes themselves. The scoring rules and fixtures do not change; **only how the score is shown.**

**What Pini said:** the cable with a cabin per player is a nice link to the ski mood, but you cannot see how many points each player has because everyone stands still. Think of ideas in that style that suit ski, but something clearer may be better; and also think of a solution that fits the atmosphere of each game's own design, not necessarily ski. (Pini said this about all the designs: Yaniv in both decks and אליאס, whose team climb has the same problem.)

## The problem, concretely

Seats and teams sit close together, move rarely, and the line cannot show a difference of 1 or 12 points; a token or cabin on a long line reads as "about the same place". The screen has to answer in one glance, from across a table: **who has exactly how many points, who leads, who is close to the limit or to being out, and what just changed** (+30 after Assaf, minus 50 after an exact landing, a seat passing the limit). It must work for 2 to 6 seats (Yaniv) and 2 to 4 teams (אליאס), in light and dark, at large text, with reduced motion, without colour alone, left-handed, and on the end-of-round and end-of-game screens.

## What to do

1. **Concepts, per game, at least five genuinely different ones**, ranging from ski-flavoured (an improved route: a lane per seat, big numbers on the cabins, scale that magnifies where the seats are, staggered rows so nothing overlaps) to purely game-flavoured, in the game's own atmosphere. Starting points, not a list to copy: a real paper score pad with a column per seat and a running total circled; a cribbage-style peg board; lanes with a large number each (a race track); a ranked ledger that re-sorts with a move animation; a thermometer or tide line toward the limit; a scoreboard of flip numerals; for אליאס something that belongs to whichever clock concept fits its game. Judge **readability first, charm second.**
2. **A fixed test for every concept:** five seats with scores 12, 47, 48, 133 and 168 (limit 200) and a round that contains an Assaf (+30) and an exact landing (100 to 50). A person must read every score and the order in one glance. Show it as stills and as the real animation of the round-end change. For אליאס: three teams at 2, 9 and 10 of 12 with a station in between.
3. **Prototype copies** of both games with a switch among the concepts (the real round-end moment animating, sound and haptic for each change, reduced-motion version). Recommend one concept per game with reasons; the family should feel related but each game keeps its own atmosphere.
4. **How the recommended concept adapts** to the Yaniv deck styles (default, the card room, a third style being designed now) by tokens only, in one paragraph, not three designs.
5. **Buildability and effort:** Compose, SwiftUI, browser; what is cheap; the change in builder-days against the current route for each platform; what in `docs/handoff/2026-12-03-games-yaniv-build/` and the אליאס handoff has to change (list the lines).

## Deliverables

Concept boards and stills (Hebrew captions), the two playable copies with the switch, `score/README.md` and `progress/README.md`, the list of changes to the builder handoffs, and the report (COMMON.md). Questions for Pini: at most four, each with a recommendation.
