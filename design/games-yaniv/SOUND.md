# Yaniv: the sound table (3.12.2026)

Family rules: `SOUND-HAPTICS-PRINCIPLES.md` (materials, the key of D pentatonic, three sizes, when sound must not play).
The prototype plays every row below, synthesised (`prototype/src/audio.js`); the "prototype" column says how, the "real set" column what to record or license.

| Event (class) | Character | Length | Pitch | Layers | Size | Must not play | Screen reader says | Prototype | Real set |
|---|---|---|---|---|---|---|---|---|---|
| Lift a card (`touch.pick`) | one card's edge leaving the table | 30 ms | none | paper tick + a faint click | touch | when a drag starts (the drag has its own tick) | the card's name, "chosen" | high-passed noise + 1.5 kHz blip | 3 takes of a card lifted by a nail |
| A card joins a group (`good.small`) | the same, with a small note | 160 ms | A5 | paper + struck note | touch | | "pair" / "row of three" | noise + note | card tick + kalimba A5 |
| Put a card back (`touch.drop`) | a card let go | 40 ms | none | soft paper | touch | | "put back" | band noise 1.5 kHz | 3 takes |
| Cards moving (`move.deal`, slide) | a card sliding over cloth | 70 to 110 ms | none; each card of a deal a hair higher | air + paper | move | bot moves the player skipped | | band noise 2.0 to 2.6 kHz, slow attack | 3 slides on cloth |
| Riffle (new round, reshuffle) | a deck squared and riffled | 320 ms | rising | 14 quick ticks | move | | "new round" | 14 noise ticks | one real riffle |
| A throw lands (`move.put`) | cards on a clothed wooden table | 100 ms | 150 to 68 Hz thump | thump + paper slap (two or more cards add a flutter) | move | | whose throw and the cards | sine drop + low noise | 3 thumps, single and multi |
| Take a card (`move.take`) | a card pulled and tucked in | 130 ms | none | slide + a soft tuck | move | | the card taken, or "from the deck" | two noise bursts | 3 takes |
| My turn | nothing | | | | | | "your turn" | | a haptic only |
| Slapdown window opens (`sign` class: `stamp.in`) | "look!" | 220 ms | E5 then A5 | two struck notes | move | | "slap it down" | two notes | kalimba pair |
| The window's seconds (`clock.tick`, `clock.last`) | a dry wooden tick, four in 2.5 s, the last two harder | 35 ms each | A4 | wood | touch | | | triangle A4 + noise | wood block |
| **Slapdown** (`moment`, small) | a palm on the table | 160 ms | 125 to 48 Hz | broadband slap + thump + a crack | moment | | "slapped down" | noise + sine drop | a real slap, 2 takes |
| Window missed | the take sound | | | | | | "kept" | | |
| **Yaniv is called** (`good.big`, `voice.call`) | bright, sure, short | 1.2 s | D5, F#5, A5 rising | three struck notes + a breath of air; the voice (if any) on top, 150 ms after the first note | moment | the first sound after a phone call ends (fade in) | "Yaniv, by" the seat | three notes + shimmer + whoosh | kalimba or struck metal, tuned; the voice |
| The stamp lands | a rubber stamp on a wooden table | 60 ms | 330 to 170 Hz | knock + a click | move | | | sine drop + noise | a real stamp on wood, 3 takes |
| A card of the reveal (`move.flip`) | a wooden tick that climbs as the sum grows | 40 ms | 520 Hz + 16 Hz per point of the running sum | tick + paper | touch | | the hand's sum, once, at the end of the hand | sine blip + noise | wood block, pitched in 12 steps |
| The held breath (`heart`) | two low beats before the last card | 400 ms | 62 and 58 Hz | sine, soft | move | sound off: the pause stays | | two sine drops | a felt mallet on a table, 2 hits |
| **Assaf** (`turn.over`, `voice.catch`) | 240 ms of silence, then the heaviest sound in the game | 1.6 s | drum 128 to 40 Hz; fall D3 to A1; a second fall D4 to A2 so small speakers carry it | drum skin + body + low noise; a sawtooth fall through a closing filter; a triangle fall an octave up; the voice (if any) on the hit | moment | never twice in one round (a second catcher gets the stamp knock only) | "Assaf, by" the seat; "the caller pays 30" | as described | a frame drum hit; a bowed or sung fall; the voice |
| A second catcher | the stamp knock, heavier | 200 ms | 140 to 52 Hz | thump + noise | move | | "also caught by" the seat | | a stamp, hard |
| The 30 counts up | six wooden ticks, the last louder | 360 ms | A4 | wood | touch | | | | wood block |
| **Nobody caught the caller** (`good.big`) | the three notes answered: four, rising, ringing | 1.4 s | D5, F#5, A5, D6 | struck notes + air | moment | | "safe" | four notes + shimmer | tuned set |
| The token runs (`route.run`) | wooden ticks climbing, one per step | 280 to 1,100 ms | 560 Hz + 16 Hz per tick | wood | move | bots' tokens when the player tapped to skip | the seat's new total | triangle ticks + noise | a wooden peg on a board, 12 pitches |
| The token stops (`route.stop`) | a knock | 70 ms | 300 to 150 Hz | wood | move | | | sine drop + noise | peg seating in a hole |
| **An exact landing** (`route.back`) | a small bell, then a slide down | 600 ms | D6 + A5, slide 900 to 420 Hz | bell + whistle | moment | | "exactly 100: back to 50" | two notes + sine glide | a desk bell; a slide whistle played dry |
| Past the limit | a low fall, short | 700 ms | 196 to 82 Hz | sine + low noise | moment | | the seat is "out" | sine drop | a low tom, damped |
| A zero | the small good note | 160 ms | A5 | | touch | | | | |
| **I won the game** | the call's notes, six of them, slowly strummed | 2 s | D4 A4 D5 F#5 A5 D6 | struck notes + air | moment | | "you won" | six notes | tuned set, a real strum |
| I lost the game | three notes down | 1.2 s | A4, F#4, D4 | struck notes | moment | | the winner | three notes | tuned set |
| A sheet opens or closes | a slide | 110 ms | none | air | touch | | the sheet's title | slide | cloth slide |
| A switch, a chip | the lift tick | 30 ms | | | touch | | the new state | | |
| A lift's line | nothing | | | | | | the line | | bots have no voice |

## The two shouted words

Designed both ways (principles, section 9):

1. **A recorded voice.** `יניב` (dry, satisfied, falling: "ya-NIV.") and `אסף!` (fast, gleeful, rising). Two or three takes each, per language. It plays 150 ms after the first note of the call and exactly on the hit frame of the red stamp. Needs: a person, a quiet room, an hour, Pini's ear.
2. **The player's own voice.** The sheet "הקול שלך" (prototype: pause, then "הקול שלך"; design only, nothing is recorded there): each word has a round red button to hold while saying it (up to 1.5 s), a waveform and a play button once recorded, and hold again to replace. The recording stays on the phone only, is deleted with the app, and is never sent anywhere (also in rooms: each phone plays its own owner's voice). Needs: the microphone permission on both platforms (asked on the first hold, with one line of reason), a privacy-policy line (Pini approves policy text), and on the site `getUserMedia`.

With neither, the notes and the drum are the whole sound, and the game is complete.

## Mix

- Moments at full level; moves 12 dB under; touches 24 dB under. A moment lowers everything else by 12 dB for its length.
- Bots' moves are 4 dB quieter than mine.
- Nothing loops. The room is silent between sounds: no music, no ambience. (An optional very quiet room tone, a stove and wind outside, is an idea for the sound designer, off by default.)
