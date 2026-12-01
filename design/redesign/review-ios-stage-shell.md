# iPhone stage and shell: design review (batched)

Design reviewer, 30.11.2026, read only. Compared with the Android shots (run 46393814457, `redesign`) and the boards.
Runs: picture stage 46503232333 (`claude/ios-i2a2` @ `4285a7c0`, `shots=stage`, 20 shots); live stage 46506683259 (`claude/ios-i2b` @ `248706c6`, `shots=live`, 10); shell 46491829495 (`claude/ios-i3` @ `2d591876`, `shots=shell`, 12). Reports: `docs/handoff/2026-11-30-ios-i2a2/REPORT.md`, `ios-i2b/REPORT.md`.

Verdicts are for showing to users. All three can stay merged behind the flag.

## Picture stage (I2a): GO, one fix

Fine: details, shadows, towers with cabins, stations, the four peak names in he/en/ru/ka, the seven lights and night beads, the selection moment (300 and 600 ms: veil, light down the run, close-up with slope colours and km marks), near runs by day and night. Matches Android `02`, `03`, `07`.
- **S1 (blocker, small):** the chosen run's tag runs off the right screen edge: "3E · K…" in `stage-run-far-night-en`. On Android the tag sits whole at the run's top (`02-redesign-chosen`). Keep the tag inside the screen (clamp 12 pt from the edge).

## Live Metal stage (I2b): NO-GO

Fine: terrain, sky and the seven lights, night with the village dots, the side turn to Kobi.
- **L1 (blocker, known):** in the Kobi view (`live-noon-kobi`) the front side's runs float over the ridge in the sky, because the lines are an overlay with no hiding. On Android the ridge hides them. The live mode cannot open on Kobi like this.
- **L2 (blocker):** the chosen run (`live-run`, `live-run-night`) is framed so close that most of it leaves the top of the screen, with no tag and no context. Android frames the whole run with its start and end (`31-33`, the framing fix of 25.11).
- To check: the small "drawn" box in every live shot must be QA-only (absent in a release build).

## Shell behind the flag (I3): GO, one fix

Fine: the dock (menu, runs 28, record) in the right order for he and en, the top pill (countdown, weather) in he/en/ru/ka, day and night, the far card ("1,437 km from here", framed), the first hint (dim, ring, X, dots), the menu tiles day and night.
- **H1 (blocker for release):** at AX2 (`shell-menu-he-ax2`) the menu tiles and the dock keep their normal size; only the top pill grows. IP5 says every text follows Dynamic Type up to AX2.
- Nit: in ru and ka the pill's subtitle ends in "…" (as Android).

## Not verified

A device, 30 fps, the live chosen-run moment in motion, the shell's other sheets (run card, shelf, day) which are not built yet.
