# Games round 3: Israeli group games (3.12.2026)

Games track 1, round 3 (decision 94). Brief: `docs/handoff/2026-12-03-games-israeli-group/BRIEF.md`. Design only; nothing here is built. Rounds 1 and 2 (`research/games-new.md`, `research/games-ideas-2.md`) were rejected as a set and are not repeated.

**In one paragraph.** Three games the group already plays, in this order: **Yaniv** (the card game, with Assaf), **an explaining game for teams** (the genre of Alias, under our own name; working name `תסביר`), and **Eretz-Ir** (`ארץ עיר`) as a cheap third. Recommended build: Yaniv first against bots and offline, with a scoreboard for a table that plays with real cards, and the explaining game on one phone that is passed around. Yaniv with every friend on their own phone is the strongest version and the expensive one; it is a second stage that needs the architect, a server change and the same rules engine on three clients. A playable Hebrew mock of Yaniv against two or three bots, with one round of the explaining game, is at https://claude.ai/artifact/GfH1otcvYuMbdBjKshYo11 (source `research/games-israeli-mock.html`).

## 1. What an Israeli group plays, ranked for this trip

Six friends, hotel evenings on 10 to 14.1, a two-hour night transfer from the airport, a cafe after skiing. Scores 1 to 5.

| Game | Known to all | Whole group at once | Fits a phone | Our own name and look possible | Total | Note |
|---|---|---|---|---|---|---|
| **Yaniv** | 5 | 5 (2 to 6 and more) | 5 (five cards, short turns) | 5 (folk game, folk name) | **20** | The game of Israeli backpackers; rounds of 2 to 3 minutes |
| **Explaining game for teams** (the Alias genre) | 5 | 5 (4 to 12) | 5 (one phone is the natural form) | 4 (rules free, the name is not) | **19** | Loud, funny in the first minute, needs no network |
| **Eretz-Ir** | 5 | 5 | 4 (typing Hebrew, or paper) | 5 (folk game) | **19** | Works in a van and at a table; cheap |
| Who am I, phone on the forehead | 4 | 5 | 5 | 4 | 18 | Proposed as a second way to play the explaining game's packs, not a separate game |
| A forbidden-words variant (the Taboo genre) | 4 | 5 | 5 | 3 | 17 | A harder pack for the explaining game later; forbidden-word lists are heavy to write |
| Whist (`ויסט`, the Israeli bidding game) | 3 | 2 (exactly four) | 3 | 5 | 13 | Loved by those who know it; six friends cannot all play |
| A shedding game (the Taki genre) | 5 | 4 | 4 | 2 | 15 | The Israeli game is a protected product with its own deck; without that deck it is a generic shedding game |
| Shesh-Besh | 5 | 1 (two players) | 4 | 5 | 15 | Two players, and the stores are full of good ones |
| A tile rummy (the Rummikub genre) | 5 | 3 (up to four) | 2 (a rack of 14 tiles and a big table on a phone) | 2 | 12 | Long games, small tiles |

## 2. Names and rights

Rules and mechanics are not protected; names, artwork, the text of a rulebook and word lists are. This is commentary-level knowledge (sources at the end), **not legal advice: the team's legal check comes before any build and before any store text.**

| Game | Name we may use | What we must not use |
|---|---|---|
| Yaniv | `יניב` and `אסף`: a folk game with no publisher; several store apps already carry the name. To verify: no registered mark in Israel on the word for games | Another app's art, sounds or layout |
| Explaining game | Our own name. Working name `תסביר`; reserves `בלי המילה`, `נו, ה...`. To verify that the chosen name is free | "Alias" / `אליאס` (a brand of Tactic Games, Finland) anywhere: name, store text, keywords, in-app text; its board, cards and word lists |
| Forbidden-words pack | A pack name of our own | "Taboo" (Hasbro, from memory), its card layout and lists |
| Eretz-Ir | `ארץ עיר`: a folk paper game | "Scattergories" (Hasbro, from memory), its lists and die |
| Shedding and tile games | Not chosen | "Taki" (Shafir Games; confirmed as its maker, the registration itself not checked), "Rummikub" (owner not checked) |

