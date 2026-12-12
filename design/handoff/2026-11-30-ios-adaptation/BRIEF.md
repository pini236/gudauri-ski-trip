# Designer brief: the iPhone adaptation boards (Pini, 30.11.2026, big task 1, decision 91)

Pini: the iPhone gets every product, design and experience decision of the Android redesign. The look is already approved; **do not redesign it.** You draw only
where the iPhone is a different platform, so that the builders do not guess. Canvas first (rule 7): Pini approves, then the builders (Sonnet) build.
Read first: `docs/handoff/2026-11-30-ios-parity/PLAN.md` (Gate 0, G0.2) and the rows of `AUDIT.md` whose "needs" says "design adaptation" (grep it; the "Notes per area" at the end
list the topics), `design/redesign/README.md`, `design/redesign/canvas/CONVENTIONS.md`, the newest tools in `design/redesign/tools/` (`fm_boards.py`), and the approved Android handoffs
in `design/handoff/` that each topic names.

## Topics (one board group each; day and night, Hebrew and English; iPhone frame 393 x 852; recommend one option per topic)

1. **Sheets.** iOS detents and swipe-down dismissal against the Android pull sheets (peek, half, full): which sheets are real system sheets and which stay custom over the mountain
   (run card, shelf, menu, group, trip, food, station, day); grab handle; floating glass (8 pt margins) or opaque; what the detents are for each.
2. **Back and gestures.** The edge back-swipe against the first-run hints' tap capture, the sheet drag, the run-to-run swipe (axis lock of 30.11) and the hold-to-finish; X01 non-dismissible.
3. **Haptics and names.** Map every Android vibration spec to a `UIImpactFeedbackGenerator` / notification style; the long-press name pill for icon-only buttons (B10) without tooltips; reduced motion.
4. **Dynamic Island and Live Activity.** Lock screen, compact, minimal and expanded layouts for the recording (L05 is a schema only): no live speed, a finish action, the end state for "one descent"; the recording pill and the clock against the Dynamic Island.
5. **Dynamic Type.** Instead of the Android 1.3 rule: caps for the big numbers (130 percent), layouts at the largest accessibility size for the dock, top pill, shelf cards, run card, menu tiles and the ski pass.
6. **System controls.** Native date and time pickers in the trip form, the keyboard with the six code boxes, the permission pre-asks (location, notifications, Photos) and the Settings deep link, the Apple button first in sign-in.
7. **Links.** Apple Maps against Google Maps for the ticket office and navigation, the SKIPASS app check, the share sheet and saving to Photos (the saved and failed states of DV).
8. **Safe areas.** The "me" button and the top pill against the notch and the Dynamic Island, the dock against the home indicator, the far-from-the-mountain card, landscape not supported.
9. **Run profile in RTL.** Android mirrors it (the top at the start side); the iPhone and the site keep it left to right. Draw both and recommend one.

Do not draw: the opening screen question, fonts, language entry (Pini confirms those separately), the food map and meetup entry (boards `FM`, pending), games, the stage architecture (with the architect).
No explanatory lines inside the product when the design is good (CLAUDE.md). New product text goes to the content session `session_019k19PuDmyzecDEFv7DGcdx`; reuse existing keys wherever possible.

## Output and process

A page "iPhone: התאמות" in the redesign canvas (https://claude.ai/artifact/8NrAKy97KWRj3JWcxx41yQ), boards `IP00` (summary and at most six yes/no questions for Pini) then `IP1` onward; the tool `design/redesign/tools/ip_boards.py`;
a handoff folder `design/handoff/2026-11-30-ios-adaptation/` with one `part-*.md` per topic for the builders (what is different, the exact iOS behaviour, which approved Android board it adapts).
Register your row in `docs/STATUS.md` (Canvas: iPhone adaptation) and push it to `main` before starting; add one log line (three lines at most) at the end. Report to the manager session
`session_01SJ69hvPgsv988fpVSzFq8z` in at most ten lines. Not checked on a device: say so. If a topic needs the architect (stage, memory), say so and move on.
