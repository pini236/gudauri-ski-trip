# Design review: group live location, round 3 (17.12.2026)

Reviewer: design reviewer session (read only). Spec: `design/handoff/2026-12-15-group-location/README.md` "Round 2" and "Round 3", boards `GL*` (canvas version 40), `docs/handoff/2026-12-17-group-location-card-3/BUILD-BRIEF.md`, architect verdict `e2e2d2c9`. Override: paused = `שיתוף המיקום נעצר`.

Shots:
- Android: `android-qa` run 50030432445 (`claude/group-location-android-3`, `600b184e`), parts `redesign3` (artifact 17108965049) and `lang` (17106515320). The run is red, but on `redesign3` checks that are not group location (drag drift L-6 75.2 px, the hint steps); `lang` green.
- iPhone: `ios.yml` run 50021240174 (`shots=grouploc3`, `be9e3658`), artifact 17103718290, 14 `gl3-*` shots (not 15).

## Verdict

| Platform | Verdict |
|---|---|
| Android | **GO with one must-fix** (pill text crossed by a map label) and should-fix on the small map |
| iPhone | **NO-GO** until the Hebrew card, the sharing sheet and the group box lay out right to left |

## Android, per screen

| Screen | Shot | Verdict | Notes |
|---|---|---|---|
| Card, 4 groups checked (`GL22`) | 23 | GO | Title `לשתף מיקום עם הקבוצות?`, plural `חברי הקבוצות…`, line 4 the round 3 text, button `לשתף מיקום עם 4 קבוצות`, `לא עכשיו` a full outlined button of the same size. Conditions 1, 2, 5 met on screen. |
| One unchecked (`GL23`) | 24 | GO | Row faint, button `לשתף מיקום עם 3 קבוצות`. |
| Zero (`GL24`) | 25 | GO | Button dead, `לשתף מיקום`; `לא עכשיו` live. |
| Partial failure (`GL25`) | 26 | GO | `משותף` green check, `לא נשמר` red sign and word, `לנסות שוב`, `סגירה`. |
| Group joined later (`GL26`) | 27 | GO | One-group card, `המיקום שלך כבר משותף עם 3 קבוצות אחרות`. |
| Sharing sheet (`GL27`) | 28 | GO | `שיתוף מיקום`, `המיקום שלך משותף עם 2 מתוך 4 קבוצות`, rows `עד…` / `שיתוף המיקום נעצר` / `לא משותף`, `עצירה בכל הקבוצות`. |
| Group box with small map (`GL12`, `GL28`) | 81 | GO, should-fix | Wording right (`המיקום שלך משותף עם הקבוצה`, `עד 27 דצמ׳ · 3 חברים משתפים גם`, `לראות את החברים במפה ›`, `עצירת שיתוף המיקום`). The map is a flat two-tone ridge with no run lines, so it does not read as our mountain (the canvas and the iPhone draw runs); the three circles and the blue dot are stacked in one spot (N over P over T, the dot under T), so no circle is legible. Spread or offset overlapping circles and draw the run lines of the crop. |
| Box, empty map | 82 | GO | Map without circles; the canvas draws no other empty state. |
| Role tag (`GL40`) | 83 | GO | `מנהל` pill beside the name, centred, no border. The place line with the pin is below the fold. |
| Pill, new member line (`GL6`) | 18 | **must-fix** | The peak label `Kobi 3,006 מ׳` draws over the pill text (text on text). Same in the paused pill (19). The new-member line `המיקום שלך משותף גם עם Tamar Avraham` is half covered by the tester `kobi:` line (QA only). |
| Paused pill | 19 | must-fix (same) | `שיתוף המיקום נעצר` and `המשך` are crossed by the Kobi label. String on the branch is `נעצר` (checked in `i18n/strings.json`). |
| Large text (`GL33`) | lang 12, 13 | GO, nit | Picture dropped, card scrolls, buttons after the last group. Nit: the initials scale with the font and spill out of the member circles; the names line is cut inside `ועוד` (`…וע`) instead of before it. |
| New member, ru | lang 14 | GO | Two lines, under the tester line. |
| Role tag, ru | lang 15 | **not seen** | The shot shows the Meetings tab, not Members. |

Nits (Android): the check sits at the row start (right) while `GL22` draws it at the row end (left); the canvas group names are bold; line icons differ (people and pin where the board has eye and pause); the box sits under the tabs with a grey fill while the canvas puts it above the tabs, outlined, with a pin icon by the title; `Ski club Haifa` alone shows no own circle (`GL29`).

## iPhone, per screen

| Screen | Shot | Verdict | Notes |
|---|---|---|---|
| Card all, one out, zero, failure, later (`GL22` to `GL26`) | gl3-card-* he | **must-fix** | Wording, counts, dead button at zero, equal `לא עכשיו`, `משותף` / `לא נשמר` are all right, but the whole card is laid out left to right in Hebrew: title, line icons, header and checks on the left, text ragged. The mountain screen behind it (`gl3-joined-he`) and the Members scene are right to left, so the presentation path of these sheets loses the layout direction (or the qa route does; prove which on the simulator). |
| Sharing sheet (`GL27`) | gl3-shares-he | **must-fix** | Same: switches on the right, faces on the left. Wording right. |
| Group box with small map | gl3-box-map-he | must-fix (direction), else GO | Header `גודאורי 2027` left, `הזמנה` right: left to right. The map reads well (run lines of the mountain, blue dot, circles), but the member circles sit on the bottom edge and are half hidden by the label bar (should-fix). `המיקום שלך משותף עם 1 מתוך 2 קבוצות · שינוי` present. |
| Box paused, night | gl3-box-empty-he | GO | `שיתוף המיקום נעצר` (override applied), `המשך`. Nit: the map tile is bright white on the night sheet. |
| Large text | gl3-card-xxxl-he | GO apart from direction | Picture dropped, buttons after the groups (only two groups, so scrolling not shown). |
| Card, ru | gl3-card-all-ru | GO | `Показывать геопозицию 2 группам`, fits on one line. |
| New member line he, ru | gl3-joined-* | GO | One line he, two lines ru, under the pill, with the newcomer's circle; pill right to left in he. |
| Role tag he, ru | gl3-members-* | GO | `מנהל` / `Админ` beside the name, centred; pin at the start of the place line. |

Nits (iPhone): the card picture is a plain gradient with no mountain; the failure state adds a red line `אין חיבור לשרת…` not on `GL25` (acceptable, says which state); the close `×` on the sharing sheet and on the new-member line are not on the boards.

## Must-fix

1. iPhone: the consent card, the `שיתוף מיקום` sheet and the group box render left to right in Hebrew; make them right to left (and show it in a new `shots=grouploc3`).
2. Android: the peak label on the mountain draws over the pill and the paused pill; the pill must stay above map labels.

Should-fix: Android small map (circles stacked, no runs); iPhone small map (circles under the label bar).

## Not seen

- Android role tag in ru (wrong tab), the box line `… · שינוי` on Android (the box scene has one group), the Android place line with the pin.
- Screen reader labels and the 44 pt row target (not visible in shots; rely on the builders' tests), motion, a real device, day and night for the card (day only), Georgian.