All word packs are written by us. Brand names as words inside a pack (the mock has one snack name) go to the legal check too; the safe default is no brand names.

## 3. The rules as Israelis play them

**Limit of this research:** the rule pages (Pagat, Hebrew and English Wikipedia) could not be opened from this environment; the rules below come from search summaries of those pages and from memory, and each line says which. The sources agree that Yaniv has no official rules, so the app offers the common settings and remembers the table's choice.

### Yaniv

| Rule | Default | Other common settings | Basis |
|---|---|---|---|
| Deck and deal | 54 cards (two jokers), five cards each | Seven cards (one summary of the Hebrew Wikipedia page says seven is its standard; not read directly) | Pagat: five |
| Card values | Ace 1, 2 to 10 face value, J Q K 10, joker 0 | | English Wikipedia |
| A turn | Throw first, then take one card | | Search summary and memory |
| What can be thrown | One card; two or more of one rank; three or more in a row in one suit, a joker fills a gap | Jokers not allowed in a same-rank group | English Wikipedia |
| What can be taken | The top of the deck, or a card the previous player threw; from a row only the first or the last card | From a same-rank group any card (memory) | English Wikipedia |
| Slapdown (`הדבקה`) | On: a card drawn from the deck that matches the rank just thrown may be thrown at once | Off | Memory only; not confirmed by a source |
| Calling Yaniv | At 7 or less, at the start of your turn, instead of playing | At 5 or less | Hebrew and English sources |
| Assaf | Another player holds the same or less: the caller scores the hand plus 30 | Penalty 25 in the Nepali versions | Sources agree on 30 in Israel |
| Round scores | Winner 0, the others their hands | After an Assaf, whether the lowest hand scores 0 or its hand: sources differ; default 0 | To confirm with the group |
| Limit | 200; above it you are out | 100 for a short game | Hebrew sources |
| Landing exactly | Exactly 100 goes to 50, exactly 200 goes to 100 | Every multiple of 50 loses 50; exactly 50 or 100 is halved; exactly 200 back to 0 | Pagat for the default; the rest from Pagat and Hebrew sites |
| Next round | The round's winner starts | | Memory |

Origin, one line: brought to Israel by backpackers from Nepal, where it is played as Jhyap or Dhumbal (Pagat).

### The explaining game

