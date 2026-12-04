# Yaniv, the card room: the sound (round 2, 4.12.2026)

Base: `../SOUND.md` and `../SOUND-HAPTICS-PRINCIPLES.md` (the key of D pentatonic, the three sizes, the ducking, section 7 "when sound must not play", section 8 "everything works with sound off"). The events, their timing, sizes, screen-reader lines and haptics do not change. **What changed in this round: everything a hand does to cards, wood, brass and cloth is now a real recording**, not synthesis. The musical notes stay synthesised, because no free recording of a vibraphone or a bass was found (below, what to buy).

The files: `../audio/` (32 Ogg Opus files, 77 KB in all), with `../audio/SOURCES.md` (pack, source file and its hash, licence, processing). They are cut and encoded by `tools/make_audio.py`. The test copy plays them (`../prototype-casino/src/audio.js`, the table `R2`; the synthesised `S2` is only a stand-in for the half second before the files are decoded).

**The room:** small, carpeted, quiet. A coated deck that clicks and snaps. Cloth over a pad over wood: everything laid on it loses its top. A brass plate. Somewhere behind a wall a vibraphone and an upright bass.

## The one place where "a real casino" is deliberately not followed

A real card room is full of chips: their clack is the sound people remember. **This room has none, on purpose, and never will:** no chip clacks or stacks, no coins, no slot-machine jingles, no cash register or payout, no coin fanfares, no roulette ball, no dice, no win bells, no crowd, no dealer calling numbers. The game has points only (no bets, stakes or pots), and these sounds would tell the store reviewers and the players otherwise (decisions 76 and 95, `README.md`). The chip, dice and coin files in the same free packs were left out on purpose (`../audio/SOURCES.md`).

## The table

Level is the gain in the test copy after each take is levelled to the same loudness (its loudest 50 ms at -17 dB); 1.0 is the loudest thing in the room. "Takes" are played at random, never the same twice running, each with a small random change of speed (about ±3.5%), so a long deal never sounds like a loop.

