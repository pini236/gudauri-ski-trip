# Final comparison: MTA's official map, the Android app and the iPhone app (15.12.2026)

Context only; the method and the execution are yours.

**What Pini asked (15.12, 08:50Z):** now that both apps carry the fixes, compare each announced item between MTA's official map, the Android app and the iPhone app: where it sits (which real runs and lifts it is next to, on which side, and by how many metres where you can measure), and whether the two apps agree with MTA and with each other.

**Items (the six in `site/data/whats-new.json`):** covered carpet, the two T-bars (Tatra, Snow Park), Tatra 3, Kobi 3, night lighting (the lit line `new-goodaura-3` in `new-routes.json` `litLines`), snowmaking (MTA marks 7 trails; our lens lights Soliko 1, Kikilo 1, Kikilo 2).

**Evidence that exists:**
- Android, final code (`main` `6127106b`, store file 0.1.1448): `android-qa` run 49495875364 artifact, shots `redesign-wn-tour-*` (cover, carpet, T-bars, Tatra 3, night, snow, Kobi 3, end).
- iPhone, final code (`main` `4940e325`): `ios.yml` run 49498951098, artifact 16863490091: `wn-livetour-1` to `6`, `wn-tour-cover`, `wn-tour-end` (all live model; Android has no picture-stage tour shot, so compare live to live only).
- Side by side pairs and the manager's findings: `docs/handoff/2026-12-15-ios-tour-parity/pini-tatra-snow/after-fix/` and `FINDINGS.md` (the earlier mistake: the T-bars were first called "same place" by eye; check against named neighbours from the data, not by eye).
- The earlier data-versus-MTA check and its method: `docs/handoff/2026-12-15-new-items-vs-mta/REPORT.md`. Our data: `site/data/runs-and-lifts.json`, `new-routes.json`, `whats-new.json`.

**Hard limits:**
- MTA's map is a protected illustration: read it only in your scratchpad; never copy, store, commit, publish or upload it, a crop of it, or pixel coordinates of it. Nothing from MTA goes into the repo.
- Never invent geometry; this task changes no data (a proposed data change goes to the manager as a line in your report).
- Nothing announced (new lifts, T-bars, carpet, night lighting, new runs) may be described as open or running.
- Nobody contacts MTA or anyone else; nothing is posted or sent.
- Compare like with like: live model with live model.

**Output:** `docs/handoff/2026-12-15-mta-final-compare/REPORT.md` (English): one table, a row per item, columns MTA, Android, iPhone, agree or not, and a short list of what still differs. Docs only: `git pull --ff-only`, push to `main`, and send the manager 10 lines at most. Model Opus, effort medium; a session per task, close it when done.
