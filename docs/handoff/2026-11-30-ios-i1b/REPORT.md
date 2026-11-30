# I1b report (branch `claude/ios-i1b`)

Built: Heebo font chain (`FontScript`, `GudiText`, `GudiNumber`), Dynamic Type to AX2 with the 130% cap for new parts, redesign tokens, haptics in `Fx.swift`, the kit (buttons, glass, skeleton, name pill), the DEBUG `kit` sheet and `qa/shots/i1b.txt`. Heebo adds 122,012 bytes. Shots run 46448859733 (87f1b60) green; old screens at AX2 equal the default size.

Open notes:
- The 1.11 group-screen growth was not reproduced and its cause is unknown; `SkiType.text()` stays fixed-size, new parts scale through `GudiText`.
- Not covered: the long-press name pill (needs a touch).
- Not covered: reduced motion and reduced transparency / increased contrast variants.
- Not covered: any real device (nothing tested on a phone).
- Old fonts (Karantina, Plex, Oswald) are still used by Home pass, TripPass, Group, Trip, Games, About; they leave in I11.