| Event (class) | What you hear | Source | Length | Level | Notes |
|---|---|---|---|---|---|
| Lift a card; a key on the score pad (`touch.pick`) | a coated card's edge ticked by a nail | `card-tick-1`, `-2` | 75 to 100 ms | 0.32 | also the setup screen's choices |
| Put a card back (`touch.drop`) | the same tick, lower and softer | `card-tick-*` at x0.88 | 85 to 115 ms | 0.20 | |
| A card joins a group (`good.small`) | the tick and one vibraphone note | `card-tick-*` + synthesis (A5) | 300 ms | 0.28 + note | the note is synthesised |
| Cards pushed on the cloth; a sheet opens (`move.slide`) | a hand pushing cards across baize | `card-slide-1` to `-4` | 620 ms | 0.36 | |
| **The cut** | half the deck set down on the cloth | `deck-square-2` (a book set down, played x1.35 and muffled) | 150 ms | 0.42 | |
| **The riffle** | the two halves sprung into each other, the zip rising to the end | `deck-riffle` (its last part, as long as the halves take to fall) | 300 to 450 ms | 0.50 | in reduced motion it plays alone, 300 ms |
| **The square-up** | the deck knocked square twice | `deck-square-1`, twice, 100 ms apart | 250 ms | 0.42, 0.30 | |
| Deal: one card (`move.deal`) | the flick off the thumb and its landing on the cloth | `card-deal-1` to `-5` | 330 ms | 0.30 | dealt 44 ms apart, so they overlap like a real deal |
| The hand picked up and fanned | a fan of cards opened in one sweep | `hand-fan` | 700 ms | 0.40 | |
| A card turns up in the reveal (`move.flip`) | a laid card's snap, short; a quiet tone climbs with the running sum | `card-lay-*` at x1.12, cut to 120 ms + synthesis | 120 ms | 0.22 + tone | the tone carries the count; it is the only synthesis in a card sound |
| A throw lands (`move.put`) | cards laid on the pile; two or three cards a few ms apart | `card-lay-1` to `-4`, one to three takes | 110 to 290 ms | 0.50, 0.32, 0.22 | |
| Take a card (`move.take`) | slid off the deck or the pile, then snapped into the hand | `card-take-1`, `-2` | 420 to 490 ms | 0.36 | |
| Slapdown | a card slammed flat with the palm | `card-lay-*` at x0.82 + `pad-soft-*` | 180 ms | 0.8 + 0.7 | a moment: not ducked |
| The slap's warning (`clock.tick`), the penalty counting | a small dry wood tick | `wood-tap-*` at x1.5 (x1.25 for the last) | 60 ms | 0.24 (0.40) | |
| **Yaniv is called** (`voice.call` class) | a sleeve swept over the cloth, then three vibraphone notes rising | `sleeve-1`, `-2` + synthesis (D5, F#5, A5) | 1.5 s | 0.50 + notes | the notes are synthesised |
| The plate is set down (`stamp.in`) | brass on the padded cloth: a thud and a short ring | `pad-soft-*` + `brass-*` | 340 to 460 ms | 0.55 + 0.24 | |
| A catcher's stamp | the same, heavier, less ring | `pad-soft-*` + `brass-*` at x0.9 | 340 ms | 0.75 + 0.16 | |
| **Assaf** (`turn.over`) | a heavy hand on the padded table, both plates jumping, a bass falling under it, the lamp's chain | `pad-heavy` + `brass-*` twice + synthesis (bass D2 to G1, D4 to A2 for small speakers, the chain) | 1.7 s | 1.0 + 0.18, 0.10 + bass | the loudest event; 240 ms of silence before it, as before |
| The token runs along its route (`route.run`) | small wood taps, each a little higher | `wood-tap-*`, one every 70 ms, x1.45 rising | as long as the run | 0.16 each | |
| The token stops (`route.stop`) | one wood knock | `wood-tap-*` at x0.92 | 120 ms | 0.50 | |
| The held breath; nobody caught the caller; won; lost; the slide back; out of the game | unchanged, synthesised | synthesis | | | see "what is not recorded" |

**When a sound must not play** (from `../SOUND-HAPTICS-PRINCIPLES.md`, section 7, unchanged; listed here because a recording makes breaking them louder): the phone's silent or vibrate mode (no sound, haptics still play); the player's own music or a call (mix under it, never take audio focus); bot turns skipped by a tap (dropped, not queued); more than six queued (the oldest touch sounds dropped, moments never); the first sound of a session never a moment at full level (the first deal fades in over 300 ms); nothing on app start, menus or settings. In this test copy the deal is exempt from the 18 ms repeat guard (cards are dealt 44 ms apart) and the reveal's flips are too.

## What is not recorded, and what to buy

- **The vibraphone notes** (the join, the call, a clean hand, the win, the loss, the slap's warning, the slide back) and **the upright bass** under Assaf: still synthesised. No CC0 vibraphone or bass was found in reach. To replace them: the **University of Iowa Electronic Music Studios** instrument samples (vibraphone, struck, with and without motor; free, and described by the studio as usable without restriction; not checked from this session, so its terms are read before use), or a CC0 orchestral set such as **Versilian Studios VSCO 2 Community Edition** if its percussion holds a vibraphone (check), or one hour with a vibraphone player and a bassist (about 14 notes and 3 slides). Cost: free to a few hundred shekels.
- **The lamp's chain** at Assaf: synthesised ticks. A pull-chain shaken once, recorded on a phone in a quiet room, is enough.
- **Room tone** (optional, off by default): not added. No CC0 recording of a small quiet carpeted room was found that would not read as hiss on a phone speaker. If Pini wants one: a 30 second loop of a quiet room recorded on site, played at -45 dB, off by default.
- **Freesound** refused automated search from this session (403), so its CC0 card recordings could not be compared; Wikimedia Commons had no card handling recordings. The Kenney packs used are good, consistent and clearly licensed, but they were recorded on a hard table: the cloth was imitated by shaping (a cut of the top and a little more body), not recorded. **A one-afternoon foley session on a real baize table** (a new plastic-coated deck, a brass plate, a padded rail, a close microphone) would lift every card sound one step further; that is the honest next step (`../SOUND-HAPTICS-PRINCIPLES.md`, section 12).

## For the builders

- Files: Ogg Opus, mono, 48 kHz, peak -3 dB, 0.9 to 14 KB each (`../audio/`). Android plays them as they are (`SoundPool`, preloaded). iPhone does not play Ogg: convert at build time with `afconvert -f caff -d opus` (or AAC), the same sound; play with `AVAudioEngine` and preloaded `AVAudioPCMBuffer`s. The site: WebAudio buffers decoded once on the first touch, with an MP3 copy for a browser that cannot decode Opus (as the test copy does).
- Takes and levels: the table above. The random take and the small speed change are part of the design, not decoration: without them a deal of 35 cards is a machine gun.
- Cost: 1 builder-day per platform on top of stage 1 for the sample player (preload, takes, levels, the fallbacks) and the event table.
