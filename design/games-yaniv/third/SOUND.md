# Midnight: the sound table (what differs from the default) (4.12.2026)

The default's table (`design/games-yaniv/SOUND.md`) and the family rules (`SOUND-HAPTICS-PRINCIPLES.md`) hold for events, sizes, the key of D pentatonic, when a sound must not play and what the screen reader says. Midnight changes what each event sounds like.

**Materials.** Real recorded card handling on **bare wood**, a wood knock under each card laid, the stove's crackle, and struck glass in the key of D for the shouts. There is no kalimba, no brass and no felt.

**Files.** Midnight uses the card-room session's recorded set (`design/games-yaniv/audio/`, branch `claude/games-yaniv-cardroom2`). They are real recordings from three Kenney packs (CC0), listed in that folder's `SOURCES.md`. Midnight only reads them, and does not edit or copy them into this folder. The build inlines them (24 files, 47 KB). In the prototype they are decoded once and shaped live: a high shelf at 4.5 kHz of +2 to +5 dB turns the card room's felt into wood.

**Fallbacks.** If a file is missing or fails to decode, each event falls back to the default's synthesised sound.

| Event | Midnight | Default (for comparison) |
|---|---|---|
| Lift a card (`pick`) | a recorded card tick (2 takes), bright | high-passed noise + a 1.5 kHz blip |
| Put back (`drop`) | the same tick, softer and 10 percent lower | band noise |
| Deal, one card | a recorded deal (5 takes) + a faint wood tap 85 ms after, when it lands | band noise |
| Cards pushed (`slide`) | a recorded shove (4 takes) | band noise |
| A throw lands (`put`) | a recorded card laid (4 takes) + **the board's knock** under it (a wood tap at 0.82 speed, low-passed); a second lay 16 ms later for two or more cards | a sine thump + a paper slap |
| Take a card | a recorded draw (2 takes) | two noise bursts |
| Riffle | the recorded riffle, then the deck knocked square at 92 percent of its length | 14 noise ticks |
| Turn a card at the reveal (`flip`) | a short falling tone that rises with the hand's sum + a card tick | the same tone + a noise tick |
| Slapdown window (`sign`) | a card laid hard + a wood tap + one glass note, D6 | two kalimba notes |
| **Yaniv** (`call`) | three glass notes rising, D5, F#5, A5, with a 1.5 to 2.2 s ring + a breath of air; the rest ducks for 1.2 s | three struck notes + a shimmer |
| **Assaf** | a heavy pad thump at 0.78 speed (the seal into the table) + a low fall from 118 to 42 Hz + a saw D3 falling to 55 Hz under a closing filter + **the fire's crackle for 1.5 s**; the rest ducks for 1.8 s | a slam + a low fall |
| A stamp lands (round result) | the pad thump at 1.05 speed + a short crackle | a stamp thud |
| Score ticks (`clunk`) | a wood tap (3 takes) | a synthesised click |
| A clean round (`clean`) | four glass notes, D5 to D6 | the default's run |
| Back, close | two glass notes, D6 and A5, and a soft fall | the default's |
| Win | six glass notes, D4 up to D6, with air | the default's |

**Haptics:** unchanged from the default.

**What would lift it:**
- **A short recording session on real wood** (a pine table, one plastic-coated deck, a seal pressed into the table, one wood stove): half a day with a sound designer, or one person and a good microphone. This replaces the borrowed felt takes and makes the knock and the crackle real.
- **A human listen on phone speakers**, which no script can do.

**iPhone:** iOS does not play Ogg; ship the same files as CAF (Opus) or AAC.
