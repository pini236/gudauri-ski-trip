# Yaniv: the written content (3.12.2026)

Everything here was written by a model. **Pini's ear (or a friend's) on every Hebrew line is a gate**: these lines are the humour of the game. Source of truth for the lines and UI words: `design/games-yaniv/prototype/src/text.js`.

## The five lifts

| Lift | How it plays | What shows on the table | Thinks for | Caught on its calls (1,200 test games) |
|---|---|---|---|---|
| **Kudebi** | calls the moment it may; sheds points now, builds nothing | the early call; the Assaf it walks into | 0.4 to 0.65 s | 29% |
| **Soliko** | counts twice; calls at 3 or less, or at 5 early in a round when nobody is short of cards | long quiet turns, few surprises | 0.8 to 1.25 s | 17% |
| **Sadzele** | waits for 2 or less; loves low cards from the table | takes your aces; calls late and safe | 0.9 to 1.5 s | 9% |
| **Pirveli** | the first lift, the beginner: sometimes just throws its highest card and takes from the deck | odd throws; a lucky call | 0.6 to 1.0 s | 25% |
| **Shino** | the connecting road: builds rows, even long ones | holds three cards of a suit for too long | 0.7 to 1.15 s | 18% |

Order of joining a table: Kudebi, Soliko, Sadzele, then Pirveli and Shino for larger tables. A lift's colour and shape are fixed (seat table in `DESIGN-LANGUAGE.md`). Lifts never get titles on the trip board and never draw a forfeit.

## The lines (40: eight per lift)

A lift speaks at most once a round, in a paper bubble, never during the reveal itself. When: it calls (`call`); it is caught (`caught`); it catches someone (`catch`); it wins a round cleanly (`win`); it slaps a card down, about six times in ten (`slap`); it passes the limit (`out`); it wins the game (`champ`); the player called and it was left with 25 or more (`stuck`).

| | Kudebi | Soliko | Sadzele | Pirveli | Shino |
|---|---|---|---|---|---|
| call | יניב. לא חיכיתי, לא אחכה. | ספרתי פעמיים. יניב. | עכשיו אפשר. יניב. | רגע, זה נחשב? יניב. | הגעתי. בדרך הארוכה. |
| caught | שוב. מי היה מאמין. | זה לא היה בתוכנית. | חיכיתי יותר מדי. | אה. ככה זה עובד. | ניסיתי קיצור דרך. טעות. |
| catch | גם שעון מקולקל צודק. | חיכיתי לזה בסבלנות. | למטה תמיד יש מקום. | אני? תפסתי? | בסוף כולם עוברים אצלי. |
| win | אמרתי שזה עובד. | לאט, ובלי הפתעות. | היה שווה לחכות. | פעם ראשונה שלי. | ישר ושטוח, כמו שאני אוהב. |
| slap | ראיתם? ראיתם. | במקרה. לא לספר. | נפל לי מלמעלה. | לחצתי בטעות. | זה היה בדרך. |
| out | נסגרתי בגלל רוח. | יוצא מסודר. | מלמעלה רואים הכול. גם את זה. | היה נחמד, תודה. | ממשיך ברגל. |
| champ | מהר וטוב. בעיקר מהר. | לא מיהרתי לשום מקום. | מי שמחכה, מגיע. | מזל של מתחילים. | לאט, אבל עם כולם. |
| stuck | עוד רגע הייתי קורא. | היה לי קלף אחד מיותר. | עוד סיבוב אחד והייתי שם. | שכחתי שסופרים. | חיכיתי לקלף שיחבר. |

English versions of all 40 are in `text.js` (written with the Hebrew, short enough to carry the joke). **Russian and Georgian lines are not written**: a dry one-liner does not survive a model's translation into a language nobody here reads; in those languages the lifts stay silent (the bubble is skipped) until a native writer does them. The design does not depend on the lines.

## The words of the game (four languages)

22 words for play, 18 more for settings and the scoreboard; all in `text.js`. The ones that matter:

| | Hebrew | English | Russian (draft, unread) | Georgian (draft, unread) |
|---|---|---|---|---|
| the call | יניב | Yaniv | Янив | იანივ |
| the catch | אסף! | Assaf! | Асаф! | ასაფ! |
| slapdown | הדבק! | Slap! | Клади! | დადე! |
| your turn | תורך | Your turn | Твой ход | შენი სვლაა |
| deal | לחלק | Deal | Раздать | დარიგება |
| next round | עוד סיבוב | Next round | Ещё раунд | კიდევ რაუნდი |
| you won | ניצחת | You won | Победа | მოიგე |
| real cards | קלפים אמיתיים, אנחנו סופרים | Real cards, we keep score | Настоящие карты, мы считаем | ნამდვილი კარტი, ჩვენ ვითვლით |

Hebrew notes: `תורך`, `ניצחת` and `לחלק` are chosen because they read the same for a man and a woman. The seat of the phone's owner is `אני`. Nothing on the table explains anything: there is no rules text in the game at all (the first hand teaches by light).

## What Yaniv gives the trip board and the forfeit (the explaining-game session designs those screens)

Agreed by message with that session (3.12.2026). Per finished game the app keeps, on the phone only:

- the mode (bots, real cards, room), the date of the night, the seats (shape and colour; a group name only if Pini allows it, decision 55);
- per round: who called, each hand's total, the gains, the landings, who went out (this is `HIST` in the prototype; any streak or title can be computed from it);
- per seat: rounds won, clean calls, Assafs caught, Assafs suffered, exact landings, slapdowns (the engine's `stats`);
- the winner, and the **loser**: the first seat knocked out, people only (against bots there is no forfeit).

Titles the numbers can carry (seeds for that session, Hebrew to be read by Pini): `הכי הרבה אסף`, `נתפס הכי הרבה`, `נוחת בול` (exact landings), `יד מהירה` (slapdowns), `חזר מהמתים` (won from the highest total), `יניב הכי נמוך`.

Forfeit seeds for the loser (that session owns the list and its screen; the group edits it): `מכין קפה לכולם מחר בבוקר`, `סוחב את המגלשיים של כולם לרכבל`, `אחרון במקלחת`, `קונה חצ׳פורי`, `יושב באמצע במונית חזרה`, `מעיר את כולם בשבע`, `מחלק את הקלפים כל הערב מחר`, `שר את השיר שבוחרים לו`. Points and jokes only; nothing with money.
