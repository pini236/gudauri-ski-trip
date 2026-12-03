# Games track 2: a full rethink and redesign of one existing game, "the friends' descent" (3.12.2026)

**Asked by Pini (3.12.2026):** take one existing game and rethink and redesign all of it: the experience, the levels if it has them, and a complete visual design. **Model: the strongest available (Fable 5.2), high effort (Pini: "for the hard parts use the strongest model possible").** The manager chose the descent (Pini may switch the game): it is the signature game (the ski itself), it already has five tracks, physics, scoring with stars, an avalanche and a ghost, and it is the game closest to what the app is about. The play data is too small to choose by popularity (see track 1's brief).

## Context

- Today: `site/games/descent/` (site), the Android and iPhone ports (`app/android/.../game/`, `app/ios/Gudi/Games/Descent/`), the rules and the table of what differs per platform in `docs/PARITY.md` section 8 (the descent row), decision 17 and 55 in `docs/DECISIONS.md`. Source art and old sketches: `design/games/`. Read the code to learn the real mechanics (controls, physics, the one-button jump, scoring and stars, the five tracks, the avalanche, the ghost) and play it if you can run it (`npm start`, `/games/descent/`).
- The app's current visual language is the redesign (decisions 83 to 90, `design/redesign/`, `design/README.md`); the mountain, the live model and the picture stage are its signature. A redesigned game should feel like it belongs to that world, and may go further where a game earns it.
- Native on three platforms, **no shared code**: site (HTML/JS canvas), Android (Compose), iPhone (SwiftUI). 60 fps on a mid-range phone, offline, sound and haptics obey the settings (haptics only per the iPhone rule IP3: selection change, end of hold, save, error, long press; a game may justify more, say so). Four languages, RTL, phone first; text short, native-quality; **no explanatory lines when the UI and UX are good**.
- Contracts that must keep working: `game_start` and `game_end` events (`docs/GROWTH.md`), `score` per table d3, `best`, device records and stars, sending the best to the group table through the existing queue. Changing any of them needs the architect (rule 11).

## What to produce

1. **An honest critique of today's game** from the code and from playing: what is good and must survive, what feels flat, confusing or cheap, where the first minute loses people.
2. **The rethought experience:** the core loop and feel (controls in one hand, the one-button jump, what makes a run satisfying), the progression (tracks or levels: how many, what each teaches or adds, difficulty curve, unlocks and stars, real Gudauri runs as inspiration where it is accurate and not invented geometry), the scoring and the fail and retry flow, the ghost and the avalanche, onboarding without a tutorial wall, and the moments of delight (sound, haptics, particles, camera).
3. **The full visual design:** art direction and a palette tied to the redesign language; the characters (no names; differ by colour and hat, decision 55); the world; every screen and state (entry from the games page, track select, loading, play with its HUD, pause, crash, finish, result with stars and record, ghost choice, settings of sound and haptics, empty and error states), day and night, he/en/ru/ka and RTL, big text.
4. **Where it lives on a canvas:** create a NEW Design canvas for the games (a new artifact from the Design type, named in Hebrew, for example "משחקים"), not the main redesign canvas (the designer session is working there; two writers on one canvas collide). Keep its source copy under `design/games-redesign/`. It waits for Pini's approval; **nothing is implemented before he approves** (rule 7).
5. **A builder handoff** (`docs/handoff/2026-12-03-games-redesign-descent/HANDOFF.md`): per-platform notes (rendering approach, performance budget, what to share by spec and fixtures), the strings to add (keys only; he/en first, ru/ka to the content session), tests worth having, and an honest effort estimate in days per platform. Include the order of work so that a first playable can be judged by Pini on a phone early.

## Rules

- Design and documents only until Pini approves: no change to `site/`, `app/` or `server/`. Branch `claude/games-redesign-descent`; do not edit `docs/STATUS.md`.
- Constraints from the decisions: no friends' names in games (55), no technique feedback (81), no speed tables or personal data (32, 76), nothing that encourages dangerous skiing, no invented geometry presented as a real run (the accuracy rules in `CLAUDE.md`).
- Everything you write is English. Replies to Pini go through the manager, in Hebrew.
- Report to the manager (`session_01SJ69hvPgsv988fpVSzFq8z`) when the canvas is ready for Pini and again at the end: at most ten lines, the canvas link and the file paths. If you hit a limit that a stronger model or a tool we lack would fix, say so instead of compromising.
