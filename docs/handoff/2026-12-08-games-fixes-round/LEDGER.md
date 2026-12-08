# Games fixes ledger (Pini sends, 8.12.2026)

One row per fix Pini sends. States: NEW, IN-BRANCH (with SHA), DESIGN (sent to the manager), IDEA, VERIFIED (Pini checked it on a phone).

| Id | Platform | Area | What Pini saw or wants | Type | State |
|---|---|---|---|---|---|
| G-1 | both | אליאס tile | The picture showed the sample words `פרה על הכביש` and read as a random sentence; it must read as the game אליאס. The card now draws the game name (Android `eb8bcbd`, iPhone `c18c299`, both unmerged). | design | IN-BRANCH |
| G-2 | both | Yaniv cards | Card faces and backs look bad; must look much nicer and authentic. | design | STILLS-FOR-PINI (artifact 3WqvmQED15mdrn6f5NsjvN, waiting for his word) |
| G-3 | both | Yaniv table | Dragging a card is a bad experience; a tap must be enough. The game must feel intuitive and inviting. Pini: the canvas version was nicer; the app must beat it. | design | IN-BRANCH 98d88ca (claude/games-fix-android-2, Android) |
| G-4 | both | Yaniv score wheels | The score numbers at the top (three digits per player, grey leading zeros) do not look like a real, authentic rotating number wheel. Needs to look better. | design | STILLS-FOR-PINI (artifact 3WqvmQED15mdrn6f5NsjvN, waiting for his word) |
| G-5 | both | Yaniv score wheels | The hatched lines under the score numbers are unclear and have no visible purpose; remove or explain by design. | design | STILLS-FOR-PINI (artifact 3WqvmQED15mdrn6f5NsjvN, waiting for his word) |
| G-6 | both | Yaniv hand | Bug: with two identical cards (same code, two decks) tapping one selects both (selection keyed by card code in `YanivTable.kt` `sel` and iOS `YanivModel.selected`); must key by card instance. | bug | IN-BRANCH 98d88ca (claude/games-fix-android-2, Android) |
| G-7 | both | Yaniv motion | No card motion; everything is sharp. Wanted as in the canvas: the deal at the start, opponents' cards moving, every state change animated. | design | IN-BRANCH 01c14bc (Android) |
| G-8 | both | Yaniv sound | Sounds must be much more authentic, nice and fitting; search the web for suitable ones (round result especially). CC0 register `licenses/sounds.md`. | design | IN-BRANCH 592efd0 (Android) |
| G-9 | both | Yaniv reveal | At a round result the canvas revealed card after card (drama); the app must too, and show who called Assaf and each player's result. | design | IN-BRANCH c1d2c73 (Android) |
| G-10 | both | אליאס | The whole game (setup, stamp card, clock, forehead) is still in the old design language; it must use the new games language. (Screens attached by Pini: setup, stamp card with wheels.) | design | IN-BRANCH 92aa277 (Android) |
| G-11 | both | Process | Pini: use Opus for the design and experience fixes if needed; changes of look go to the canvas first (rule 7). | idea | SETTLED (Opus) |
| G-12 | both | Yaniv card fronts | Fronts 9 and 10 crowd the corner index; the pips need margins. | design | APPROVED, session 3 builds |
| G-13 | both | Yaniv card fronts | King, queen and jack must show drawn figures with a small letter in the corners, like real cards. | design | APPROVED, session 3 builds |
| G-14 | both | Yaniv joker | The joker does not read as a joker; replace it. | design | APPROVED, session 3 builds |
| G-15 | both | Yaniv card corners | Corner number or letter is pushed against the card frame; not enough spacing (repeat complaint). | design | DESIGN-ROUTED (session 3) |
| G-16 | both | Games page, wide Yaniv tile | In the continue state (build 0.1.1278) a grey full-height band sits at the seam between the picture and the empty side; caption and title sit on it; looks dirty. | design | DESIGN-ROUTED (session 3) |
| G-17 | both | Yaniv table | (0.1.1278) The dashed throw frame is not tied to the piles (half hidden behind both, a stray partial rectangle) and a grey `28` count sits under the wrong pile. | design | DESIGN-ROUTED (session 3, after G-15 and G-16) |
| G-18 | both | Yaniv table | (0.1.1278) When several cards are thrown together the group overlaps so much that the cards and their numbers cannot be read. | design | DESIGN-ROUTED (session 3, after G-15 to G-17) |
| G-19 | both | Yaniv reveal | (0.1.1278) End-of-round reveal: the result rows are translucent and the table piles show through (a deck back sits on the `16` total); confusing and unreadable. | design | DESIGN-ROUTED (session 3) |
