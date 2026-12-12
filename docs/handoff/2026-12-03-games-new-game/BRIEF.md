# Games track 1: research and concept for a NEW game (3.12.2026)

**Asked by Pini (3.12.2026):** research and think about a new game that is really interesting in content, in user experience and in looks, fits this app, and that we can build to a high level of finish, "spectacular in every respect". **Model: the strongest available (Fable 5.2), high effort (Pini: "for the hard parts use the strongest model possible").**

## Context you must know

- Gudi is a ski-holiday preparation app and site for Gudauri (Georgia): the live mountain with real runs and lifts, weather, lift status, a ski day recorder, groups and meetups. The trip is 10 to 15.1.2027 (ski days 11 to 14); 38 days from today. **A new game has to be designed, approved, built on three platforms and through the stores before then**, so scope it to one strong mechanic with deep polish, not a big system.
- Today there are five games (`docs/DECISIONS.md` decision 17, `docs/PARITY.md` section 8): the friends' descent, snowball merge, the ski school, fresh snow, the snowball fight. Sources: `site/games/` (site), `app/android/.../game/`, `app/ios/Gudi/Games/`. Do not copy them; find what they lack. The ski day, runs, lifts, weather, the mountain art and the group are assets a game can be built on.
- Real play data (PostHog `real_events`, 2.10 to 3.12.2026, tiny: 2 to 4 players per game, 1 to 25 starts, average round 11 to 147 s) says nothing statistically; do not draw conclusions from it. Use it only as "rounds are short".
- Native on three platforms, **no shared code**: site (HTML/JS canvas), Android (Kotlin, Jetpack Compose), iPhone (Swift, SwiftUI). A design must be buildable three times with the same feel at 60 fps on a mid-range phone, offline, with sound and haptics that obey the settings. Say what each platform would use.
- UI is Hebrew RTL, phone first, four languages (he, en, ru, ka). Product text: native-speaker Hebrew, short, not poetic. **No explanatory lines when the UI and UX are good** (`CLAUDE.md`, "Spectacular, text and power").

## What to produce

1. **A short market and craft scan** (web search allowed): what makes small casual and ski or winter games actually good and sticky; what feels cheap; what kinds of play suit someone standing in a lift queue, riding a lift, or in a cafe after skiing. Cite sources; no copying of any real game's distinctive design.
2. **4 to 6 concept candidates**, each in a half page: the idea in two sentences; why it belongs to THIS app (skiing, Gudauri, the group, the real mountain); the core loop and controls (one hand); a session length; content depth (what keeps it interesting after the third play); the look in words and a palette/mood note; polish plan (sound, haptics, juice); risks; effort in days per platform.
3. **A ranked recommendation** against five criteria: content, user experience, looks, fit to the app, buildable at a high finish on three platforms by mid-January. Recommend one (and a reserve). For the recommended one: a one-page concept, the first-minute experience, levels or progression if any, the screens it needs, the measurement events (within the contract in `docs/GROWTH.md`), and what an early prototype would need to prove.
4. Open questions for Pini, at most five, each with your recommendation.

## Rules

- **Design only. No app or site code, no server change.** The concept goes to Pini through the manager; after his choice a design session on a canvas follows (canvas first, his approval, then builders: `CLAUDE.md` rule 7).
- Constraints from the decisions: no names of friends or group members inside games (decision 55); no technique feedback (decision 81); no speed tables and no sending of personal data (decision 32, 76 and the architect's condition 9); nothing that encourages dangerous skiing; a game that would need a server table, a new contract or a new library goes to the architect first (rule 11), say so in the candidate.
- Everything you write is English. Replies to Pini go through the manager, in Hebrew.
- Deliverable: `research/games-new.md` (at most about three pages plus the candidate half pages). Branch `claude/games-new-game`, docs only; do not edit `docs/STATUS.md`. Message to the manager (`session_01SJ69hvPgsv988fpVSzFq8z`) at the end only, at most ten lines and the file path. If you hit a limit that a stronger model or a tool we lack would fix, say so instead of compromising.
