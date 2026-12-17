# Design re-review: group live location round 3, Android (17.12.2026)

Reviewer: design reviewer (read only). Second pass after the builder's fixes for the first review (`design/redesign/review-group-location-3.md` on `claude/review-group-location-3`). Spec: `design/handoff/2026-12-15-group-location/README.md` "Round 2" and "Round 3" (boards `GL20` to `GL41`, canvas version 40), `docs/handoff/2026-12-17-group-location-card-3/BUILD-BRIEF.md`, architect verdict `e2e2d2c9`. Override: paused = `שיתוף המיקום נעצר`.

Shots: `android-qa` run 50088077667, branch `claude/group-location-android-3`, commit `181783d0`.
- Part `lang` (artifact 17137442489, green, 24 shots, 0 failures): every round 3 scene (`redesign-live-card*`, `-sheet`, `-box*`, `-members-tag*`, `-joined-ru`).
- Part `redesign3` (artifact 17137360718): main's script, but the build is this branch, so its `redesign-live-joined` and `redesign-live-paused` (shots 18, 19) are the only Hebrew pill shots and were used for the must-fix. That part was still finishing when read; its summary had one failure (`redesign season closed`), not group location.

## Verdict

**Android: GO. Must-fix list: empty.** The earlier must-fix (peak label over the pill text) is fixed. Two should-fix items remain (below), neither blocks.

## Per screen

| Screen | Shot | Verdict | Notes |
|---|---|---|---|
| Pill, new member (`GL6`) | redesign3 18-redesign-live-joined | GO (was must-fix) | `המיקום שלך משותף עם Gudauri 2027` and the pause button are clean; no map name or lift mark inside the pill; run lines pass under it. The new-member line is half covered by the tester `kobi:` line (QA only, as before). |
| Paused pill | redesign3 19-redesign-live-paused | GO (was must-fix) | `שיתוף המיקום נעצר` and `המשך` clean, dashed outline, nothing drawn over it. Nit: a peak label to the left of the pill is cut to a fragment (`…,…` near x 340) instead of hiding whole. |
| Pill over the map, with sheet | lang 17-redesign-live-sheet | GO | Pill `המיקום שלך משותף עם 2 קבוצות` above lines and stations. |
| Pill, ru | lang 23-redesign-live-joined-ru | GO | `Геопозиция видна группе «Gudauri…»`, ellipsised in one line, above the map. |
| Card, 4 checked (`GL22`) | lang 12-redesign-live-card4 | GO | Wording as round 3; button `לשתף מיקום עם 4 קבוצות`; `לא עכשיו` full outlined, same size. **Check now at the row end (left), as `GL22`** (earlier nit fixed). |
| One out / zero (`GL23`, `GL24`) | lang 13-redesign-live-card4-out, 14-redesign-live-card0 | GO | One out: row faint, `לשתף מיקום עם 3 קבוצות`. Zero: rows faint, empty circles, button `לשתף מיקום` dead, `לא עכשיו` live. |
| Partial failure (`GL25`) | lang 15-redesign-live-card-fail | GO | `משותף` green, `לא נשמר` red with `!`, `לנסות שוב`, `סגירה`. |
| Later card (`GL26`) | lang 16-redesign-live-card-later | GO | `לשתף מיקום עם הקבוצה?`, `המיקום שלך כבר משותף עם 3 קבוצות אחרות`, one group row, `לשתף מיקום`; the pill `…עם 3 קבוצות` above the map behind it. |
| Sharing sheet (`GL27`) | lang 17-redesign-live-sheet | GO | `שיתוף מיקום`, `המיקום שלך משותף עם 2 מתוך 4 קבוצות`, rows `עד 27 דצמ׳` / `שיתוף המיקום נעצר` / `לא משותף`, `עצירה בכל הקבוצות`. |
| Group box with small map (`GL12`, `GL28`) | lang 18-redesign-live-box | GO, should-fix | Run lines now drawn (blue, red, black, green), blue dot visible, N and D circles apart. **Should-fix:** the third circle (T) sits under the `לראות את החברים במפה ›` link chip, only its top half shows. The runs fill a narrow strip in the middle of a wide tile (crop is wide, mostly empty). |
| Box line `… · שינוי` | lang 18, 19 | GO (now seen) | `המיקום שלך משותף עם 1 מתוך 2 קבוצות · שינוי`, `שינוי` in the accent colour. |
| Box, empty map | lang 19-redesign-live-box-empty | GO | Runs, no circles. |
| Role tag he (`GL40`) | lang 20-redesign-live-members-tag | not in frame | The shot is the same view as the box; the members list is below the fold. Was GO in the first review (shot 83), not re-proven here. |
| Role tag ru (`GL40`) | lang 24-redesign-live-members-tag-ru | GO (now seen) | Members tab, `Админ` pill beside the name for both admins, centred, no border. |
| Large text (`GL33`) | lang 21, 22-redesign-live-card4-large-end | GO, nits | Picture dropped, card scrolls, buttons after the last group. Same nits as before: initials spill out of the small circles; the names line cut inside `ועוד` (`…וע`). New nit: scrolled card text runs under the status bar icons. |
| Member circle on the mountain | lang 17-redesign-live-sheet | should-fix | The peak label `Kudebi 3,006 מ׳` draws over Noa's member circle (the height text crosses the face). Person marks should win over peak labels the way the pill now does. |

## Must-fix

None.

## Should-fix

1. Small map: the third member circle hides under the `לראות את החברים במפה` chip (lang 18); keep circles out of the chip's rectangle (or move the chip). Optionally tighten the crop so the runs fill more of the tile.
2. Mountain: peak labels draw over member circles (lang 17); hide or shift the label when it hits a person mark.

## Nits

- Hebrew names line with Latin names reads `2 Tamar ,Dubi ,Noa ועוד` (commas on the wrong side of each name; a bidi isolate per name would fix it). Real groups with Hebrew names will not show it.
- Paused pill: a clipped fragment of a peak label beside it (redesign3 19).
- Large text: initials outside circles, ellipsis inside `ועוד`, card text under the status bar when scrolled.

## What the shots cannot prove

Motion (pill in and out, sheet rise, map drag with the pill on top), real location and real members, the screen reader labels and announcement order, the 44 dp targets of the card rows (the `lang` a11y count reports 1 target under 44 dp, not identified), night mode for the card and the box (day only, apart from ru), Georgian, and any real phone. The Hebrew pill shots come from main's `redesign3` scenes on this branch's build, not from a round 3 scene.
