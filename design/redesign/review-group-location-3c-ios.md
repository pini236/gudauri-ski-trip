# Design review 3c: iPhone group location round 3, re-shoot (read only)

- Run: `iOS` 50077635549, `shots=grouploc3,shell`, commit `bf9d74e9`, artifact 17140149504 (112 PNGs).
- Follows `review-group-location-3b-ios.md` (GO with one must-fix: blank `gl3-card-one-out-he` and `gl3-card-zero-he`).
- Reviewer: Opus subagent of the manager, 17.12.2026. No app code changed.

## Verdict: GO

Must-fix list is empty. The two card shots now render, the dead button at zero is seen, and the Hebrew shell sheets lay out right to left correctly after `4379b964`.

## 1. `gl3-card-one-out-he`: GO

- Rendered fully (title, me, four lines, `הקבוצות שלך`, two rows, two buttons).
- `גודאורי 2027` checked (filled purple check, full-strength name and member circles); `סקי עם המשפחה` left out (empty ring, name, initials and circles at about 40 percent).
- Button names the action and the count: `לשתף מיקום עם קבוצה אחת`.
- `לא עכשיו` is a full-width outlined button the same size as the primary.
- Target: the check ring is about 25 pt drawn; whether the whole row is the touch target cannot be seen in a still.

## 2. `gl3-card-zero-he`: GO

- Both rows left out, both dimmed.
- Primary button is pale lavender with faint text `לשתף מיקום` and no count: reads as disabled, not as an active yes.
- Nothing on the card implies anything was sent.
- `לא עכשיו` unchanged, equal weight, and now the only strong control.

## 3. Hebrew shell sheets after the RTL change: GO

| Sheet | Shot | Result |
|---|---|---|
| Mountain now, lifts tab | `gl3-rtl-lifts-he`, `shell-lifts-he-day` | Title right, `רכבלים` first on the right, names right, values left |
| Mountain now, weather tab | `gl3-rtl-weather-he` | Rows right to left, temperatures and numbers read correctly, source link left |
| Settings | `gl3-rtl-settings-he`, `settings-he-day` | Back chevron right of the title, disclosure chevrons left, switches left, segmented `אוטומטי / יום / לילה` right to left |
| Menu | `shell-menu-he-day` | Tiles and icons mirrored correctly, `חדש` pill on the left end |
| Run card | `shell-run-he-day` | Title and colour badge right; the elevation chart stays left to right (correct, not mirrored) |
| Lift station card | `shell-station-he-day` | Right aligned, no clipping |
| Ski pass | `shell-skipass-he-day` | Day chips 1 to 6 run right to left, rows right aligned, prices left |
| Me | `shell-me-he-day` | Rows right to left, chevrons left |
| Group sheet, members and flights | `gl3-members-he`, `gl3-box-map-he` | Tabs right to left, `מנהל` tag beside the name, flight codes read correctly |
| Sharing sheet | `gl3-shares-he` | Switches left, names right, close `X` left |

No clipped or overlapping text inside any sheet, and no sheet mirrored wrongly.

Not found in this artifact (not in the `shell` part): the food map, useful places and cameras, and the games entry as sheets. They were not checked.

## 4. Regressions from the RTL change

None seen. The two items below also show in English shots, so the RTL change did not cause them.

## Coordinator's question: empty white card in `shell-shelffly2-he-day` and `shell-pre-he-day`

- `shell-pre-he-day`: no empty card. The normal home screen (dock, map buttons, top row). No defect.
- `shell-shelffly2-he-day` and also `shell-shelffly-he-day`: an empty rounded card over the map (above the chips in `2`, alone in the first).
- The same empty card is in `shell-shelffly-en-night` (English, left to right, dark). So it does **not** come from the RTL change: **pre-existing**.
- It is probably the shelf mid-transition while the camera flies (the scene name), but that is not proven. Should-fix: confirm whether a user can see this blank frame. I did not compare it with a `main` shot set.

## Should-fix

1. **Top row under the status bar.** In `gl3-joined-he`, `gl3-shares-he`, `gl3-box-map-he`, `shell-me-he-day` and also `shell-me-guest-en-night`, the top row (and the live pill) sits at the very top, so the clock, the island and the battery cover `ימים לפתיחה` and the ring. Other shots from the same minutes (`gl3-rtl-lifts-he`, `shell-dock-he-day`) are correct. It appears in English too, so it is not from the RTL change. A user would see it as broken if it is real: find out whether it is a QA launch state or the shell losing its top safe-area inset (for example when the live pill shows or a large sheet is up). Check it on a device before TestFlight.
2. Empty shelf card during the shelf fly (above, pre-existing).

## Nits

- Zero state: the disabled label is very faint. Fine for disabled, but it is barely legible.
- A faint pale dot at the bottom left behind the Mountain-now sheet (`gl3-rtl-lifts-he`, `gl3-rtl-weather-he`). Probably a map control under the sheet.
- Carried over from 3b: crowded initials in the overlapping circles at XXXL.

## Not seen

- Motion and sheet transitions.
- Real location and the server.
- VoiceOver and the accessibility row reading.
- Touch target sizes.
- A real device.
- Food map, useful places and cameras, and games entry sheets: not in this artifact.
