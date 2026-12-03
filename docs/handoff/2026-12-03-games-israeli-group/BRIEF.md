# Games track 1, round 3: Israeli group games, designed for an excellent experience (3.12.2026)

**Asked by Pini (3.12.2026), after trying the round 1 and round 2 mocks:** "None of the games in the demos appeals to me. Maybe we change direction to Israeli games, like Yaniv and Assaf, or Alias. But we need to think about a good implementation: the user experience here is really important." **Model: the strongest available (Fable 5.2), high effort.**

Read first (do not redo): `research/games-new.md` (round 1), `research/games-ideas-2.md` (round 2). Round 1 and 2 candidates were rejected as a set; Pini liked "Full Chair" a little more than the rest and kept it on the ideas list. **The taste signal:** he wants games the group already knows and plays at a table: familiar, social, fun in the first minute. Novelty, lore and education did not land.

## What "Israeli games" means here (verify, do not assume)

- **Yaniv** (a card game; "Assaf" is the call of the player who holds an equal or lower hand when someone calls Yaniv) and **Alias** (a team word-explaining game). Pini gave these as examples, not a closed list. Look at the other games an Israeli group actually plays together: for example Eretz-Ir (the Hebrew paper game of categories and a letter), Taki-style card games, Shesh-Besh, a Taboo-like game, Who-am-I on the forehead, a tile game like Rummikub. Rank them for THIS trip: six friends, a hotel evening, a taxi from the airport, a cafe after skiing; not on a lift.
- **Rules and names:** rules are free to implement, but names, art and word lists of commercial games are not. Alias, Taki, Rummikub, Taboo and Scattergories are trademarks. Find what we may call things, and make our own name, look and word packs. Say so per game; a legal check goes to the team before any build.
- Find out the rules as Israelis play them (house rules differ: Yaniv points and the 200 limit, Assaf's penalty, what the stack of cards allows) and offer the common settings, not one rigid version.

## What to produce

1. **A short scan of the genre** (web search allowed): what separates a great digital card or word party game from a dull one (speed of play, how a hand is held and sorted, drag and drop on a phone, animation, the drama of the "Yaniv" and "Assaf" moment, timers and skip rules for word games). Name what existing Yaniv and Alias apps do badly. Cite sources; no copying of a real app's distinctive design.
2. **Choose two or three games** to design for Gudi, with the reasons. At least one should be playable by the whole group around one table.
3. **The implementation question is the heart. For each chosen game, compare the real options and recommend one:**
   - each player on their own phone in a shared room (needs realtime over the internet: a server and contract change, the architect first; the trip has weak and expensive roaming data in Georgia, so say what offline or nearby play could mean);
   - one phone passed around or lying in the middle (natural for word games; weak for hidden hands);
   - one phone as the table and the players' phones as private hands;
   - play against bots, offline, for one person or to fill an empty seat;
   - real cards at the table with the app as dealer, timer and scorekeeper.
   Be honest about effort and risk per platform (site, Android, iPhone, no shared code).
4. **Design the experience as if it will be judged against the best card game on the store.** For each chosen game: the first minute with no instructions, the core interaction (for a card game: holding, sorting, picking, discarding sets and runs, the call, the Assaf reveal, scoring to the limit; for a word game: the word flow, timer, correct and skip, team turn), the look and sound in words, haptics, one-hand use, left-handed and Hebrew right-to-left behaviour, an empty or small table, what happens on a dropped connection or an interrupted call. The app's rules apply: no explanatory lines when the UI is good; short native Hebrew; its own visual language (the painted mountain, the sign shapes), not a generic green felt template.
5. **Content, because Pini wants the games to feel full:** word packs and prompts with local flavour (Gudauri, skiing, Georgia, the trip, Israeli travel culture, humour), and for card games the extras that make a table remember the night (a scoreboard of the trip, a small ritual at the end). Say what is written, by whom, and how it is checked (Hebrew by a native speaker; the other app languages are a question: say whether these games are Hebrew-only).
6. **A small playable mock of the top game's core interaction** in the style of `research/games-new-mock.html`: a private artifact, Hebrew, honest about what it is not. For a card game this means the hand, a drag or tap to discard a set, drawing, and the Yaniv call against one bot. Pini understood the earlier ideas only after trying a mock, and the experience is what he will judge.
7. Open questions for Pini, at most five, each with your recommendation.

## Rules

- **Design only. No app or site code, no server change.** After Pini chooses, a design session on a canvas follows (canvas first, his approval, then builders: `CLAUDE.md` rule 7).
- **Constraints that stay:** decision 55 (no names of friends or group members inside games; say how seats and players are shown), decision 81 (no technique feedback), decisions 32 and 76 (no speed tables, no personal data sent), native on three platforms with no shared code, offline where possible, no ads or purchases, no real-money play or gambling look (scores are points only).
- **Constraints that are lifted:** one mechanic only; 2D only; "must ship by 10.1". State the honest effort and the smallest slice that still feels excellent, and let Pini decide the timing.
- Everything you write is English; replies to Pini go through the manager, in Hebrew.
- Deliverable: `research/games-israeli.md` (the scan, the choice, the implementation comparison, the experience design, the content plan, effort, risks, questions) and the mock under `research/` with its artifact link. Branch `claude/games-israeli-group`, docs and mock only; do not edit `docs/STATUS.md`. Message to the manager (`session_01SJ69hvPgsv988fpVSzFq8z`) at the end only, at most ten lines, the file paths and the artifact link. If a stronger model or a tool we lack (for example card art or voice) would lift the result, say so instead of compromising.
