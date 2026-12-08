# Sound register (games)

One list of every sound file that ships in an app, with its source and licence (architect condition 8, `docs/ARCHITECTURE.md`, 8.12.2026). **A file that is not in this table does not ship.**

## Rules

- **CC0 only** (public domain dedication). Not CC BY, not "free for personal use", not a synthesised sound whose tool licence forbids reuse. Our own synthesised sounds (a script in this repo) are ours and are listed with the script as the source.
- Every row: the file as it is in the app, the source (author and pack, with the page or the pack's own licence file), the licence text's date of check, who added it. The source file's original name is kept in `Original`.
- Formats: Android Ogg or AAC; **iPhone AAC (`.m4a`) or `.caf`, never Ogg** (iOS does not play it).
- Budget: all new assets of the games (sounds, stamp bitmaps, fonts) at most **4 MB per app**; the builder reports the measured size in the platform's handoff.
- A sound recorded for us later (a sound designer, a session on a pine table) is listed with the contract's date and a transfer of rights, and is not CC0.
- Checked by `python3 tools/check-sounds.py` (every row has a source, a CC0 licence and a file that exists once the apps carry it; with `--strict` a file in an app folder that is missing from the table fails).

## Planned sources (not yet in any app)

The card-room prototype (a parked design branch) used real recordings from three Kenney packs (CC0) for card tick, deal, shove, lay, draw, riffle and wood tap. The exact pack names and the file list are in that branch's `design/games-yaniv/audio/SOURCES.md`; the Yaniv builders copy them into this table when they pick the files they ship. The explaining game's timer ticks, stamp, buzzer and the paper sound start from the same packs or from our own synthesis.

## Synthesised in app code (no files)

The iPhone אליאס (E-I, 8.12.2026) ships no sound file: its ticks, clicks, stamp thud, buzzer and chimes are made on the phone by the existing `Synth.swift` (noise grains and sliding tones, our own code, the same one the other games use), called from `ExplainModel.swift`. New asset bytes: 0. A recorded set (CC0 packs or a sound designer) would replace them and then is listed in the register below.

The iPhone Yaniv (Y-I, 8.12.2026) also ships no sound file: card taps, throws, the Assaf knock, number-wheel clicks and the win and lose notes come from the same `Synth.swift`, called from the Yaniv game screens. New asset bytes: 0 (the two fonts, Rubik and Suez One, are OFL and listed in `app/ios/licenses/`).

## Register

| File in the app | Used for | Source (author, pack, page) | Licence | Checked | Original | Added by |
|---|---|---|---|---|---|---|
| (no file: synthesised in code at run time by `app/android/.../fx/Synth.kt`, called from `games/yaniv/ui/YanivSounds.kt`) | the Yaniv game's cards, stamps, Assaf, call, win and lose notes, number-wheel clicks and knocks (stand-ins for a recorded set) | our own synthesis (the repo's own code, `fx/Synth.kt`); no sample and no third-party pack; no asset shipped, 0 bytes | CC0 | 2026-12-08 | | Android builder Y-A |

## Synthesised in the app (no file, no asset budget used)

| Sound | Used for | Source | Licence | Added by |
|---|---|---|---|---|
| ding, tone, square buzzer, wheel click (`fx/Synth.kt` calls in `game/explain/ExplainScreen.kt`) | the explaining game: correct, skip, last five seconds, time up | generated on the phone by the app's own `Synth` (code in this repo) | ours (the repo's licence); no recording, no third-party sample | the Android explain builder (8.12.2026) |