Teams of two or more. One explains the word on the screen to their own team without saying the word or a part of it; a correct guess is a point; when the time runs out, the word on the screen is open to every team (from memory of the boxed game's rule; to confirm). Common settings: 60 seconds (30, 45, 90); a skip costs one point (free; or up to three free skips); play to a target on a track. Translating, spelling out letters and "sounds like" are usually forbidden; the table polices itself.

### Eretz-Ir

A letter is drawn by one player running silently through the alphabet until another says stop. Everyone fills one word per category (country, city, animal, plant, object, boy's name, girl's name, occupation, and whatever the table adds) starting with that letter. The first to finish stops the round. Scoring from memory, to confirm: 10 for an answer nobody else wrote, 5 for a shared one, 0 for none; some tables give 15 or 20 for the only answer in a category.

## 4. What separates a great digital card or word party game from a dull one

Search summaries of reviews and store pages; practitioner knowledge, not studies. No real app's distinctive design is copied.

**Card games**

- **The hand is the product.** Big cards, sorted without asking, the new card landing in its place. Five cards fit a phone with no overlap, which is Yaniv's luck.
- **Direct handling, not menus.** The praised mobile port of Balatro replaced "tap, then choose an action" with dragging a card to where it goes, and added a light haptic on every card. Players took to it and then missed it elsewhere.
- **Pace.** A table of friends plays a Yaniv round in two or three minutes. Bot turns of about a second, never an unskippable animation, no waiting screens.
- **One moment of drama, staged.** Yaniv has a built-in reveal: hands turn over, sums are counted, and Assaf can overturn the call. Dull apps show a result table at once; the reveal is where the game lives.
- **Battery and heat.** One store review of a celebrated card game complains about battery use "more than any card game should". Motion must be cheap.

**Word party games**

- **No props, no setup.** The phone-on-forehead genre won because nobody has to look for paper; the first card is on the screen seconds after someone says "let's play".
- **Large, legible words and distinct sounds** that survive a noisy room; correct and skip told apart by sound alone.
- **Word quality decides everything.** No repeats until a pack is used up; words the whole table knows; packs with a point of view.
- **A way to fix a mis-tap** after the round, or arguments start.

**What existing Yaniv and explaining-game apps do badly** (store reviews and listings; the Google Play pages were not reached)

- Yaniv apps: online matching with strangers is slow to start or stalls ("takes forever to get a game started"); a cooldown punishes leaving a table; ads longer than the play, coins, subscriptions; playing with friends sits behind a payment; a casino look. None is built around a group of friends who are in the same room.
- Explaining-game apps: many near-identical clones under the brand's name; generic or machine-translated word lists; listings talk about "no repeats" because repeats are the common complaint. None has local flavour.

**Our opening:** no strangers, no ads, no coins; a group that is already in the app together; a table that looks like our mountain; Hebrew written for this trip.

## 5. The choice

1. **Yaniv.** The game Pini named. Short rounds, two to six players, a reveal that makes a room shout, and five cards that fit a phone.
2. **The explaining game (`תסביר`).** The whole group around one phone, offline, with the most room for content that feels full. It is also the cheapest to build well.
3. **Eretz-Ir.** Third and small: the app is the announcer (letter, categories, clock) and each phone is an answer sheet. It works in the van from the airport.

Phone on the forehead is a second way to play the explaining game's packs (section 7), not a fourth game. Whist, shedding and tile games are not proposed.

## 6. How to implement: the options, honestly

Effort is builder-days per platform after an approved canvas. There is no shared code between the site, Android and iPhone, so every rule is built three times and must give the same result; a shared fixtures file (deals, moves, expected scores) checked on all three, as the ski-day algorithm does, is counted once.

### The network truth

- **Internet rooms** would use what the project already has: the Supabase server and its realtime channels. A Yaniv move is under a kilobyte; a whole evening is a few hundred kilobytes, so cost on roaming is not the problem. The problem is having any connection at all: fine on hotel Wi-Fi or a local SIM, unreliable in the van on the Military Road. Free plan limits (200 connections at once, 2 million messages a month) are far above our use this season.
- **Hidden hands need a referee.** If no phone may know another's cards, the server must deal and check moves: new tables, new actions in the function, a private view per player. That is a contract and permissions change: architect review first (rule 11), and deployment only with Pini's approval. The cheaper way, one phone as the dealer that knows all hands, breaks when that phone sleeps or leaves.
- **Nearby play with no internet** (Bluetooth, direct Wi-Fi) is not realistic across our three clients: Apple's nearby framework talks only to Apple devices; Google documents its nearby library for iPhone as well, but reliable Android-to-iPhone play is not something we could confirm; the site cannot do it at all. A protocol of our own over Bluetooth is a project larger than the games. **For this trip, offline means: bots, one phone passed around, and real cards with the app keeping score.**
- Only signed-in group members would send anything (the existing privacy rule), so rooms are a group feature and a reason to join one.

### Yaniv

| Option | Experience | Offline | Effort per platform | Risk | Verdict |
|---|---|---|---|---|---|
| **A. Against bots** (one to five lifts as opponents) | Good alone: the flight, the queue, a quiet hour; teaches the table's rules | Yes | Android 8 to 10, iPhone 8 to 10, site 5 to 6; fixtures tool 3 once | Low: the craft is the feel of the hand at 60 frames | **Stage 1** |
| **B. Real cards, the app keeps score** | The best table experience there is: real cards, and the phone does the sums, the +30, the exact landings, who is out, and the trip's board | Yes | 2 to 3 | Very low | **Stage 1** |
| **C. Every player on their own phone, internet room** | The strongest digital version: private hands, a shared reveal on six screens in one room; also the only way to play in a van | No (needs any connection) | Server 6 to 8 once; each client 6 to 8 more for lobby, seats, sync, reconnect, turn clock | Medium to high: three clients and a server must agree move by move; dropped connections; background and lock screen | **Stage 2, after the architect** |
| D. One phone passed around | A Yaniv turn takes five seconds; a pass and a privacy curtain every turn kills the pace | Yes | 2 on top of A | Low | Not recommended |
| E. One phone as the table, phones as hands | Needs everything in C plus a third screen role; a phone is too small to be a table for six | No | C plus 4 | High | Not now (a tablet or a TV would change this) |
| F. Nearby, no internet | As C | Yes | Unknown, large | Very high | Not recommended |

**Recommendation:** A and B together as the first slice. C as the second stage: it reuses A's engine, table and reveal, so nothing is thrown away. A bot fills an empty seat in C and takes over a player who dropped.

### The explaining game

| Option | Experience | Offline | Effort per platform | Verdict |
|---|---|---|---|---|
| **One phone passed between explainers** | The natural form; everyone looks at each other, not at screens | Yes | 4 to 5, plus the packs (section 8) | **Recommended** |
| Phone on the forehead, same packs | One guesses, the room explains; very funny for six | Yes | Apps 2 more (tilt sensing); on the site taps instead of tilt | Recommended as a second way to play |
| Every player on their own phone | Adds nothing; the game is spoken | | | No |

### Eretz-Ir

| Option | Experience | Offline | Effort per platform | Verdict |
|---|---|---|---|---|
| **One phone announces; every phone is an answer sheet; scores by reading aloud** | The paper game without paper; the argument over a doubtful answer stays at the table, where it belongs | Yes | 3 to 4 | **Recommended** |
| Rooms that compare answers automatically | Removes the arguing, which is half the game; needs the rooms of Yaniv C | No | 4 more, after C exists | Later, maybe |

### Total, honestly

- **Smallest slice that still feels excellent:** Yaniv A and B, and the explaining game with three packs. About 15 to 18 builder-days per platform, three platforms, plus 3 for fixtures, plus content (section 8), plus the canvas design before any code.
- **Stage 2:** Yaniv rooms, about 25 to 30 builder-days across the server and three clients, after an architect review and a contract.
- Eretz-Ir and the forehead way: about 5 to 6 per platform, any time after the slice.
- The site is the cheapest client of the three (the mock already proves the interaction in a browser, though it is a sketch and not code to ship).

## 7. The experience

Rules that hold for all three: no explanatory lines; short native Hebrew; the app's own look (the painted mountain in its evening and night light, the sign shape, piste colours), no green felt, no chips, no coins; scores are points only.

**Seats and players (decision 55).** Bots are Gudauri lifts: Kudebi calls early and gets caught, Soliko is careful, Sadzele waits for a very low hand, Pirveli and Shino for larger tables. Teams in the word game are piste colours: blues, reds, greens, blacks. People at a Yaniv table are a seat colour by default; whether a person's own group name may appear at the table and on the trip board is question 4.

### Yaniv

**The first minute, with no instructions.** The game opens on a dealt table, your turn. Once, on the first hand only, your best group lifts by itself for a moment and the place to throw lights up; after the throw, the deck and the card you may take glow. Three moves teach the loop. The number in your hand is always visible, and the yellow sign with the word `יניב` appears when you may call. Nothing is written beyond "your turn".

**The hand.** Five large cards in a row, never overlapping, sorted by number (one button switches to suits). A new card slides into its place and stays highlighted for a second. Suits use four colours, the piste colours: spades black, hearts red, diamonds blue, clubs green; a throw that is fanned on the table is readable from its corners alone. The joker is a snowflake; the card back is the sign arrow.

**Choosing and throwing.**

- A tap lifts a card. Cards that can join it rise slightly, so pairs and rows show themselves.
- Tapping a card that cannot join starts a new choice. There is no error state.
- A long press picks the best group that contains the card.
- Drag any lifted card upward, or flick, and the whole group goes; tapping the lit place does the same. The throw is one gesture from the thumb's resting position.
- Then one tap on the deck or on the glowing card. From a row only the two end cards glow.

**Slapdown.** The matching card arrives glowing above the hand with a white sign `הדבק!`; about two and a half seconds to tap it. A slap sound and a double pulse. Bots do it too, not always.

**The call and the reveal.** The sign sits on the thumb side, away from the drag path, mirrored for left-handed players. After the call the table dims and the hands turn over one at a time around the table, each sum counted aloud by a tick, the last hand a little slower. If someone is equal or lower, a red sign `אסף!` slams over the yellow one, the screen shakes once, the phone gives its heaviest pulse, and the +30 flies to the caller's score. This is never skipped automatically. When you are the one who catches a caller, the red sign is yours.

**The score to the limit.** A cable from the village (0) to the pass (the limit), one cabin per player. An exact landing sends the cabin sliding back down; passing the limit stops the cabin at the top station with its light off. The round table (this round, total) is one tap away. A game to 100 takes about ten minutes, to 200 about twenty-five.

**Pace.** Bots play in about a second and a tap skips their motion. No splash, no matchmaking, no "loading".

**Sound and haptics.** Paper on wood, a soft thump on a throw, a slap, a rising three notes for Yaniv, a drum and a low fall for Assaf. Haptics: a tick on lift, a medium pulse on a throw, a double on a slapdown, the heavy pattern on Assaf only. All optional, off with the phone's silent mode. **The touch that would make it memorable is the two words shouted by a real voice;** better still, each player records their own `יניב` and `אסף` once, kept only on the phone. We have no voice tool; see section 10.

**One hand, left hand, right to left.** Everything you touch is in the lower 60 percent; opponents at the top are for reading only. Left-handed mode mirrors the sign and the sort button. Text is right to left; cards and numbers stay left to right in rising order, as printed cards are.

**A small or empty table.** Two players is a real game. An empty seat can be filled by a lift. In a room, a player who leaves is replaced by a bot holding their hand until they return.

**Interruptions.** Against bots the game freezes on a phone call or an app switch and returns to the same card. In a room: a 30-second ring around the seat; when it runs out the app plays the plain move (highest card, take from the deck); after three such turns a bot takes over until the player is back; a reconnect restores the table from the server. If the whole room loses the network, the table waits.

**With real cards (option B).** Enter each hand's sum (or tap who called and who caught); the app does the 30, the landings and the eliminations, and says whose deal it is. One screen, big numbers, usable by the person nearest the phone.

**What a table remembers.** A board for the trip: games won, Assafs caught and suffered, exact landings, the longest losing streak. At the end of a night, the app draws one forfeit for the loser from a list the group can edit (makes the coffee tomorrow, carries everyone's skis to the lift, last in the shower). Points and jokes only; nothing that looks like money.

### The explaining game (`תסביר`)

**The first minute.** Choose two to four teams by colour and tap start. The screen says whose turn it is in the team's colour; the phone is handed to the explainer.

**The round.** The word stands on a white sign, as large as fits. The lower third of the screen is one green surface, `נכון`, that the thumb finds without looking; `דלג` is smaller and on the far side, so it is never hit by mistake. A new word slides in at once. The clock is the sun going down to the ridge; the last five seconds tick and pulse. The buzzer is long and unmistakable.

**The end of a round.** The last word stays up: "time is up, who guessed?" with the team colours and "nobody". Then the list of the round's words, each tappable to correct a mis-tap, and the total. Teams climb the cable from the village to the pass; at two stations on the way the next word is open to all teams.

**Settings.** Time (30, 45, 60, 90), skip (minus one, free, three free), length of the climb. Remembered.

**On the forehead.** The phone is held to the forehead in landscape; the room explains; tilt down for correct, up for skip, with a sound for each. Same packs.

**Interruptions.** A call or an app switch pauses the clock; the current word is replaced, not lost as a point.

**Right to left and hands.** The green surface spans the width, so it serves both hands; left-handed mode swaps the side of the skip.

### Eretz-Ir

The letter is drawn the way it is done at the table: letters run on the screen and anyone taps "stop" (final letters are never drawn; the hard letters can be switched off). Each phone shows the categories as a sheet to fill; the first to finish taps "finished" and the others get ten seconds. Then the app walks through the categories one at a time, everyone reads aloud, and each player taps 10, 5 or 0 on their own phone. One phone alone with paper works too: it shows the letter, the categories and the clock. Categories: the classic eight, and trip ones written by us (something you take on a ski trip, an excuse not to get up in the morning, a dish, something shouted on a slope).

## 8. Content, so the games feel full

| What | Amount at launch | Written by | Checked by |
|---|---|---|---|
| Explaining packs: general (600 words), skiing and the mountain (200), Georgia and food (150), the Israeli trip abroad (200), the nineties and school days (200), verbs only, a harder pack (150) | about 1,500 | The strongest model, in Hebrew from the start, not translated | A native reader (Pini or a friend) reads every word; the rule: a 30-year-old Israeli can explain it in ten seconds; anything doubtful is cut |
| A forbidden-words pack | Later | | |
| Eretz-Ir categories | 8 classic and about 30 of ours | Same | Same |
| Lift personalities for Yaniv (five bots; a few short lines each when they win, lose or are caught) | about 40 lines | Same; dry, short | Pini's ear: these lines are the humour of the game |
| Forfeits for the night's loser | about 25, editable by the group | Same | Pini |
| The trip board's titles (most Assafs caught, most landings) | about 10 | Same | Pini |

No word repeats until a pack is used up (remembered on the phone). Packs are files of our own; nothing is taken from a boxed game. The mock's 120 words are a first draft to judge the tone.

**Languages.** Yaniv has almost no text and ships in all four languages. Word packs cannot be translated; they must be written natively per language. Recommendation: the explaining game and Eretz-Ir are Hebrew only at launch and are not shown in the other languages, the way Gudauri-only features are hidden on other resorts. Russian is the natural second language later, with a native writer.

## 9. Risks

1. **Three engines that disagree.** One wrong edge case (a joker at the end of a row, an exact landing) and two phones show different scores. Fixtures on all three platforms from the first day.
2. **Rooms.** Realtime sync, reconnects and locked phones are the hard part of stage 2; it must not delay stage 1.
3. **Names and marks.** Section 2; legal before the canvas is final and before store text.
4. **Store ratings.** A game with playing cards can raise the "simulated gambling" question in both stores. Yaniv has no stakes; the design keeps it that way (no chips, coins or bets), and the store session answers the questionnaires.
5. **Word quality.** A weak pack kills the game in one round. A human read of every word is not optional.
6. **Hebrew-only games in a four-language app**, and decision 55 on names: Pini's decisions (questions 4 and 5).
7. **House rules.** A table that plays differently from our default will call the app wrong. Settings are visible before the first deal and remembered per group.

## 10. Limits met in this research

- **No model limit.** The work did not need more than was available.
- **Tools we lack:** voice (the two shouted words; a recorded Hebrew voice, or the players' own recordings, which needs only a design decision), and, optionally, drawn court cards (J, Q, K as figures in a Georgian or ski style need an illustrator, the same gap as the companion character; letters alone are enough to ship).
- **Sources.** The rule pages could not be opened from this environment, so Yaniv's rules rest on search summaries and memory, marked per line in section 3. The slapdown rule, the Assaf scoring detail, Eretz-Ir's scoring and the "last word is open to all" rule are from memory. Trademark registrations were not checked in any register.
- **The mock** was run in a desktop browser by script (full rounds, the call, Assaf, slapdown, the word round; no errors) and not on a real phone. Its bots are simple, its look is a sketch, and it has no rooms.

## 11. Open questions for Pini

1. **Which games go to the canvas?** Recommendation: Yaniv and the explaining game now; Eretz-Ir right after them.
2. **Yaniv with friends, each on their own phone: yes, and when?** Recommendation: yes, as stage 2 after an architect review; stage 1 is bots, offline, and the scoreboard for real cards, so the group has something excellent on the trip even with no network.
3. **How does your table play?** Proposed defaults: five cards, Yaniv at 7, Assaf costs 30 and the catcher scores 0, play to 200, exactly 100 goes to 50 and 200 to 100, slapdown on. All of them are settings; the defaults should be yours.
4. **Names at the table (decision 55).** A scoreboard of colours is hard to read. Recommendation: at a table of your own group, show the name each member already uses in the group; bots stay lifts; no names anywhere else.
5. **Hebrew only for the word games, and the name.** Recommendation: the explaining game and Eretz-Ir in Hebrew only, hidden in other languages; Yaniv in all four. Working name `תסביר`, to be cleared by legal; the name "Alias" is not used anywhere.

## The mock

`research/games-israeli-mock.html`, published as a private artifact: https://claude.ai/artifact/GfH1otcvYuMbdBjKshYo11

- **Yaniv:** one to three lift bots; tap, long press and drag to throw; deck or end card to take; slapdown; the call, the reveal and Assaf; scores to 100 or 200 with exact landings; Yaniv at 7 or 5. Sound is off until switched on.
- **The explaining game:** two teams, 45 or 60 seconds, correct and skip, the open last word, the review list, play to 20. About 120 words of local flavour.
- **It is not:** the design, the app, rooms with friends, good bots, or a checked word pack. Rules in the mock that differ from the proposed defaults: every multiple of 50 loses 50 (so that a short game to 100 has a landing).

## Sources

- Yaniv rules and variants: [Pagat, Yaniv](https://www.pagat.com/draw/yaniv.html); [Wikipedia, Yaniv (card game)](https://en.wikipedia.org/wiki/Yaniv_(card_game)); [Hebrew Wikipedia, יניב (משחק)](https://he.wikipedia.org/wiki/%D7%99%D7%A0%D7%99%D7%91_(%D7%9E%D7%A9%D7%97%D7%A7)); [Hamichlol, יניב (משחק)](https://www.hamichlol.org.il/%D7%99%D7%A0%D7%99%D7%91_(%D7%9E%D7%A9%D7%97%D7%A7)); [Official Game Rules, Yaniv](https://officialgamerules.org/game-rules/yaniv/); [Card Rules Plus, Yaniv](https://cardrulesplus.com/games/yaniv/); [Board Game Arena, Yaniv](https://en.boardgamearena.com/gamepanel?game=yaniv). Read as search summaries only.
- Yaniv apps: [App Store, Yaniv](https://apps.apple.com/app/yaniv/id397614908) and other store listings of Yaniv apps (reviews on slow matching, cooldowns, ads and paid play with friends).
- The explaining game: [Wikipedia, Alias (board game)](https://www.wikipedia.org/wiki/Alias_(board_game)); [Tactic, Alias game concept 2015](https://files.tactic.net/public/catalogues/2015/Alias_Game_Concept_2015.pdf); [Alias Original rules](https://fgbradleys.com/wp-content/uploads/rules/Alias%20Original%20-%20rules.pdf); [ice.co.il on Alias in Israel](https://www.ice.co.il/culture/news/article/1138110); store listings of explaining-game apps.
- Eretz-Ir: [Hamichlol, ארץ עיר](https://www.hamichlol.org.il/%D7%90%D7%A8%D7%A5_%D7%A2%D7%99%D7%A8).
- Taki and its maker: [Maariv on Taki](https://www.maariv.co.il/news/israel/Article-969087); [Arutz 7, Haim Shafir](https://www.inn.co.il/news/411379).
- Card feel on a phone: [Shacknews, Balatro mobile impressions](https://shacknews.com/article/141549/balatro-mobile-impressions); [Engadget, Balatro mobile](https://www.engadget.com/gaming/balatro-is-an-almost-perfect-mobile-port-163050971.html); [App Store, Balatro](https://apps.apple.com/us/app/balatro/id6502453075).
- Word party games: [Desirability Lab, Heads Up](https://desirabilitylab.com/posts/heads-up-challenge-5); [App Store, Heads Up](https://apps.apple.com/au/app/heads-up/id623592465).
- Rules, names and clones: [American Bar Association, why game rules are not protected expression](https://www.americanbar.org/groups/intellectual_property_law/resources/landslide/archive/why-videogame-rules-are-not-expression-protected-copyright-law/); [Techdirt on game clones and trademark](https://www.techdirt.com/2011/02/22/how-lawyers-settlers-catan-abuse-ip-law-to-take-down-perfectly-legal-competitors/); [Fortune, Wordle clone takedowns](https://fortune.com/2024/03/13/new-york-times-wordle-clones-copyright-knock-offs/).
- Network: [Supabase, Realtime limits](https://supabase.com/docs/guides/realtime/limits); [Google, Nearby Connections overview](https://developers.google.com/nearby/connections/overview); [Apple developer forums, Multipeer over Bluetooth](https://developer.apple.com/forums/thread/809565).
