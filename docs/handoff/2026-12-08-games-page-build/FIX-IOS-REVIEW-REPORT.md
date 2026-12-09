# iPhone games: design review fixes, report (9.12.2026)

Branch `claude/games-ios-review-fixes`, Opus, not merged, not on a device. Source: `design/redesign/review-games-ios.md`; brief `FIX-IOS-REVIEW.md`.

## Fixed

| Finding | Cause | Fix |
|---|---|---|
| IC1 status bar dark on day game screens | `GameChrome.forceDark` was raised only by the cloth rise; the qa routes (and any link) push `GameScreen` directly | `.gameChrome()` on Yaniv and אליאס in `GameRouter.swift`: a pushed game raises the flag on appear and drops it on disappear; under the rise the flag stays with `ClothRiseLayer` (the page never flashes dark) |
| IE1, IE2 word and headings in a light face | The Rubik file's PostScript name is `Rubik-Light` (variable, default wght 300); the code asked for `Rubik-Regular`, which matched nothing, so iOS used the system face and ignored the weight. Every Rubik text in both games was affected | `YanivStyle.rubik` and `ExplainInk.rubikUI` name `Rubik-Light`; the `wght` axis now applies (word 900, headings 800). The word's fit is measured with the same face |
| IY1 no Yaniv cloth | flat gradient | `GameCloth()` (family kit: print, hems, lamp) behind setup and table |
| IY2 bots' fans not under their seats | fans in n-1 even columns, wheels in n | fans in the strip's own columns (same spacing and margins; my column empty), with the seat's shape on each count |
| IP1 merge card text on its picture | the thumb's fill size sized the picture past its 150 pt frame (clipped before the frame) | picture is an overlay that only paints, clipped after its frame; on the first card it is the card's start-side background |
| IP2 English subtitle cut | fixed 140 pt card | min height 140, two lines |
| IP3 AX2 shots equal normal | the root route put `.fixedType()` (Large) on the games page; the qa flag reached it but was overridden | `.games` follows Dynamic Type (one column above 1.3 per the fixture); the games themselves stay fixed |
| IE3 | status bar across the rotated forehead round; small bar labels | `.statusBarHidden` in the forehead round; `דילוג` 24, `נכון` 30 |
| IE5, IE6, IY4 | | `אף אחד` dark `ctl` fill with hairline; `מתחילים` 24 pt above the hem; Yaniv end `יציאה` solid with hairline |

## Not done

- IY3 (`תורך` chip over the hand, one key on both platforms): needs a shared key and an Android touch; left for the next pass.
- IE4 (skip arrow): same as Android E-N2, open there too.
- The forehead word size beyond the face fix (fit limits equal Android, 40 to 150): judge on the new shots.

## Shots (`iOS` push run 48193018148 green; `shots=games-review` run 48193081760 green, branch `d8229bb`)

- IC1: `gr-yaniv-setup-en`, `gr-yaniv-table-en-day`, `gr-yaniv-end-en-day`, `gr-explain-clock-he-day`: light status bar in day.
- IE1, IE2: `gr-explain-clock-he-day`, `gr-explain-forehead-he-day`, `gr-explain-pick-he-night`: the word and headings in heavy Rubik.
- IY1, IY2: `gr-yaniv-table-*`: cloth with hems; each fan under its own wheel with the seat shape.
- IP1, IP2, IP3: `gr-games-en-day` (text clear of the picture, two-line subtitle), `gr-games-he-ax2` (one column, large text).
- IE3: `gr-explain-forehead-he-day` has no status bar; IY4: `gr-yaniv-end-en-day`.
- New nit: at AX2 the games page header chip `גם בלי קליטה` truncates next to the title.
