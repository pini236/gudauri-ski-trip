# Kobi side in picture mode: the sharp picture does not show

Pini, since 25.11 and again 27.11 (screenshot `../2026-11-30-pini-reports/kobi-diag-line.jpg`): on the picture, the "צד Kobi" tag (or a tap on the Kobi
run) should turn to the other side of the ridge and show the real, sharp picture (seven side images, 3 px per point, about 1 MB, `site/img/peak/kobi/2f9091ad79/`,
architect-approved 27.11, `docs/ARCHITECTURE.md`). He sees only the run line, not the picture. Design: canvas `KB00` to `KB4`, handoff
`design/handoff/2026-11-27-redesign-kobi-side/`. Code: `redesign/PictureStage.kt` (the two faces, the 450 ms turn, `kobiSet`, `kobiHero`),
`redesign/KobiPictures.kt` (the download set and `KobiDiag`), `site/data/peak.json` (the `kobi` record).

## What the phone told us (preview build, `KobiDiag` line, `BuildConfig.TESTER_EXPORT` only)

- `kobi init set=true rev=2f9091ad79 path=img/peak/kobi/2f9091ad79/ images=7 layer=true have=7`: the set exists, all seven files are on the phone,
  the hero layer exists.
- `kobi fetch start lifecycle=true`: the foreground download started (seen earlier, before it finished).
- So the download is not the fault. The fault is after it: decode, which face is drawn, the projection, the cache or the drawing order.
- The two earlier builders (`claude/android-kobi-side`, `claude/android-hints-kobi-fix`) had no device and the cloud sandbox cannot reach the site,
  so the cause was never seen. The GitHub emulator has the network.

## What to do

1. Add an emulator step (a new part `kobi`, or inside `redesign5`, see `app/android/qa/run.sh` and `.github/qa-parts.tsv`) that opens the picture (the default), waits for
   it to be drawn, taps the "צד Kobi" tag (`tapText "צד Kobi"`, the log line `redesign kobi tag`), waits about 3 s for the turn, takes a screenshot, and logs
   every `kobi` line (`Qa.log` already prints `redesign kobi ...`). Add log lines where the face is chosen and where the Kobi image of the current light key is decoded
   (size, null or not) and drawn (the matrix, the alpha).
2. Run it on the branch (`gh api -X POST repos/pini236/gudauri-ski-trip/actions/workflows/android-qa.yml/dispatches -f ref=<branch> -f 'inputs[scenario]=kobi'`),
   download the screenshots from the run's artifacts or the `android-qa-branch` release, LOOK at them, compare with `site/img/peak/kobi/2f9091ad79/*.webp`,
   and fix the cause. Repeat until the emulator shows the sharp Kobi side, by day and by night, in Hebrew and English.
3. Hypotheses to rule out: the file of the current light key is missing or has another name (night, dusk, dawn); `BitmapFactory.decodeFile` returns null for a webp
   of this size; the "at most two decoded pictures" cache evicts the picture being drawn; the `kobi` projection record (`w`, `h`, `zref`) does not match 3 px per point
   images; the hero layer is drawn over or under the picture; the turn ends with alpha 0; `onKobiSide()` is true but `drawn` is false; a failed sha256 check marks the set
   unusable after `have=7`.
4. Keep the diagnostic line only under `BuildConfig.TESTER_EXPORT` (the store flavor has it false and CI gates it, `tools/check-android-store.sh`).

## Process

Branch `claude/android-kobi-render` from `main`. Register the row in `docs/STATUS.md` (Android: Kobi picture) and push it to `main` before starting. CI is the only compiler.
Report to the manager in at most ten lines with the screenshot names. Pini decides the per-file size cap (220 KB per file and 1.2 MB total, q80) if the fix needs it; do not
raise it yourself. Not tested on a phone: say so.
