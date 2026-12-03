# A new game for Gudi: research and concept (3.12.2026)

Games track 1 (decision 94). Brief: `docs/handoff/2026-12-03-games-new-game/BRIEF.md`. Design only; nothing here is built.

**In one paragraph.** Recommended: **"The Whole Mountain"** (working name; Hebrew `כל ההר`): a four-day ski trip on the painted Gudauri mountain the apps already draw. Your skier is a point of light that never stops; at every fork you pick a side with one thumb, lifts carry you up, the sun is the clock, and every run you ski stays lit. The goal is to light all 28 named runs in four 90-second days. Reserve: **"Full Chair"** (`כיסא מלא`), a tempo puzzle of loading real Gudauri lifts with no empty seats. Both are deterministic, 2D, offline, and need no server change.

## 1. Market and craft scan

Method and its limit: web search summaries of developer interviews, platform guidelines and reviews (links at the end). The articles were not read in full, and the industry sources are practitioner heuristics, not studies. No real game's distinctive design is copied below.

**What makes a small game good and sticky**

- **One touch, with weight.** Team Alto said anything needing more than one touch "didn't feel right", and kept the sequel's controls unchanged because new inputs made it frantic. Reviewers credit the feel to momentum you can read, not to the number of features.
- **Atmosphere is the content.** The same team spent close to a year on light, weather and sound. A consequence-free "zen" mode was added later because people wanted to stay in the world. For us: the mountain and its light are worth more than extra mechanics.
- **Readable at a glance.** Mini Metro's stated goal was to see the whole state with no submenus and no hidden numbers; "graphic design is game design" in a minimal game. This is the same rule as our "no explanatory lines".
- **A world you learn.** Grand Mountain Adventure and Lonely Mountains: Snow Riders are praised for a mountain you get to know, and for "memorise and repeat". Knowing the place is the reward.
- **Short loops that survive interruption.** Guides converge on 30 to 90 second chunks, a loop that fits in 1 to 5 minutes, instant start, a pause that restores exactly where you were, portrait, one hand, controls in the lower half.
- **Scarcity and the same challenge for everyone.** Wordle's creator limited play on purpose; the shared puzzle gave a group chat something to compare, and the share card (not a leaderboard) carried it. The counterpoint is also documented: streak pressure makes some players anxious. We take the shared challenge and the card, not the streak.
- **Juice amplifies, it does not rescue.** Animation, sound and haptics are layered on a mechanic that already works, and must suit the material. Apple and Android both say: haptics for significant moments only, designed together with the sound and the picture, optional, "less is more".

**What feels cheap:** reskinned clones in a new colour scheme, generic art with no place or point of view, artificial waiting, difficulty that comes from clumsy controls, juice covering a thin mechanic, text that explains what the design should show. We have no ads or purchases, so the remaining risks for us are the generic look and the thin mechanic.

**Where our users play**

| Moment | What suits | What does not |
|---|---|---|
| Lift queue (2 to 6 min, standing, cold thumb) | 60 to 90 s rounds, one thumb, big targets, safe to drop mid-round | precise drags, long levels |
| On the lift (gloves, risk of dropping the phone) | almost nothing; at most a look at a result | anything that needs attention |
| Cafe and hotel evening (warm, with the group) | something to compare or pass around, a picture worth showing | solo grinds |
| The 38 days before the trip (at home) | anticipation: the real mountain, learning the way around | generic winter filler |

**What the five existing games lack** (`site/games/`, `docs/PARITY.md` section 8): none is played on the mountain itself (the descent uses real profiles, in side view); none teaches the way around the resort; none has an arc longer than one round; the group meets only in a best-score table; none uses the new design's signature picture (the painted mountain with seven lights of day, `site/data/peak.json`). They cover: side-view arcade, a merge board, lessons, a sandbox, a first-person throw.

**What history says** (`research/game-feasibility.md`, decision 17): Pini kept the games with direct, physical play (the descent, the first-person snowball fight) and dropped the ones that were dry or uncomfortable (the snowcat fuel puzzle on real runs, the quiz, the tower, the blower). So real data alone does not carry a game; it needs motion, light and sound. "First tracks" (draw turns, see your lines on the mountain) and "the snowball" were also dropped. Two candidates below are close to dropped ideas and are marked.

