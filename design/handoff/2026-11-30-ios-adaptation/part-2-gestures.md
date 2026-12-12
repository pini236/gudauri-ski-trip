# Part 2: back and gestures (board IP2)

**Adapts:** hints (`2026-11-26-redesign-hints`, `-27-hint-motion`), run card axis lock (`docs/handoff/2026-11-30-run-card-fix`), day dialogs X01, story (DS), ridge strip (DT2), record hold (RX).

- **Edge back swipe:** only on pushed pages (settings, account, about, language, sign-in, my days, records, a day, the ski pass page, the trip page, games). In Hebrew it starts at the **right** edge (leading in RTL) and the page slides left; in English the left edge. **Corrected (Pini, 3.12.2026): the system navigation bar and its back button stay on pushed pages, as shipped in 1.2.0; the edge swipe works with it.** A page does not draw its own back arrow next to it (day ridge, story, records had two arrows and lost their own). The mountain is the root: no back swipe there, nor on sheets or the story.
- **First-run hints:** a tap anywhere is the next hint (consumed). Drags, pinches and long presses do nothing (a long press closes an open hint, as B10 says). Android's system back closes the sequence; the iPhone has no such gesture on the root, so only the X closes it. Interruptions as Android (pause and resume).
- **Run card axis lock (30.11 rule):** one axis per gesture, decided once when the movement passes 10 pt in either axis: `abs(dy) > abs(dx)` → vertical (the sheet or the inner scroll), else horizontal (run to run, 60 pt, toward the start = next run). After the decision drift is ignored. Implement as one `DragGesture(minimumDistance: 0)` on the card with the pure rule shared with Android (`PullRules.axis`, share the fixture), not two competing gestures; the sideways swipe does not start within 20 pt of the screen edge.
- **Long press on an icon button:** the name pill (part 3), not `.contextMenu`.
- **Hold to finish recording:** `onLongPressGesture(minimumDuration: 1)` with the ring filling; at the end `.notification(.success)`. VoiceOver: the button exposes an accessibility action "סיום" that asks for a confirmation (double-tap-and-hold is awkward).
- **Story player:** tap halves back/forward, hold pauses, swipe down closes (full-screen cover, no edge swipe).
- **Ridge strip (DT2):** horizontal scroll starts 16 pt from the edges, so an edge swipe is always back.
- **X01:** no grabber; swipe down, a tap outside and the edge do nothing; only "להמשיך" and "לסגור את היום". Focus starts on the title.
