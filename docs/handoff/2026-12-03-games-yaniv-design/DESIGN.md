# Yaniv with Assaf: the design (3.12.2026)

Decision 95, brief `docs/handoff/2026-12-03-games-evening-design/YANIV.md`. Design only: nothing under `site/`, `app/` or `server/` changed. Waiting for Pini.

- **Play it:** https://claude.ai/artifact/DgN528b6mzD4bVizDykZys (private). The real rules against one to five lifts, the real-cards scoreboard, motion, effects, synthesised sound, vibration on Android Chrome.
- **The canvas:** https://claude.ai/artifact/WhEKb7ivfPrg68nDi4mW94 ("Gudi: יניב").
- **The look:** `design/games-yaniv/DESIGN-LANGUAGE.md`, "ink on cloth and paper". Pini ruled on 3.12.2026 that the games get a language of their own: nothing of the old site's look (the yellow sign) and no obligation to the app's.
- Tables: `design/games-yaniv/MOTION.md`, `SOUND.md`, `HAPTICS.md`, `SOUND-HAPTICS-PRINCIPLES.md`. Rules: `RULES.md`. Fixtures: `FIXTURES.md`. Words and lines: `CONTENT.md`. Builders: `HANDOFF.md`.

## The experience in one paragraph

You open the game onto a blue printed tablecloth under one lamp. A tap deals. Five large cards lie under your thumb; you lift one and the ones that go with it rise by themselves; you push them up and they land on the table with weight. You take a card. The lifts play in about a second each. When your hand is 7 or less, a cream stamp with the word `יניב` appears by your thumb. You press it: the room goes dark, the hands come up into the lamp one at a time and are counted aloud by a tick, the last one slowly. If someone has the same or less, a red stamp `אסף!` comes down on yours so hard that the lamp swings. The points ride along a stitched route to the pass. Then it waits for you.

## Screens and states (all are in the prototype unless marked "board only")

| # | Screen | States designed |
|---|---|---|
| 1 | **Before the deal** | the cloth, the title stamp, a fanned hand; who sits (one to five lifts, tap to add or remove, at least one); the limit (100 or 200); the table's rules in one line that opens a sheet; `לחלק`; `קלפים אמיתיים, אנחנו סופרים` |
| 2 | **Table rules** (sheet) | Yaniv at 7 or 5; Assaf costs 30 or 25; landing exact / every 50 / none; slapdown; lowest scores 0; joker in a pair; 5 or 7 cards; then the phone's own: sound, vibration, left hand, less motion, language, your voice |
| 3 | **The table** | my turn; a bot's turn (thinking ring); 2 to 6 seats; 3 to 7 cards in hand; the route with a token per seat |
| 4 | **The hand** | nothing chosen; one card lifted and its partners risen; a pair; a row with a joker in the gap; a choice that is not yet a throw (two cards of a row: the third rises, the place stays dark); a new choice instead of an error; long press; dragging; sprung back; sorted by number or by suit |
| 5 | **Taking** | the deck glows; the takeable card glows; from a row only the two ends glow; the new card ringed in the hand for a second |
| 6 | **Slapdown** | the window (card over the hand, the stamp, the bar, four ticks); slapped; missed; a bot's slapdown and its line |
| 7 | **The call** | the stamp by the thumb (right hand, left hand); the number in the hand turned cream |
| 8 | **The reveal** | the stamp landed; the caller's hand; the hands around the table; the held breath; nobody caught the caller; Assaf; Assaf when the red stamp is mine; a second catcher; the 30; the route (points riding, an exact landing, a seat past the limit); the line of a lift and `עוד סיבוב` |
| 9 | **The round table** (sheet, a tap on the route) | every round, every seat, zeros in amber, a caught caller in red, totals |
| 10 | **Pause** (sheet) | continue; the phone's switches; new game |
| 11 | **The end** | I won (stamp, specks, standings, three numbers); a lift won (its name, its line); one tap to play again |
| 12 | **Real cards** (the scoreboard) | before the first round (2 to 6 seats); idle with whose deal it is; tap who called; the keypad, hand by hand; a caller with more than 7 refused softly; the stamps; the route; an exact landing; a seat out; the winner; undo the last round; seats as shapes, or with group names |
| 13 | **Your voice** (sheet) | record `יניב` and `אסף` once; play; replace. Design only in the prototype. |
| 14 | **Rooms** (stage 2; boards only) | the lobby (who is in, an empty seat a lift can take, invite from the group); my turn with the 30-second bar; another player's clock; a seat a lift is holding for someone who left; the table waiting for the network |
| 15 | **Edges** | two players; six players; seven cards; large text; reduced motion; English, Russian, Georgian; left hand |

There is no loading screen, no splash, no tutorial, no error dialog. The only "error" in the game is a card that springs back.

## The first minute, with no instructions

