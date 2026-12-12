# Games in the apps: the build plan (manager, 8.12.2026)

**Pini's order (8.12.2026):** finish the games, then one store version that carries them, then the launch in the groups (`docs/handoff/2026-12-06-promo-launch/PLAN.md`). Apps only, Android and iPhone (decision 102). Architect: go on both platforms with conditions (`docs/ARCHITECTURE.md`, row "Games in the apps", f536967). Design source of truth: `docs/handoff/2026-12-08-games-page-and-score/DECIDED.md`; the wheels: `design/games-yaniv/score/HANDOFF-CHANGES.md`; the games page: `PAGE-HANDOFF.md` in the same folder as DECIDED.

## The architect's conditions, as a checklist for every builder

1. The Yaniv conditions stand (`docs/handoff/2026-12-03-games-yaniv-build/COMMON.md`).
2. אליאס: `tools/fixtures/explain-rules.json` (schema 1, with the snowball clock) lands **before either engine**. The deck takes an injected generator: tests seed mulberry32, the app seeds from secure random. State is app-private and excluded from backup.
3. One word-pack source file in the repo, copied into both apps by one tool with a match check; never fetched at run time.
4. Forehead mode: draw that one screen rotated inside the portrait window, so neither app's orientation settings change. Keep the screen awake only during a round.
5. Games page: one shared rule (a small fixture) for 7 tiles in Hebrew and 6 in the other languages. Existing game ids and records unchanged.
6. Names on the phone only, never measured; no AI claim in any store text.
7. The wheels only display the engine's score.
8. CC0 sound register in `licenses/sounds.md`. No Ogg on iPhone. At most 4 MB of new assets per app, measured.
9. **The real box picture and the name `אליאס` are a NO-GO in any store build until a written legal check** (Pini decides with the risk stated, not yet decided). **Build with the vector tile (our own red drawing).** The real picture stays in the private canvas only and never enters the repo or a build.
10. `game_start` and `game_end` get `game: explain` plus `mode`; the GROWTH row first.
11. PARITY rows with the site "not planned". A full `android-qa` and `ios.yml` run on the final SHA before any store upload.

## Sessions and order (Sonnet, medium effort, one session per task, branch only, the manager merges)

| # | Task | Branch | Starts | Depends on |
|---|---|---|---|---|
| G0 | Shared fixtures and tools: `explain-rules.json`, the word-pack source plus its copy tool and match check, the games-page tile rule fixture, `licenses/sounds.md`, the GROWTH rows for `explain`; docs and tools only, no app code | `claude/games-fixtures` | now | |
| Y-A | Yaniv on Android with the number wheels | `claude/yaniv-android` | now | the Yaniv fixtures (already in `main`) |
| Y-I | Yaniv on iPhone with the number wheels | `claude/yaniv-ios` | now | the same |
| E-A, E-I | אליאס on Android and on iPhone (engine on the new fixture, snowball clock, wheels on the stamp card, forehead mode) | `claude/explain-android`, `claude/explain-ios` | when G0 is merged | G0 |
| P-A, P-I | The games page with seven games, entries with the mode switch, name sets | `claude/games-page-android`, `claude/games-page-ios` | when both games of the platform are merged | Y and E |
| Q | Design reviewer per platform, a full run on the final SHA, Pini's phone test | | after P | |

Open inputs that do not block the start: a sound designer (start from CC0 sounds), Russian and Georgian reads of the texts and of the 475 sample words, the legal decision on the real picture and the name.
