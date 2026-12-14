# Brief: the tour of "New this season" needs a stronger idea (D4, Opus, design only)

Written by the manager, 14.12.2026. You are an Opus designer, effort high. Design only: no app code, no site data, nothing deployed. Branch `claude/whats-new-design-5`. Report to the manager session (`session_01SJ69hvPgsv988fpVSzFq8z`) when the spec is ready and at the end.

## Why this exists

Pini went through the shelf lens `חדש העונה` on his own phone (Android preview 0.1.1387, the design of rounds 1 to 4 built) and said, in his words:

> "In general the experience of going through the new things was not exciting enough, beyond all the bugs, the looks and the text that does not fit."

So the problem is not only defects. The tour itself has no spark. He wants it to feel like the opening of a season: the first thing a skier does when the lifts are about to open. The season opens **20.12.2026**; the store version that carries this should be out within a week, so the spec must be buildable fast on both platforms.

## What to look at: the real app, not documents

Do not trust earlier boards over the shipped app. Read the code and look at the CI screenshots of what Pini actually sees:

- Android: `app/android/app/src/main/java/io/github/pini236/skiapp/redesign/` (`WnCards.kt`, `WnLayer.kt`, `LiveShelf.kt`, `LiveMountain.kt`), `whatsnew/`; iPhone twin in `app/ios/Gudi/WhatsNew/`, `Runs/RunShelfView.swift`.
- Pini's card by card feedback (screenshots described, causes found in code): `docs/handoff/2026-12-14-new-cards-feedback/LEDGER.md`, rows C-1 to C-5. Read it first.
- Data (do not change it): `site/data/whats-new.json` (8 cards, 6 announced items), `site/data/new-routes.json`, `site/data/services.json`.
- Earlier design rounds, for what was approved and what was rejected: `design/handoff/2026-12-13-whats-new-2/README.md` (round 4: hollow approximate lines, new lifts as hollow cables with tower ticks, the four point star mark). **Approved by Pini and not to be reopened:** everything on the canvas page `new` except the bead line, dotted new lifts, and the flag mark and its place (those were redone in round 4).
- Canvas: https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2, page `new`, boards `WN*`.

## What Pini saw (cards in the shelf, in order)

Tatra 3, Kobi 3, new lifts (two T-bars), covered carpet, night skiing, snow, Kobi 2, New Goodaura 3. The strip header says `6 חידושים` while the counter says `8 מתוך 8`. Problems he named: the camera does not centre on the lifts; titles repeated as captions; a unit cut in the middle (`מ׳, לפי`); filler lines (`זמן עלייה ותחנות · יהיו זמינים בפתיחת העונה`, `השעות יפורסמו`); `2` with no noun on the night card, an empty panel with no mark for night; `בפתיח` (a cut word in the number slot) on a run with no known length. Fixing those is a separate builder batch. **You decide what each card says and shows so these cannot happen.**

## What to produce

1. **Within about 45 minutes: a short spec to the manager** (one message, at most 25 lines): the idea, in plain words. What is the moment a skier feels? What does the first card do, how does the camera move between stops, what does each kind of stop (a run, a lift, night, snow, the before-you-go card) look like, how does the tour end. Two or three directions at most, with a clear recommendation, each with a one line cost for builders (Android and iPhone, both on the real stage calls that exist: `showRun`, `framePoints`, `showKeys`, `chooseLift`, `frameLift`; a new Stage call needs the architect).
2. Then the boards on the canvas page `new` (replace the `WN*` boards in place, as earlier rounds did), built from the real app kit and checked against real shipped screenshots. The process and generators are in the earlier handoff README and `design/redesign/tools/`.
3. A handoff `design/handoff/2026-12-14-new-this-season-tour/README.md`: the exact strings (he and en; ru and ka as proposals for the content check), the states, the motion (durations, easing), what is cut if the budget is tight.

## Rules that stay

- CLAUDE.md "spectacular in every respect"; **no explanatory lines when the design is good**; native Hebrew, short, plain, not poetic; the same in en, ru, ka. Nothing cut with an ellipsis: a number and its noun fit or are shortened by design.
- Accuracy: **no invented geometry**. Decision 110 stands: new runs and lifts are approximate routes in their own look, never presented as measured, MTA's map is never traced or stored, MTA lengths only where MTA published them (New Goodaura 3 has none).
- No snow caps on pins or cards (Pini rejected it on 13.12). No new data, events or contracts without the architect (rule 11).
- One session, one task. Report only at the end or when stuck. A STATUS row is held by the manager; you do not edit `docs/STATUS.md`.
- Models: you run on Opus. If you feel the bar needs a stronger model, say so to the manager instead of compromising.

Pini approves on the canvas (rule 7) before any builder starts.
