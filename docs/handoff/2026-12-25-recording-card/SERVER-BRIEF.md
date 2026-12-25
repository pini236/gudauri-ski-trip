# R25 server: `dayrec_day_put` requires `disclosure` (builder brief, 25.12.2026)

Model: Opus 5.6, medium. Branch: `claude/dayrec-disclosure-server` from `main`. Branch only; NOTHING applied to the live project (the live apply is Pini's word, with or before the checkpoint apply R10). Read `server/CLAUDE.md` and architect follow-up 27 in `docs/ARCHITECTURE.md`.

Do:
1. `dayrec_day_put` gets a new top-level param `disclosure`: an integer of 1 or more (the version of the recording card the person accepted). A put without it, or with a non-integer or a value below 1, is refused with `bad_shape`. Additive: no migration unless you find one is needed; never edit an applied migration.
2. Add the cases to the allow-list fixture `tools/fixtures/dayrec-day.json` (with its reference check under `tools/`), tests in `server/tests/dayrec.test.ts`, and the line in `server/CONTRACT.md` (dayrec section) and `docs/GROWTH.md` if a row needs it. Keep checkpoint puts (`end: running`) under the same rule.
3. Old test builds (Android preview 0.1.1553, iPhone build 105) send no `disclosure`; after the live apply the server refuses them. They never go to a store. Say so in the contract line.
4. Local `server/test.sh` and CI `server` must pass; the Android builder (`ANDROID-BRIEF.md`) sends the field, so push the contract line and the fixture first and tell me.

Not allowed: any live deploy or migration, any app code, any change to the switch. Report to me in at most ten lines with the final commit.
