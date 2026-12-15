# Night glow on MTA's lit line: `litLines` (15.12.2026)

Owner: the manager session. Architect verdict: GO with conditions (`docs/ARCHITECTURE.md`, 90e7366c). Pini's complaint: "the night lighting is not in place". Evidence: `docs/handoff/2026-12-15-new-items-vs-mta/REPORT.md` (night section and step 2): our night item lights the piste `New Goodaura`, which is MTA's New Goodaura 1; MTA lights New Goodaura 3, which runs along the New Goodaura chair. The research route `new-goodaura-3` (`research/new-runs/approx/approx-routes.json`) is 13 m (mean) from MTA's lit line. Both apps draw the glow across the chair today.

## The five architect conditions (all mandatory)

1. The line goes in a NEW top-level array `litLines[]` in `site/data/new-routes.json` (schema stays 1, `rev` bumped), carrying the decision 110 gate checks (descent, ends). NOT a flag inside `routes[]`: every reader shipped today (TestFlight 93 and 94, the preview APKs, any build cut before the change) draws each `routes[]` entry with a line as a new run, so a data refresh would draw New Goodaura 3 as a new run on those builds.
2. The night item in `site/data/whats-new.json` names it in its own field `litLines: ["new-goodaura-3"]` (not `routes`). Its `refs` stay and are the fallback (a reader that does not know `litLines` keeps today's behaviour).
3. Allowed uses of a lit line: the glow, the lamps and the night stop's framing. Never a drawn line, a star, a tap, the `new` lens, run facts, share, run detection, film or profile. Add the use `light` to `site/data/approx-routes-use.json` (the data gate must fail if a lit line is used for anything else).
4. The night card's facts row prints a name from the item data, not `refs.first`: new item field `place` (a proper name, not translated: `New Goodaura 3`). No new strings.
5. Pinned tests on both apps, including one that the iPhone decoder ignores the unknown top-level key (a reader without `litLines` support must not break) and one that a `litLines` entry is never returned by the drawn-routes, new-lens or tap code.

## Agreed shape (builders code against this; the data session produces it)

```
new-routes.json: "litLines": [ { "id": "new-goodaura-3", "name": "New Goodaura 3", "g": [[lat, lon], ...], "conf": "medium", "src": { ... } } ]
whats-new.json (night item): "litLines": ["new-goodaura-3"], "place": "New Goodaura 3", "refs": ["New Goodaura"]
```

Resolution rule in both apps: if the night item has `litLines` and every id resolves, use their points for the glow, the lamps and the night stop's framing, and show no lit piste at all; otherwise use `refs` exactly as today. The night lens must not list `New Goodaura` as a lit run when litLines resolve (show the item's own night card); say in the report what the lens shows.

## Who does what

| Part | Owner | Branch | Done when |
|---|---|---|---|
| Data, gate, tools, use file, the approx research output, report | the MTA checker `session_017QrNw8coLL1mWFXrYXT2dB` | `claude/night-litlines-data` | `tools/check-map-data.py`, `tools/build-new-routes.py --check` and the tests green; head sent to the manager; the manager merges it to `main` first |
| Android reader, rules, glow, lamps, framing, card name, tests, one QA shot of the night stop | a new Android builder (Opus, high) | `claude/night-litlines-android` from the data head | `android` green, the night stop shot looked at (glow along the right line), pinned tests |
| iPhone reader, rules, glow, lamps, framing, card name, tests | the iPhone parity builder `session_017QrNw8PiYL79hqGvmcgVmP` (it already owns the iPhone WhatsNew files; a second iPhone session would conflict) | `claude/ios-tour-parity` | `iOS` push green, `shots=wn` night stop looked at, decoder test |

Rules: nothing of MTA's map is stored or published; the line is our own approximate route; Pini's 14.12 decision (only the six announced items) is unchanged, so no new run, star or card appears. Not on a device. A store build needs both apps and the data merged.
