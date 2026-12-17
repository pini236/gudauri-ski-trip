# Design review 3b: group live location round 3, iPhone (17.12.2026)

Reviewer: design reviewer (read only). Second pass after `review-group-location-3.md` (iPhone NO-GO for left-to-right Hebrew sheets).
Spec: `design/handoff/2026-12-15-group-location/README.md` "Round 2" and "Round 3" (canvas `grp` version 40, `GL20` to `GL41`), `docs/handoff/2026-12-17-group-location-card-3/BUILD-BRIEF.md`, architect verdict `e2e2d2c9`; paused text `שיתוף המיקום נעצר`.
Shots: `ios.yml` run 50050522359 (`shots=grouploc3`, `claude/group-location-ios-3` `bf9d74e9`), artifact 17118057885. The fix itself is `4379b964` (one line in `ShellView.swift` passes the layout direction to the shell's sheets; the small map draws above its label band, night gradient from tokens).

## Verdict

**GO with one must-fix**: the right-to-left fix works on every Hebrew sheet that was shot, and both earlier should-fix points are fixed. But two of the card states (`one out`, `zero`) were not captured (blank white frames), so the dead-button-at-zero condition is not shown on this build. Re-shoot them before the merge.

## Per screen

| Screen | Shot | Verdict | Notes |
|---|---|---|---|
| Card, every group checked (`GL22`) | gl3-card-all-he | GO | Right to left now: title, line icons and checks on the right, member circles beside the names. Button `לשתף מיקום עם 2 קבוצות`, `לא עכשיו` a full outlined button of equal size. Wording per round 3. |
| One group out (`GL23`) | gl3-card-one-out-he | **must-fix (shot)** | Blank white frame, byte-identical to the zero shot (same md5). Not judged. |
| Zero (`GL24`) | gl3-card-zero-he | **must-fix (shot)** | Blank white frame. Architect condition "button dead at zero" not seen on this build (it was seen on `be9e3658`). Either a qa route timing fault or the card no longer renders after a row toggle: prove which. |
| Partial failure (`GL25`) | gl3-card-fail-he | GO | Right to left; `משותף` green check, `לא נשמר` red mark at the row end, `לנסות שוב`, `סגירה`. The extra red line `אין חיבור לשרת…` stays acceptable (nit from round 1). |
| Group joined later (`GL26`) | gl3-card-later-he | GO | `לשתף מיקום עם הקבוצה?`, `המיקום שלך כבר משותף עם קבוצה אחת אחרת`, one-group button `לשתף מיקום`, date line `עד 15 בפבר׳, יום אחרי הטיול`. |
| Sharing sheet (`GL27`) | gl3-shares-he | GO | Right to left: faces at the start, switches at the end, `×` at the end. `שיתוף מיקום`, `המיקום שלך משותף עם 1 מתוך 2 קבוצות`, rows `עד 16 בינו׳` / `לא משותף`, `עצירה בכל הקבוצות`. Switch knobs mirror correctly (on = knob left). |
| Group box with small map (`GL12`, `GL28`) | gl3-box-map-he | GO | Header right to left (`גודאורי 2027` right, `הזמנה` left). Map draws runs, the blue dot and the member circle fully above the label band (earlier should-fix fixed). `לראות את החברים במפה ‹`, `עצירת שיתוף המיקום`, `… · שינוי`. Nit: the line says 3 members share, the map shows one circle (fixture may place the others out of the crop). |
| Box paused, night | gl3-box-empty-he | GO | `שיתוף המיקום נעצר`, `המשך`. Map tile now dark navy with light run lines (earlier should-fix fixed). |
| Large text (`GL33`) | gl3-card-xxxl-he | GO, nit | Right to left, picture dropped, buttons after the groups. Nit (same as Android): initials in the overlapping member circles crowd each other at this size. |
| Role tag he | gl3-members-he | GO | `מנהל` beside the name, `מיקום משותף` with the pin. No regression. |
| ru card, new member line he/ru, role tag ru | gl3-card-all-ru, gl3-joined-*, gl3-members-ru | not re-read | Not touched by the fix beyond direction (ru is LTR); no regression expected. |

## Side effect: every shell sheet now gets the app's direction

| Sheet | Shot | Verdict | Notes |
|---|---|---|---|
| Mountain now, lifts tab | gl3-rtl-lifts-he | GO | Title right, segmented control `רכבלים` first on the right, lift names right and values left, no clipping or overlap. |
| Mountain now, weather tab | gl3-rtl-weather-he | GO | Rows right to left, dashes at the row start, footer and the Open-Meteo credit right-aligned; Latin peak names inside Hebrew lines order correctly. |
| Settings | gl3-rtl-settings-he | GO | Back chevron `›` on the right, row chevrons `‹`, icons at the start, switches at the end and mirrored correctly, segmented `אוטומטי · יום · לילה` reads from the right. |

Judgement: the change is right (it fixes a real bug: earlier reviews found the Hebrew menu sheet left to right, ledger D1b) and narrow (one modifier on the shell's sheet content, same source as `GudiApp`). The risk is limited to sheets that had their own manual mirroring as a workaround and might now flip twice, and to sheets not shot here (menu, food, places and cameras, run and lift cards, games entry). Views that pin `.leftToRight` on purpose (day ridge, timelines, numbers) keep it, since an explicit inner environment wins. Recommendation: one `shots=nav` (or the shell sheet scenes) on the branch head before or right after the merge, looked at in Hebrew only.

## Must-fix

1. Re-shoot `gl3-card-one-out-he` and `gl3-card-zero-he` (both blank white) and show the faint row and the dead `לשתף מיקום` button at zero; if the blank is the app, not the qa route, fix it.

Should-fix: none. Nits: the map shows one of three sharing members; crowded initials at the largest text size.

## What the shots cannot prove

Motion (card rise, row toggle, pill), VoiceOver labels and order in right to left, the 44 pt row targets, real location and the permission prompt after the card closes, behaviour on a device. Not on a device.
