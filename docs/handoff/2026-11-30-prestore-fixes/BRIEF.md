# Android pre-store layout fixes X1 to X4 (the design reviewer's NO-GO of 30.11.2026)

Pini wants to upload the Android build to Google Play as soon as it is safe. The design reviewer's second release pass (`design/redesign/review-release-2.md`, read its "Blockers" table first) says NO-GO for `fbdcc72d` because of four layout bugs, **no design decision needed**: fix them to what the approved boards already show, nothing new.
You are a Sonnet builder; this is a small, fast task (medium effort). Read `CLAUDE.md` and `docs/STATUS.md` first, then `app/android/CLAUDE.md`.

## The four fixes (shot names are in the report; the shots are in the artifacts of run 46393814457, parts `redesign3`, `redesign4`, `redesign5`, `storesmoke`)

- **X1: top pill, large text.** The countdown caption collapses to "…" and the second line is cut by the pill's bottom; only "20" and "-6°" are readable, on every mountain screen. The pill must grow in height with the font (the design says: from font scale 1.3 the top pill takes two lines, three if needed) and drop the subtitle line before it cuts the title.
  Spec: `design/handoff/2026-11-27-redesign-top-pill/`, `design/handoff/2026-11-23-redesign-everyone/` section 1 (layout switches at font scale 1.3). Code: `redesign/TopPill*.kt` and the pill block in `LiveMountain.kt`.
- **X2: top pill, English** (also in the release build). "days to …" and "Lifts start on…": the title and the date are lost. Fix by layout, not by wording: give the countdown half more width (the weather half shrinks, down to the icon and the temperature when it must), or let the caption wrap; do not change any string (content owns the wording; if you think a string must change, say so in the report and leave it).
  Check Hebrew, Russian and Georgian by their strings' length too (the ru and ka shots do not exist yet: measure with the same text-measuring rule, a unit test on the width decision is welcome).
- **X3: "my days", large text.** The vertical-drop total shows "11,0" for 11,090, a wrong number. At font scale 1.3 and up the four totals go in two rows of two (the approved rule) and a number is never cut: scale down before cutting. Code: `redesign/DayList.kt`, `MyDaysRules.kt` (rules with tests).
- **X4: the day screen's top bar.** The X button covers the first letter of the title: "ום שלי" instead of "היום שלי"; in the STORE build after every recording, and in "my day". The title starts after the X's width (44 dp) in both directions, and a long title wraps or shrinks, never runs under the X. Code: the day screen (`redesign/DayMountain.kt` and where `app.day_title` is drawn; grep it).

## Also look at (report in a line each, fix only if it is small and clearly a bug)

- The share video: the report says in r5 06 the date line and the speed label run off both card edges. Take the exported video from the `redesign5` artifacts of run 46393814457, extract three frames (`ffmpeg`, install it if missing), and say whether the text fits in a stable frame. If it does not, fix it (`redesign/DayShare.kt`, `StoryVideo.kt`); if it was mid-animation, say so.

## Process

Branch `claude/android-prestore-fixes` from `main`. The STATUS row "Android: pre-store layout fixes" is registered; return it to free when you finish. You cannot run Gradle here (no network): CI only. Push, then read only the failing step of the `android` workflow on your branch (unit tests plus debug build). Do not touch `app/android/qa/run.sh` or the workflows (DevOps owns them), strings (content), or any other screen. No new design: if a fix needs one, stop and tell the manager.
Add a unit test where the decision is pure (the large-text layout switch, the width split, the digit-safe scale). Do not merge: report to the manager session `session_01SJ69hvPgsv988fpVSzFq8z` in at most ten lines: what changed per X, the branch `android` run id and sha, the video verdict, and what you could not check. Say clearly that nothing was tested on a phone.