## 2. Candidates

Effort is builder-days per platform after an approved canvas, with the shared fixture tool counted once.

### A. The Whole Mountain (`כל ההר`)

- **Idea.** Ski every run in Gudauri in a four-day trip. You never steer and never stop: you only choose a side at each fork, and the mountain fills with your light.
- **Why this app.** It is played on the app's own painted mountain with the real 28 named runs and the real lifts, in their real connections. After a few trips you know which lift serves which run and how to get home, 38 days before you stand there. "Do all the runs" is a goal every skier already has.
- **Loop and controls.** A fork glows ahead; swipe or tap the side you want (no input keeps the default). Runs end at lifts; where two lifts meet, that is a fork too. On a lift the camera pulls back to the whole mountain: the breather and the planning moment, as in real life. One thumb, lower half of the screen.
- **Session.** One day is about 90 s. A trip is four days and is saved between days.
- **Depth.** 28 runs cannot be covered without a good order; lift queues (dots at the station, seeded per trip) and one lift on hold per day change the best route; trip N is the same for everyone, so a group compares "trip 3: 25/28". Finishing in three days is the expert goal.
- **Look.** The painted front view, crossfading through its existing lights (morning, noon, afternoon, sunset, blue hour, night). Your tracks are a line of light by day and beads of light at night, the redesign's own language. End card: the night mountain with everything you skied glowing.
- **Polish.** Synth carve noise that follows the real curve of the run; a rising note for each new run, so a day composes a short melody; lift hum with a soft tick at each real tower; a bell when the lifts stop. Haptics: light at a fork, medium on a new run, one heavy at day end.
- **Risks.** Fork choice must be readable at speed on a 390-wide board; day length needs a solver; the taste risk that it reads as planning, not play (the prototype must answer). Needs the architect: a new shared data file, and the site drawing `peak.json` for the first time.
- **Effort.** Graph tool and solver 3; site 6 to 8; Android 6 to 8; iPhone 6 to 8.

### B. Full Chair (`כיסא מלא`)