1. The table is dealt and it is your turn (the first game always starts with you).
2. 650 ms later your best group lifts by itself, one card after another, and the place to throw lights; a soft streak of light runs twice from the group to the place.
3. You tap the place, or push the cards up. They land.
4. The deck and the card you may take glow. You tap one. It slides into its place.
5. The lifts play. From now on nothing lifts by itself again: the game remembers that you were shown.

The only word on the table in that minute is `תורך`.

## One hand, either hand

Everything you touch is in the lower 60 percent of the screen: the hand (centre at 74 percent of the height), the call stamp, the sort button, the deck and the pile (from 39 percent down). The seats and the route above are for reading; the route opens the round table on a tap, which is never needed to play. The call stamp sits on the thumb's side and outside the path of a drag; left-handed mode swaps it with the sort button. Text is right to left; cards and numbers run left to right in rising order, as on printed cards.

## Seats and names (decision 55; open question 4)

A seat is a colour **and** a shape: circle (the phone's owner), triangle, square, diamond, pentagon, hexagon. Lifts carry their names. People at a table (rooms, the scoreboard) are designed both ways: shapes only, and with the name the member already uses in the group. The scoreboard with shapes alone works for four; at six it is hard to say "who is the pentagon". Recommendation: names at a table of your own group, nowhere else.

## Interruptions

- **A call, an app switch, the screen locking**: every clock in the game stops (bots, the slapdown window, the reveal). The game is saved at every turn. Coming back shows the same table and the same card; a reveal that was interrupted starts again from its first beat (it is never auto-skipped). The game does not keep the screen awake.
- **The app is killed**: the next opening goes straight to the table at the start of the turn that was in play (the prototype does this through `localStorage`).
- **A very slow bot** does not exist: a bot's think time is capped at 1.5 s and a tap skips it.
- **An interrupted call in a room** (stage 2): the server holds the reveal's start time; a phone that returns late jumps to the current beat.
- **The empty table**: against bots there is always at least one lift. In a room an empty seat is offered to a lift; a room with one person offers lifts or waits.

## Accessibility, as part of the design

- Suits are four colours and four shapes; court cards add a filled lower half and one to three diamonds; the joker is a star with a `0`.
- Seats are a colour and a shape everywhere, including the stamp of whoever caught the caller.
- Cream on cloth and ink on paper are both above 7:1. Red is never the only signal: an Assaf is also a word, a shape and a position (on top).
- Reduced motion and large text: `design/games-yaniv/MOTION.md`, last section. Sound off and vibration off lose nothing that matters: every sound has a visible twin.
- Screen reader order on the table: the route summary ("you 41, Kudebi 37, ..."), the seats with their card counts, the table (the cards that may be taken), my hand left to right (each card a button with its name and "chosen"), the sum, the call. The reveal is announced as: who called and with how much; each hand's total; "Assaf by ..." or "safe"; each seat's new total. The prototype carries the labels and a live region; a real screen-reader pass belongs to the builds.
- Touch targets: cards 68 x 100; every button at least 44 x 44. A keyboard path exists on the site (1 to 7 choose, Enter throws, D takes from the deck, Y calls, Space slaps).

## Open questions for Pini (six, each with a recommendation)

1. **The new look, "ink on cloth and paper".** Is this the game's language? Recommendation: yes; if it is close but not there, say which of the three (cloth, cards, stamps) to push.
2. **The route with tokens instead of the cable and cabins.** I dropped the drawn cable because it belonged to the app's look, and kept the idea (village to pass, slide back on an exact landing). Recommendation: keep the route; say if you miss the cabins.
3. **How your table plays.** Still the research's defaults (five cards, Yaniv at 7, Assaf 30, the lowest gets 0, to 200, exact landings, slapdown on). Recommendation: confirm or correct in one message; all are settings anyway.
4. **Names at the table (decision 55).** Recommendation: the group's own names at a table of your group (rooms and the scoreboard), shapes everywhere else; lifts keep their names.
5. **The two shouted words.** A recorded friend's voice, each player's own recording (kept on the phone only; needs the microphone permission and a policy line), both, or neither. Recommendation: the player's own recording, with no voice as the default.
6. **An illustrator and a sound designer.** Drawn court cards and a real block-print cloth (two to three days of an illustrator), and a real sound set (two to three days, or a library). The game ships without them; they are what would turn "very good" into "nobody has seen a Yaniv like this". Recommendation: the sound set first.

## Gates that are not this session's

Pini's approval of the canvas and the look; a rules check with people who play (`RULES.md`, last section); a native read of every Hebrew line (`CONTENT.md`); a native writer for Russian and Georgian lines and a reader for the drafted UI words; a Georgian eye on the cloth pattern; the legal check of the name `יניב`, the store text, the fonts' licences; the store answers on "simulated gambling" (the design has no stakes, chips or coins); the architect's review (the fixtures' place in `tools/fixtures/`, measurement events, stage 2 rooms: server as the only dealer and judge, a contract change); the microphone permission and the policy line if the own-voice way is chosen; a test on real phones (nothing here was held in a hand).
