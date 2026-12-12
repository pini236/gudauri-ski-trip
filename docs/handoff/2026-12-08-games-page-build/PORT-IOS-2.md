# iPhone games port, session 2 (manager, 8.12.2026)

Opus 5.5, branch `claude/games-port-ios-2` from `main` (after the first port branch `claude/games-port-ios` is merged). Branch only; the manager merges. Nothing goes to Apple without Pini. Start from `PORT-IOS-REMAINING.md` (what session 1 did and what remains), then `PORT-IOS.md` (the original brief, sources and rules). Do not re-read the whole design folders.

## Decisions from the manager (answers to session 1's questions)

1. **End screen of Yaniv:** keep the translucent night overlay; Android's end overlay is `Y.night` at .9 alpha (`YanivParts.kt:239`), the iPhone's 92 percent matches. No change.
2. **Light status bar on both games:** stay inside `app/ios/Gudi/Games/`. Apply `.preferredColorScheme(.dark)` to the risen game only after the cloth rise has finished, and drop it at the start of the lowering, so the games page under the cloth never flashes dark and no `App/` change is needed. Check it in a `shots=games-review` shot (status bar icons light on the cloth) and by reading the code path for the system-back-swipe case.
3. Android is not the place to change anything; it is the reference (preview 0.1.1302, `main` `b5d0379c`, `android-qa` green).

## Order of work (stop at the 200K-token line; write `PORT-IOS-REMAINING.md` again, same folder)

1. **First, re-shoot** `ios.yml shots=games-review` on the branch start and look at what session 1 fixed after its last run: the pile card without the disabled grey, the `+30` only while it flies.
2. **B. אליאס** (untouched, the biggest block): K1 to K5 (round and snowball clock), S1 to S4 (stamp card; the two-wheel window uses the new `NumberWheels` with `wheels: 2`), E4 setup and the review, pick and end screens (`{team} ניצחו`), E5 forehead check. Sources and numbers are in `PORT-IOS.md`, section B.
3. **C. Tile pictures** to the boards (`ArtYaniv.dc.html`, `ArtAliasA.dc.html`, `T1-Tiles.dc.html`) and the status-word parity check against PARITY section 28.
4. **A leftovers, in this order:** family components on the Yaniv setup (`Ctl`, `StampTitle`, `Lb`, `Seg`, `RowRR`, `BtnC`, `SeatChip`) and the strip's `אני` label with me first; the light status bar (decision 2); the 23 CC0 card sounds (register in `licenses/sounds.md`, budget 4 MB) and haptics per `HAPTICS.md`; then bot-card flight, the deal, ink spatter and lines, the `+30` flying to the measured sum, the paper dust and the 240 ms face-up take. The 54-card gather is not built on Android and is skipped here.

## Rules

Same as `PORT-IOS.md` ("Rules that bite"): no Swift compiler in the cloud (`iOS` workflow is the compile check, read only failing steps and `error:` lines), `i18n/strings.json` only through a script that reads and writes the same path, no deck count badge, PARITY rows in the same commit as each capability, STATUS row exists (register your session id in it when you start), one log line at the end (at most three lines). Report to the manager in at most 10 lines with a link.
