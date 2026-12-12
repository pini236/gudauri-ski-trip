# Evening games: shared sound and haptic principles (3.12.2026)

Owner: the Yaniv design session (decision 95). Read by the explaining-game session and by every builder of an evening game.
This file is the **family character and the rules**. Each game keeps its own full event table (Yaniv: `SOUND.md` and `HAPTICS.md` in this folder).
Status: design proposal, waiting for Pini with the canvas. Nothing here is built.
The look these sounds belong to is `DESIGN-LANGUAGE.md` in this folder ("ink on cloth and paper", after Pini's ruling of 3.12.2026); section 2 was revised with it: the score is a stitched route with wooden tokens, and the big moments are stamps.

## 1. The character in one line

**A wooden table in a mountain hut at night.** Everything you hear is a thing that could be in that room or outside its window: paper, wood, a stamp coming down, a station horn far outside, a human voice. No arcade bleeps, no casino jingles, no coins, no synth pads, no music bed.

## 2. Four materials, and what each one means

A sound's material tells the player what kind of thing happened, before they look.

| Material | Means | Examples in Yaniv | Examples in the explaining game |
|---|---|---|---|
| **Paper** | A card or a word moved | lift, fan, deal, flip, draw | the next word sliding in, the pack opening |
| **Wood** | Something was decided and put down | a throw landing, the slap of a slapdown | "correct" lands (wood + note), the review list rows |
| **Wooden tokens on the route** | The score moved | the token ticking along the stitched route (one tick per step, climbing in pitch), a knock when it stops, a bell and a falling slide on an exact landing | the team's token climbing, the ring where a word is open to all |
| **The stamp** | A verdict | the Yaniv stamp (a firm knock), the Assaf stamp (the drum: the heaviest sound in the game) | a stamp on a word that was guessed; the forfeit stamp |
| **Voice and horn** | The room should look up | `יניב`, `אסף!`, the winner | the buzzer (a lift-station horn, heard from outside), "time is up" |

A fifth, quiet one: **air** (wind, a snow hiss) for things that leave: a sheet closing, the dim before the reveal, a card back in the deck. Never louder than a touch sound.

## 3. One key, so two games sound like one evening

Every pitched sound in both games uses notes of **D major pentatonic: D, E, F sharp, A, B**. Reference pitches: D3 146.8 Hz, A3 220, D4 293.7, F#4 370, A4 440, B4 493.9, D5 587.3, F#5 740, A5 880.

| Meaning | Notes | Used by |
|---|---|---|
| Good, small | one note, A5, short | explaining game "correct"; Yaniv a card that joins a group |
| Good, big | three rising notes D5, F#5, A5 | Yaniv's call; a team reaching the pass |
| Turned over, bad for someone | a drum, then a fall from D3 to A1 | Assaf; the buzzer's tail |
| Neutral step | unpitched wood or paper | skip, a throw, a take |
| Time | a dry wood tick on A4, one per second, the last three louder | the 2.5 s slapdown window, the last five seconds of a word round, a room's turn ring |

Rule: **good is pitched and rises; bad is low and falls; neutral has no pitch.** "Correct" and "skip" must be told apart with eyes closed, and so must "Yaniv" and "Assaf".

## 4. Three sizes

| Size | Length | Level (relative) | How often | Haptic that goes with it |
|---|---|---|---|---|
| **Touch** | under 80 ms | quiet (about -24 dB under a moment) | every tap | tick |
| **Move** | 80 to 250 ms | middle (about -12 dB) | every turn | thump (or double) |
| **Moment** | 0.4 to 1.6 s | full | a few times a game | slam pattern |

- Only one moment at a time. A moment lowers every other sound by 12 dB for its length.
- A touch sound never waits for an animation; it plays on the finger. A move sound plays on the **contact frame** (the frame the card or stamp lands), not when the motion starts.
- Sound to picture offset: under 20 ms. Haptic to picture: under 10 ms. If a platform cannot hold that for a sound, drop the sound, keep the haptic.

## 5. Never the same twice

Every touch and move sound has at least three recorded variants, played in rotation, each with a random pitch of plus or minus 3 percent and level of plus or minus 2 dB. Fast repeats (a deal of 30 cards) climb slightly in pitch, one step per card, and reset. Moments are fixed: the room should learn them.

## 6. Haptics: three weights and one pattern

| Name | Feel | iPhone | Android (API 30+, with fallback) | Used for |
|---|---|---|---|---|
| **tick** | barely there | `UISelectionFeedbackGenerator.selectionChanged()` | `VibrationEffect.Composition.PRIMITIVE_TICK` at 0.6; fallback `HapticFeedbackConstants.CLOCK_TICK` | lifting a card, the next word, a clock second |
| **thump** | a card put down | `UIImpactFeedbackGenerator(.medium)` at 0.8 | `PRIMITIVE_CLICK` at 0.9; fallback `EFFECT_CLICK` | a throw, a take, "correct" |
| **double** | two quick thumps, 90 ms apart | two `.rigid` impacts, 90 ms apart | `PRIMITIVE_CLICK` twice with a 90 ms delay; fallback `EFFECT_DOUBLE_CLICK` | a slapdown, a skip that costs a point |
| **slam** | heavy, then a tail that dies | Core Haptics: transient (intensity 1, sharpness 0.4), then continuous 0.35 s decaying from 0.8 to 0 (sharpness 0.15); fallback `UINotificationFeedbackGenerator(.error)` | `PRIMITIVE_THUD` at 1.0, then a waveform tail (timings `[0, 60, 40, 220]` ms, amplitudes `[0, 255, 0, 120]`); fallback `EFFECT_HEAVY_CLICK` | Assaf, the buzzer |
| **rise** | three light steps getting stronger | three `.light` impacts at 0.4, 0.6, 0.9, 110 ms apart | `PRIMITIVE_QUICK_RISE` at 0.8; fallback three `EFFECT_TICK` | the Yaniv call, a win |

Rules:

- **One haptic per event, never a buzz.** No continuous vibration except the 0.35 s tail of the slam.
- The slam is rare by design: at most once per round in Yaniv, once per turn in the explaining game. If it is everywhere it is nothing.
- Haptics follow the phone's own setting and the game's switch. Low-power mode on iPhone turns Core Haptics off: the game still reads.
- The site has no haptics (iOS Safari gives none; Android Chrome gives a crude one). The prototype uses `navigator.vibrate` only to demonstrate the timing.
- The patterns above name real APIs from memory; the builder verifies each against the platform documentation before use (see "Honest limits").

## 7. When sound must not play

- The phone's silent or vibrate mode: no sound at all (iPhone: the ambient audio session category, which obeys the switch; Android: check the ringer mode, play on the media stream only when the ringer is normal). Haptics still play.
- The player's own music or a call: we mix under it and never take audio focus; a phone call pauses the game.
- Bot turns that the player skipped by tapping: their sounds are dropped, not queued.
- More than six sounds queued: the oldest touch sounds are dropped. Moments are never dropped.
- The first sound of a session is never a moment at full level: the first deal fades in over 300 ms.
- Nothing plays on app start, on a menu, or on opening settings. Sound belongs to the table.

## 8. Everything works with sound and haptics off

Every sound has a visible twin that carries the same information: the tick of the reveal is a number counting up; the slam is a stamp and a shake; the clock tick is a ring closing; "correct" is the green surface flashing. A room that plays in silence, or a deaf player, loses atmosphere and nothing else. Screen-reader users get the same events as short announcements instead (each game's table has a column for it).

## 9. Voices

Only for the words a table really shouts (`יניב`, `אסף`; the explaining game may want "time!"). Two ways, both designed:

1. **A recorded voice** per language: a dry, amused friend's voice, not an announcer; two or three takes of each word, played in rotation. Needs a voice actor or a friend with a good phone and a quiet room, about an hour, and Pini's ear. A synthetic voice is not acceptable for Hebrew shouts.
2. **The player's own voice**: recorded once in settings (hold to record, one second, play back, keep or redo), kept only on the phone, never uploaded, deleted with the app. In a room each phone plays its owner's shout. Needs the microphone permission (a store declaration on both platforms) and a privacy line.

The default with no voice is the three rising notes and the drum: the game is complete without a voice.

## 10. One switch, one memory

Sound and haptics are two switches, shared by all evening games, shown in the games hub and in each game's pause sheet, remembered on the phone. First launch: both on, at the phone's own volume. No in-game volume slider.

## 11. The shared event names

So tables, fixtures and analytics use one vocabulary. Each game maps its events to these classes.

`touch.pick`, `touch.drop`, `move.put`, `move.take`, `move.deal`, `move.flip`, `good.small`, `good.big`, `turn.over` (the Assaf class), `pass` (a skip), `clock.tick`, `clock.last`, `clock.end`, `route.run`, `route.stop`, `route.back`, `stamp.in`, `stamp.out`, `voice.call`, `voice.catch`.

## 12. What the prototype does, and what a real sound set needs

The prototypes synthesise every sound in the browser (noise bursts through filters for paper and wood, sine and triangle tones for the notes, a filtered noise drum). That proves **timing, size and meaning**. It does not give material: synthesised paper sounds like a hiss, not like a card.

A shipping sound set needs:

- About 45 one-shots for both games: paper (lift, slide, flip, fan, riffle: 3 variants each), wood (soft thump, hard slap, stamp knock: 3 each), the route (a token tick in 3 variants, a stop knock, a slide back), a small bell, a frame drum, a station horn, the tuned notes (a struck metal or a kalimba-like tone, not a sine).
- Either a foley session (a real deck on a real wooden table, one afternoon, a decent recorder) plus a day of editing, or a licensed library. A sound designer for two to three days would lift it clearly above what a model can synthesise; **this is a flag for Pini, not a silent compromise.**
- Delivery: 48 kHz mono, peak -3 dB, each under 40 KB; OGG for Android, AAC in CAF for iPhone, both for the site. The whole set under 600 KB.
- Players: Android `SoundPool` (preloaded, low latency), iPhone `AVAudioEngine` with preloaded buffers, the site WebAudio buffers. No streaming, no decoding at play time.

## Honest limits

- The haptic API names and parameters are written from memory of the platform documentation and were not checked against a device. The builder confirms each on a real phone; the **feel** in the table (weight, count, spacing) is the spec.
- Nothing here was heard on a phone speaker. Small speakers lose everything under about 300 Hz: the low fall of Assaf needs a mid-range layer (the drum's skin) to be heard at all. The Yaniv table specifies it.
