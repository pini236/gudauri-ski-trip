# Session 2: one more card style, and more beautiful cards (Yaniv)

Read `COMMON.md` first. **Folder `design/games-yaniv/third/` and `design/games-yaniv/prototype-third/` (a copy of the default prototype with your style as a switch, the default left as it is), branch `claude/games-yaniv-third`.** A new private artifact for the playable copy and one for the stills page; send the manager the first link.

Read first: `design/games-yaniv/DESIGN-LANGUAGE.md` (the default, "ink on cloth and paper"), `design/games-yaniv/casino/README.md` (the card room, being redone by session 1 right now: do not copy it, do not edit its folder), how the style switch is built in `design/games-yaniv/prototype-casino/` and `casino/tools/build_proto.py`, `MOTION.md`, `SOUND.md`. Real recorded card sounds are being collected by session 1 in `design/games-yaniv/audio/` on branch `claude/games-yaniv-cardroom2` (`git fetch origin claude/games-yaniv-cardroom2`; if the folder is not there yet, start with the rest and check again later; the card-room session id is in your kickoff message, ask it directly if you need something).

**What Pini said:** he wants more beautiful cards, and he wants one more card style (a third, beside the default and the card room).

## 1. The third style

Pick **one** direction with a strong personality for friends playing at night in a ski chalet, clearly different from both the default (hand-inked cloth and paper) and the card room (felt, wood and brass). Candidate directions, none mandatory: a matte midnight deck with metallic foil; a hand-printed woodcut or folk deck; a bold retro-pop deck (a Soviet-era or Israeli-kiosk pack feel); an art-deco deck; an alpine-lodge deck (linen, loden, enamel pin); something better you think of. Choose with reasons (three lines), name the two you rejected in one line each. Then design it **complete and real**, to the standard in `COMMON.md`:

- the table and its material, the back of the cards, the 54 faces (pips, index, courts, joker; suits readable by colour and shape), the two shouted words `יניב` and `אסף` as signs in this style, the score place (use the default's score route as a placeholder: session 3 is redesigning scoring for all styles), motion and sound that belong to the style (a table of what differs from the default), the settings entry and its name in four languages (Hebrew first, short).
- It must be buildable in Compose, SwiftUI and a browser, cheap at 60 frames; say what costs.
- Materials and light should read as physically real or as a confident printed object, never as flat vector clip art.

## 2. More beautiful cards

For the new style: faces at the standard of a top printer's deck. **Try real court figures** (king, queen, jack, original, vector; nothing copied from any commercial deck) and say honestly how far vector reaches and what an illustrator would still add (with a short brief for one if needed). Index typography readable at arm's length; a joker with character.
For the default deck (do **not** change the default prototype): show, as a separate before and after still pair, how its faces and back could be lifted inside its own language ("ink on cloth and paper"). Pini decides whether it goes in.

## Deliverables

Playable copy with the style switch (default, third), stills page (Hebrew captions), `third/README.md`, faces as vector files without font dependency, motion and sound tables for the style, and the report (COMMON.md). Questions for Pini: at most four, each with a recommendation.