- **Idea.** You load the lift. Groups of one to four wait in three lanes, chairs arrive on a beat, and you send groups forward so every chair leaves with no empty seat.
- **Why this app.** Each level is a real Gudauri lift with its real seat count from our data: Khada 3, Sadzele 4, Soliko 6, the gondola 10. The levels climb the mountain to the top station. Playing it in a real lift queue is the joke.
- **Loop and controls.** Tap a lane to send its front group to the gate before the chair sweeps through; the next three groups in each lane are visible. A full chair is a streak; a group that does not fit bounces back.
- **Session.** 60 to 90 s per lift; an endless "rush hour" per lift for a best score.
- **Depth.** The target number changes with the lift (make 3, 4, 6, 10); the tempo rises; real queue rules arrive one at a time: the singles lane, a ski-school line that must ride with an adult, a pair that will not split, wind that slows the rope.
- **Look.** The bottom station from behind the gate, chairs swinging away up the real village panorama (`site/img/pano/`), morning to alpenglow across a level. People are small figures told apart by coat and hat (decision 55).
- **Polish.** The chair's clunk is the metronome; each boarding adds a note and a full chair resolves the chord; the bar comes down with a clack; an empty seat sounds hollow. Haptics: tick per boarding, a firm thud for a full chair.
- **Risks.** Looks: it leans on small characters, the one thing our pipeline draws least well (the illustrator's note of 31.10.2026). Can feel like arithmetic if the tempo and the look-ahead are wrong. No architect item (no new data, no server).
- **Effort.** Site 4 to 5; Android 4 to 5; iPhone 4 to 5.

### C. Torch Line (`ירידת לפידים`)

- **Idea.** At night you lead a line of torch skiers down a real run. Your thumb draws the line, the torches follow it, and smooth arcs keep the chain whole.
- **Why this app.** Real run shapes; the end picture is a ribbon of fire on the Gudauri mountain. I could not confirm that Gudauri holds torch descents, so this is the Alpine tradition borrowed, not a local one.
- **Loop.** Drag left and right; jerky turns drop followers; finish with as many torches as possible. 60 to 90 s per run.
- **Depth.** One level per run, three medals, the real moon phase of the date as the light.
- **Look and polish.** The most striking of the six: dark snow, fire, glow trails. Generative notes from each turn, so no music sync problem.
- **Risks.** Close to the dropped "first tracks". A second downhill game while the descent is being redesigned. Continuous steering feel must match on three platforms. Night skiing must not read as a dare.
- **Effort.** 7 to 9 per platform.

### D. Where on the Mountain (`איפה אני`)

- **Idea.** A view from somewhere on the mountain; you mark on the map where you think you are. Five views a day, the same for everyone, with a share card.
- **Why this app.** Pure knowledge of the real place, and the Wordle loop for the group chat.
- **Loop.** Look, tap the map, see the distance. Two minutes a day.
- **Depth.** Limited by how many good views we can render; our elevation model has 40 m cells, so close views are soft.
- **Risks.** It is the quiz direction that ranked last in October; little to feel; views must be rendered offline and downloaded (app size).
- **Effort.** View pipeline 4; 3 to 4 per platform.

### E. Mountain Card (`הכרטיס של היום`)

- **Idea.** A real-life game: nine small goals for today's ski day (ride three different lifts, ski a run on Kudebi, eat at a station), ticked automatically by the ski day recorder.
- **Why this app.** The deepest tie to the product; it turns the real day into play for the group.
- **Risks.** Apps only, and only on the mountain: four days for this group. It depends on recorder accuracy that is calibrated only in snow (part C, item 19). Goals must never push speed or harder runs. A shared card needs a server table: architect first. It is a feature, not a game with a look.
- **Effort.** 5 to 6 per app, plus server.

### F. Ice Table (`קרח`)

- **Idea.** Ice stock on a frozen pond by the hotel, passed around one phone: flick a stock, land nearest the target, knock the others away. Two teams of three.
- **Why this app.** Only the group and the evening; nothing of skiing or the real mountain.
- **Strengths.** The one true group game of the six; flick, glide and clack are ideal for sound and haptics; simple circle physics.
- **Risks.** Fit: likely "not relevant", like the driver and the khachapuri. Fun mostly with people around a table.
- **Effort.** 5 to 6 per platform.

## 3. Ranking and recommendation

Scores 1 to 5. "Buildable" means a high finish on three platforms with stores passed by 10.1.2027.

| | Content | Experience | Looks | Fit | Buildable | Total |
|---|---|---|---|---|---|---|
| **A. The Whole Mountain** | 5 | 4 | 5 | 5 | 3 | **22** |
| **B. Full Chair** | 4 | 5 | 3 | 4 | 5 | **21** |
| C. Torch Line | 3 | 4 | 5 | 3 | 2 | 17 |
| E. Mountain Card | 4 | 3 | 2 | 5 | 2 | 16 |
| D. Where on the Mountain | 3 | 3 | 3 | 4 | 3 | 16 |
| F. Ice Table | 3 | 4 | 4 | 1 | 4 | 16 |

**Recommend A, with B as the reserve.** A is the only candidate no other app could ship: its content is the real mountain, its look is art we already own in seven lights, and what the player learns is useful on the trip. Its weak point is the schedule and the unproven feel, which is why the prototype comes first and B stands ready: B is the safest build, with a mechanic that is clear in five seconds, and it loses only on looks. If the A prototype fails its checks, switch to B without a new round of research.

Schedule, honestly: a decision this week, canvas and prototype by about 12.12, three builders in parallel to about 24.12, checks and store review after. It fits only if nothing waits long for an approval, and the iPhone game ships in the version after 1.2.0.

### The Whole Mountain: concept

**The fantasy.** A ski trip of four days, like the real one (11 to 14.1), and one wish: ski everything.

**Rules, complete.**
1. The skier moves along the real runs at a fixed pace per colour. There is no speed control, no falling, no off-piste; a black run counts the same as a green one, so nothing rewards risk.
2. At a fork, the branches glow. Swipe or tap a side before you reach it; otherwise you continue on the default branch.
3. A run that ends at a lift boards it. Queues cost seconds. One lift may be on hold for the day.
4. A run becomes "done" when all of it has been skied. The counter shows done runs out of 28 (the named runs; the six short unnamed links are skied on the way and not counted).
5. The sun crosses the top of the screen. At blue hour the lifts stop and you glide down to the village. The day ends.
6. After four days, or at 28 out of 28, the trip ends. The score is one number: runs done, with time left as the tie-break when all are done.

**First minute, with no instructions.** The mountain in morning light, your light at the New Gudauri station. The first lift leaves by itself and the camera shows the whole mountain. At the top the first fork glows and time slows until you choose (only on the first two forks of the first trip). The run's name appears on a small sign in its colour as you enter it; "1 / 28" lands with a note. By the third fork you are playing. At about 90 s the light turns, a bell, the cabins go dark, you glide home: "Day 1 · 8 / 28", and one button for day 2.

**Progression.** No unlocks. Trip N has fixed conditions (start station, queues, the lift on hold each day), the same for every player, so a group can compare the same trip. Personal goals: 28 out of 28, then 28 in three days. The mountain on the entry screen shows your best trip, lit.

**Screens.**
1. The games list tile (the lit mountain, best result).
2. The board: the mountain, the counter, the sun line, pause.
3. Pause sheet: continue, sound, haptics, leave (the day is kept).
4. Day card: runs today, total, the mountain at dusk, next day.
5. Trip card: the night mountain with all your lines, the result, share (an image through the existing share sheet), new trip.

Text in the whole game: about ten short strings in four languages; run and lift names are data. The board is geography and is not mirrored for right-to-left.

**How each platform builds it.** All three draw the same thing: the packaged picture for the current light, the next light crossfading in, and a 2D overlay (run lines, light trail, skier, fork glow, lift cabins) placed with the numbers in `peak.json`.

| | Drawing | Loop | Sound | Haptics |
|---|---|---|---|---|
| Site | 2D canvas over the picture | `requestAnimationFrame` | WebAudio synth, as the other games | `navigator.vibrate` |
| Android | Compose `Canvas` with `drawWithCache`, the picture stage's bitmap loading | frame clock | `fx/Synth.kt` | `fx/Haptics.kt` |
| iPhone | SwiftUI `Canvas` in a `TimelineView`, `PictureStage` loading | display link | `Games/Common/Synth.swift` | `FxPrefs` |

The game logic runs on a fixed 60 Hz step from one generated file (a graph built from `runs-and-lifts.json` and `peak.json`: stations, forks with their left and right order on screen, seconds per edge) with a replay fixture (inputs in, result out) that each platform checks in a unit test. This is the project's existing pattern for shared rules. Sound and haptics obey the existing settings. No new library.

**Architect before code (rule 11):** the new shared data file and its fixture; the site reading `peak.json`; how the far side of the pass (the Kobi run; its own picture is downloaded, not packaged) is shown in the first version.

**Server and scores.** `submit_score` already accepts any game id, so the group table works with no server change (`game`: `mountain`, `score`: the displayed number). A table per trip number would need a server change and is not proposed.

**Measurement** (within `docs/GROWTH.md`; the only contract change is a new value of `game`):
- `screen_view` with `screen: game`.
- `game_start`: `game: mountain`, `level`: `t<trip>d<day>`.
- `game_end`: the same, with `score` (runs done so far), `seconds`, `completed` (the day reached its end), `best`.
- Sharing the trip card would need a new event (`game_share`: `game`, `method`). That is an addition to the contract and needs Pini's approval and the architect; without it, the share is not measured.

**What the prototype must prove** (a playable page on the games canvas, front view only, no app code):
1. Forks: a player picks the branch they meant at least 19 times in 20, one thumb, at play speed, on a 390-wide screen.
2. Day length: the solver finds a length where a first trip ends near 17 out of 28 and a perfect trip exists but is rare.
3. Play, not planning: someone who does not know Gudauri wants a second trip, and after three trips can say how to get from the top of Sadzele to New Gudauri.
4. Zoom: the painted picture holds at the follow-camera zoom, or the game works at full view with a larger light.
5. Frame rate: crossfading two full pictures with the overlay holds 60 fps on a mid-range Android phone.

If 1 or 3 fails, move to Full Chair.

**Limits met in this research.** No model limit. Two tool gaps: a canvas board cannot show feel, so the prototype step above is needed before Pini can judge; and Full Chair would need drawn characters at a level our code-drawn figures do not reach, which is why it loses on looks.

## 4. Open questions for Pini

1. **Which game?** Recommendation: The Whole Mountain, with Full Chair as the reserve.
2. **A playable prototype before the final canvas?** Rule 7 says canvas first, but feel cannot be judged from a board. Recommendation: yes, a playable page on the games canvas together with the look boards; still no app or site code before approval.
3. **The Kobi side in the first version?** All 28 runs are in the front picture's data, but the far side of the pass is seen properly only in the Kobi picture, which the apps download and do not package. Switching pictures also brings the real "do not get stuck in Kobi after the last gondola" story (a small taxi drives you home). Recommendation: the canvas decides how the front view shows the far side; the picture switch and the taxi come after the first version.
4. **Should today's real wind put a lift on hold in the game?** Recommendation: no. A player could mistake it for the real lift status. Conditions come from the trip number only, fully offline.
5. **The name.** Recommendation: `כל ההר` in Hebrew and "The Whole Mountain" in English; Russian and Georgian with the content session. The old idea called "the last lift" (a mode of the descent, round 4) is a different thing and keeps its name.

## Sources

- Team Alto on one-touch controls: [Pocket Gamer interview](https://www.pocketgamer.com/altos-odyssey/interview-a-closer-look-at-team-altos-stunning-sequel-altos-odyssey); detail work on light and weather: [80.lv](https://80.lv/articles/altos-adventure-a-game-with-style); feel, readability, zen mode: [Hardcore Gaming 101](https://www.hardcoregaming101.net/altos-adventure/), [Engadget](https://www.engadget.com/2018-02-22-altos-odyssey-ios-app-store-indie-mobile-snowman.html).
- Mini Metro, readable at a glance: [Wikipedia summary of developer statements](https://www.wikipedia.org/wiki/Mini_Metro_(game)), [Pocket Gamer.biz interview](https://www.pocketgamer.biz/interview/81643/how-the-mini-metro-developer-beat-the-odds-to-build-a-premium-mobile-games-studio/).
- Ski games: [Grand Mountain Adventure review, TimesLIVE](https://www.timeslive.co.za/news/gamers-live/2021-09-06-game-review-grand-mountain-adventure-ski-good-or-eat-wood/); [Lonely Mountains: Snow Riders review, PC Gamer](https://pcgamer.com/games/sports/lonely-mountains-snow-riders-review); [Pocket Gamer winter list](https://www.pocketgamer.com/best-games/best-winter-themed-mobile-games).
- Session design: [Mobile Session Design: Easy In, Easy Out](https://mobilefreetoplay.com/?p=135); [Fitting mobile games into players' lives, Game Developer](https://gamedeveloper.com/business/fitting-mobile-games-into-players-lives); [Unity on hyper-casual and hybrid-casual](https://unity.com/blog/mobile-gaming-shift-hyper-hybrid-casual).
- Wordle: [Smithsonian](https://www.smithsonianmag.com/smart-news/heres-why-the-word-game-wordle-went-viral-180979439/); [Josh Wardle's talk, Game Developer](https://www.gamedeveloper.com/marketing/josh-wardle-reflects-on-the-the-unconventional-road-to-wordle-s-success).
- Game feel and its critique: [GameAnalytics on juice](https://www.gameanalytics.com/blog/squeezing-more-juice-out-of-your-game-design); [Game feel, Wikipedia](https://www.wikipedia.org/wiki/Game_feel).
- Haptics: [Apple Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/playing-haptics); [Android haptics principles](https://developer.android.com/develop/ui/views/haptics/haptics-principles).
- What feels cheap: [NextPit on hyper-casual](https://nextpit.com/hyper-casual-games-worst-trend-since-loot-boxes); [SUPERJUMP](https://superjumpmagazine.com/the-problems-with-free-mobile-gaming).
- Gudauri, the Kobi gondola closing times: [PeakVisor](https://dev.peakvisor.com/ski-resort/gudauri.html); [Powderhounds](https://www.powderhounds.com/Europe/Georgia/Gudauri.aspx).
