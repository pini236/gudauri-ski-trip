# Yaniv, the card room: the sound character (3.12.2026)

Base: `../SOUND.md` and `../SOUND-HAPTICS-PRINCIPLES.md` (the key of D pentatonic, three sizes, when sound must not play). The events, their timing, their sizes, the screen-reader lines and the haptics are the same; this table changes **what they are made of**.
The test copy plays every row, synthesised (`../prototype-casino/src/audio.js`, the table `S2`).

**The room:** small, carpeted, quiet. A coated deck that clicks and snaps. Felt that swallows everything laid on it. Wood under the felt. One brass plate. A vibraphone and an upright bass somewhere behind a wall.
**Never in this room:** coins, a crowd, a machine of any kind, a bell that announces a win, a voice calling numbers. Their absence is part of the age-rating care (`README.md`).

| Event | Character | Length | Pitch | Layers | Prototype | Real set |
|---|---|---|---|---|---|---|
| Lift a card | a coated card's corner clicked up by a nail: shorter and brighter than paper | 18 ms | none | click + a faint blip | high-passed noise 5.2 kHz + 2.3 kHz blip | 3 takes, a new plastic-coated deck |
| A card joins a group | the click and one soft vibraphone note | 300 ms | A5 | click + mallet note with a slow shimmer | noise + two detuned sines | vibraphone A5, motor slow |
| Put a card back | a card let go on its neighbours | 30 ms | none | click, softer | band noise 2.6 kHz | 3 takes |
| Cards moving, sheets | a card or a hand sliding on felt: a hush, no edge | 150 ms | none | low air | low-passed noise 1.5 kHz, slow attack | 3 slides on baize |
| **The cut** | two halves lifted and set down | 50 ms | 220 to 120 Hz | a soft knock + paper | sine drop + noise | one real cut |
| **The riffle** | the zip of two halves falling into each other, rising | about 430 ms (as long as the motion) | rising | one tick per card, 8.5 ms apart | 50 high-passed ticks | one real riffle on a table, close microphone |
| **The bridge and the square-up** | the arched deck falling flat, then one knock on the table | 160 ms | rising air, then 180 to 90 Hz | flutter + knock | swept noise + sine drop | the same take as the riffle |
| Deal (the flick) | a card leaving the thumb, then its landing on felt | 40 ms + 70 ms | none; each card a hair higher | snap + hush | high-passed tick + low noise | 5 dealt cards, pick 3 |
| A card turns up (deal, reveal) | a crisp snap; in the reveal it climbs with the running sum | 22 ms | 560 Hz + 16 Hz per point | snap + click | sine blip + high noise | a card snapped off the thumb, pitched in 12 steps |
| A throw lands | cards on felt over wood: soft, low, almost no slap | 90 ms | 120 to 60 Hz | thud + (two or more cards) a flutter | sine drop + low noise | 3 takes, single and multi |
| Take a card | the slide, then the snap as it is tucked in | 70 ms, snap at 170 ms | none | hush + snap | low noise, then a high tick | 3 takes |
| Slapdown | a flat hand on felt: the low of the first design, less top | 170 ms | 110 to 44 Hz | palm + thump | low noise + sine drop | a real slap on a baize table |
| **Yaniv is called** | three vibraphone notes rising, a brushed cymbal under them; sure, unhurried | 1.5 s | D5, F#5, A5 | mallet notes with shimmer + brush; the voice (if any) on top | detuned sines + high noise | vibraphone, brushes |
| The plate slides | a long hush as it crosses the felt | 400 ms | falling | low air | low-passed noise, falling | a wooden block pushed over baize |
| The plate stops | brass on felt over wood: a knock with a short ring | 220 ms | 260 to 140 Hz, ring near 1.96 kHz | knock + ring + click | sine drop + a quiet high sine | a small brass plate set down |
| The held breath | unchanged | | | | | a felt mallet, 2 hits |
| **Assaf** | 240 ms of silence; then a heavy hand on the padded table, an upright bass note falling under it, and the lamp's chain rattling for half a second | 1.7 s | hit 110 to 38 Hz; bass D2 falling to G1; a second fall D4 to A2 for small speakers; chain near 3 to 7 kHz | hit + body + bass + chain; the voice (if any) on the hit | sine drop, low noise, two triangle falls, eight small ticks | a fist on a card table; a bowed or plucked bass slide; a pull-chain shaken once |
| A second catcher | the hit alone, smaller | 180 ms | 120 to 50 Hz | hit | sine drop + low noise | the same fist, softer |
| **Nobody caught the caller** | the three notes answered by four, ringing | 1.6 s | D5, F#5, A5, D6 | vibraphone + brush | detuned sines | vibraphone |
| **I won the game** | six notes strummed slowly up the vibraphone | 2 s | D4 A4 D5 F#5 A5 D6 | vibraphone + brush | detuned sines | vibraphone, one take |
| I lost the game | three notes down | 1.4 s | A4, F#4, D4 | vibraphone | detuned sines | vibraphone |
| The token runs, stops, lands exactly; the clock ticks; the fall past the limit | unchanged from the first design | | | | | the first set |

## The two shouted words

Unchanged: the same two recorded words, the same rule that the voice sits on top of the event and is never the only signal. In this room the reference voice is drier and closer, as if said across a small table.

## Mix

The same three sizes and the same ducking. Because felt removes the top of every landing, the clicks and snaps carry the detail: keep them 3 dB under the first design's paper ticks so a long hand does not turn sharp.
