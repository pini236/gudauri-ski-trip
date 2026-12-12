# Yaniv: the haptics table (3.12.2026)

The five patterns (tick, thump, double, slam, rise) and their iPhone and Android calls are defined once in `SOUND-HAPTICS-PRINCIPLES.md`, section 6. This table says which event gets which. The site has no haptics (the prototype uses `navigator.vibrate` only to show the timing on Android Chrome).

Rules: one haptic per event; only **my** actions and the table's big moments are felt; bots' ordinary moves are never felt; the haptic fires on the contact frame, not when the motion starts.

| Event | Pattern | When exactly | Not when |
|---|---|---|---|
| Lift a card, put it back, join a group | tick | on the finger | |
| Long press picks the best group | thump | at 380 ms, when the group lifts | |
| A drag starts | tick | when the card leaves the row | |
| My throw lands | thump | frame 200 of the flight | a throw that sprang back |
| I take a card | thump | when it reaches the hand | |
| My turn begins | soft (a single light impact, 12 ms on Android) | with the hand rising | the first turn after the deal (the deal itself is the cue) |
| Slapdown window opens | tick | with the stamp | |
| **I slap down** | double | the hit frame | a bot's slapdown |
| Yaniv is called, by anyone | rise | with the first note | |
| Each card of the reveal | tick | with its wooden tick | reduced-motion mode keeps it: it is the count |
| The held breath | soft | first heartbeat | |
| **Assaf, on anyone** | slam | the hit frame of the red stamp | a second catcher in the same round (thump) |
| The 30 lands on the caller | thump | the last of the six ticks | |
| Nobody caught the caller | rise | with the four notes | |
| My token stops on the route | thump | the stop | other seats' tokens |
| An exact landing, any seat | double | the bell | |
| I pass the limit | slam | when my token turns grey | others passing the limit |
| I win the game | rise | with the stamp | |
| A switch or a choice in a sheet | tick | on the finger | |
| A refused entry on the scoreboard (a caller with more than the call allows) | double | with the row's shake | |

Real cards (the scoreboard): the same events for the stamps and the route; every seat's token stop is a thump there, because the phone lies on the table and the whole table should feel the score move.

Rooms (stage 2): the same as against bots, with every player's phone giving the slam on Assaf at the same moment (the server's reveal time, not the local animation clock): six phones buzzing on one table is the point.

Settings: one switch, shared with the other evening games; the system's own haptics setting wins; low-power mode on iPhone silently drops the slam's tail.
