# iPhone redesign parity: the audit (Pini, 30.11.2026, big task 1 of the queue, decision 91)

Pini: "a full design for the iPhone. Take it very seriously, so that we miss nothing that exists on Android, and so that every product, design and
experience decision is kept and applies to the iPhone app too." After the audit and the plan: the App Store upload (task 2, Pini's gates).

This session only reads and writes documents. It changes no app code, no design, no strings.

## The job

Build the full parity map between the Android redesign (in `main`, `app/android/.../redesign/`) and the iPhone app (`app/ios/Gudi/`), and a plan to
close it. Two files in this folder:

1. `AUDIT.md`: one row per Android capability, screen state, behaviour and decision. Columns: id (`A-001`...), what (one line), where it is defined
   (canvas board code, handoff file, decision number), Android code (file), iPhone state (`done in the new design` / `exists, old design` / `missing` /
   `not applicable` with the reason), size (S, M, L), needs (design adaptation, architect, content strings, data, a Pini gate), notes.
2. `PLAN.md`: the proposed split into builder parts of about one Sonnet session each (like the Android UX pass parts 1 to 7), in build order, with for
   every part: the rows it closes, the handoff files the builder reads, what must be decided before code (design boards for iPhone-specific adaptation,
   architect review per `docs/ROLE-ARCHITECT.md`, Pini), the acceptance check (what a simulator screenshot or a unit test must show), and the size.

## What counts as "everything" (do not stop at screens)

- Every approved screen and state in `design/handoff/*/` from `2026-11-20-redesign-live` to `2026-11-30-redesign-food-map` (the last one is waiting for
  Pini; mark it as pending, not done). Day and night, Hebrew and English (and Russian and Georgian where text changes layout), large text, reduced motion.
- Behaviours that are not a screen: gestures (the pull sheets, the axis lock of 30.11, the run-to-run swipe, long press that shows a name, the
  hold-to-finish), motion specs, haptics, the first-run hints (sequence, timing, reset row), the "live for a moment" rule, picture vs live mountain,
  the Kobi side, offline and empty and error and loading states, the permission flows, the far-from-the-mountain rules, the no-descent save rule.
- Accessibility: the screen-reader strings (`app.sr_*`), focus order, large text, contrast values, touch targets.
- Data and contracts the iPhone must read the same way: `site/data/peak.json` (painted mountain, Kobi set, `rev`), `places.json`, `terrain.json`, runs,
  the server contract, the measurement events in `docs/GROWTH.md` (including `is_internal` and `install_channel`).
- Product decisions in `docs/DECISIONS.md` that bind the apps (35, 47, 55, 81, 83 to 91 and any other that names the apps): list each once as a rule row.
- Store and release: the iPhone variants (`#if DAYREC`, `variant=dayrec`), Live Activity, Sign in with Apple, TestFlight, App Store gates (`docs/APPLE.md`).
- Things that exist on iPhone and must not be lost.

## Where to read (cheap first)

`docs/STATUS.md` (section P, Part A, the log of 20 to 30.11), `docs/PARITY.md` (sections 22 to 25 are the redesign; the iPhone gaps list), `docs/APP-NATIVE.md`,
`design/redesign/README.md`, each `design/handoff/<date>-redesign-*/README.md` (and the `part-*.md` files in `2026-11-26-redesign-ux-pass`), `docs/QA.md` section 5
(the 18 acceptance rows), `app/android/qa/run.sh` (what the emulator checks), a listing of `app/android/app/src/main/java/io/github/pini236/skiapp/redesign/`
(85 files; read a file only to confirm a behaviour), and `app/ios/` (`CLAUDE.md`, `README.md`, the file tree, `project.yml`; the redesigned location sheet of 29.11 is the
first piece of the new design on the iPhone). Broad searches: use an Explore agent, do not read whole files. When a document and the code disagree, the code wins: say so.

## Rules

- English everywhere. Report to the manager session `session_01SJ69hvPgsv988fpVSzFq8z` in at most ten lines: the counts (rows by iPhone state and size), the five
  biggest gaps, what needs the architect, what needs design adaptation, what needs Pini.
- Mark every row "verified in code" or "from the documents only".
- Commit the two files on branch `claude/ios-parity-audit` and push it; the manager merges it. Do not touch `docs/STATUS.md` except one log line (three lines at most).
- Not tested on a device: say so. Model: Sonnet, medium effort. A session per task: finish and stop.
