# Session 1: the card room, redone to feel real (Yaniv)

Read `COMMON.md` first. **Folder `design/games-yaniv/casino/` and `design/games-yaniv/prototype-casino/` (redo in place; the first version stays in git history), shared real samples in `design/games-yaniv/audio/` (you own this folder), branch `claude/games-yaniv-cardroom2`.** The playable copy is the existing private artifact https://claude.ai/artifact/7LgocFNe7icVT5s8grcXmY (read it, then republish to the same URL; its stills page https://claude.ai/artifact/XdXVp5ztJ6vUFeuBMgW4RK is also updated in place).

Read first: `design/games-yaniv/casino/README.md`, `MOTION.md`, `SOUND.md` (what exists), `design/games-yaniv/SOUND-HAPTICS-PRINCIPLES.md`, and the build of the prototype (`casino/tools/build_proto.py`).

**What Pini said:** it does not look real enough, and the sounds are not casino sounds.

## 1. Look: from drawn to real (the main job)

The first version reads as vector illustration. The target reads as a photograph of a real private card room. Work on the **materials and the light**, not on more ornament:

- **Felt:** visible weave and nap, light falling off toward the edges, a worn place where hands rest, soft shadows where cards lie (contact shadow plus ambient), cards that lie with a tiny random rotation and a hair of thickness.
- **Wood rail:** grain, varnish with a real specular streak, a brass inlay line, a stitched leather or padded edge if it helps.
- **Brass and enamel plates** for `יניב` and `אסף`: real bevels, a reflection that moves a little with the phone or the pointer, engraved letters, no flat gradients.
- **The cards themselves:** card stock with thickness and an edge you can see when it is lifted or fanned, a linen or air-cushion finish, a gloss that catches the lamp, a corner radius that is right, a gilt edge on the back side if it helps, a back pattern with real fine engraving.
- **One light source** (the brass lamp): a pool of light on the table, a dark room around it, a gentle vignette; the reveal dims the room further.
- Techniques allowed: SVG filters (`feTurbulence`, `feDiffuseLighting`, `feSpecularLighting`), CSS gradients and blend modes, canvas, and WebGL **only if** it holds 60 frames on a mid-range phone and has a cheap fallback. Say what each costs and what the Compose and SwiftUI equivalent is (a baked texture plus a shader on the few hero surfaces is the normal answer; say so).
- Check by rendering stills at 390 x 844 at 2x and judging them against what a real photograph of such a table shows. Name what still looks drawn. Do not stop at "better".

## 2. Sound: real recordings, not synthesis

**The synthesised stand-ins are what Pini heard.** A real card room is recorded sound. Look for **real recordings under a licence we may use in a shipped app** (CC0 or an equivalent): card shuffle and riffle, a flick deal, a card laid on felt, the squaring of a deck, a card slid across felt, a wooden rail tap, a soft room tone (optional ambience, off by default), the cards turned over one by one. Sources to try from the container: Wikimedia Commons, the Internet Archive, OpenGameArt, Kenney, Pixabay and freesound (CC0 only; some need a login: say so and skip). If a host is blocked, say which.

- Put the chosen samples in `design/games-yaniv/audio/` (short, mono or stereo, compressed ogg or opus, small) with **`SOURCES.md`: file, source URL, author, licence, what it is used for.** Push this folder early: the session making the third style (`session_` id comes in its own message to you, or the manager relays it) reads it.
- Wire them into the prototype (embedded as data URIs while the page stays under 16 MB; layer a little synthesis only for what no recording covers, such as the Yaniv and Assaf strikes, which stay brass and wood, not coins).
- **Not allowed, even though a real casino has them:** chip clacks, coin sounds, slot jingles, cash-register or payout sounds, win fanfares with coins, roulette. Store age ratings. Say in the report that this is the only place where "real casino" is deliberately not followed.
- If real recordings cannot be had: improve the synthesis as far as it goes (layered filtered noise, short convolution for the room) **and say exactly what to buy or commission** (a named sound pack or a foley session, price, licence), so Pini can decide.
- Update `casino/SOUND.md` (the table of events: sound, source file or synthesis, length, when it must not play).

## 3. Cards: more beautiful

Pini: "more beautiful cards". Redo the 54 faces and the back of this deck at the standard of a top printer's club deck: pip layouts, index typography (jumbo, readable at arm's length), suit shapes that are beautiful and distinct without colour (the four-colour switch stays), the joker, the court cards. **Try real court figures** (king, queen, jack, in an original vector style; nothing copied from any modern commercial deck) and say honestly how far vector art gets and what a human illustrator would still add; if you conclude figures are beyond vector, produce the best you can plus a short brief for an illustrator. Faces as vector files in `casino/faces/` with no font dependency, as before.

## Deliverables

The updated playable copy (same link), the updated stills page (same link, before and after for the changed things, Hebrew captions), `casino/README.md` rewritten for this round, `SOUND.md`, `audio/` with `SOURCES.md`, and the report (COMMON.md). Questions for Pini: at most four.
