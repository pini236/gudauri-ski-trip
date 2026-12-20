# Lifts list shows 12 lifts, 11 open (Pini, 20.12.2026): fix on both apps

Model: Sonnet, effort medium (Pini: no expensive model). Branch only, the manager merges. Nothing goes to Apple or Google from the builder.

## What Pini saw

The lifts sheet says 12 lifts and 11 open, on the opening day. `/api/status` (checked 20.12 09:30Z) returns 13 lifts and all 13 are open:
Kobi, Zuma, Firni, Shino, Truso, Kikilo, Kudebi, Soliko, Pirveli, Sadzele, Goodaura, Snow Park, New Goodaura.

## Cause (read from the Android code; iPhone to confirm in its own code)

1. The board is built from the main side only: `LiveLifts.board()` uses `Runs.mainLifts` (lat at or below `KOBI_LAT` 42.5115), so Kobi and Truso (both in our data, both in the report, both open) are left out. `MainActivity` builds `liftNames` from the same list, so the pill and the count follow it.
2. Khada is on the board (we keep it on the map, decision of 13.12) but MTA's inventory of 21 lifts has no Khada, so the report says nothing about it. `LiftStatus.isOpen` returns null for it, it is not counted open, and the count reads 11 of 12.

## Required behaviour (both apps)

1. The lifts board is every lift in the data that has a name and is not `inactive`, on both sides of the mountain (Kobi side included). A Kobi side lift opens its lift card like any other (the stage already handles far lifts: A1 and I1 `frameLift`); check that a tap on Kobi and Truso works.
2. With a **fresh** report, a lift the report does not mention is not on the board and not in any count. It stays drawn on the map (Pini, 13.12: Khada and the old Snow Park chair stay on the map until we are certain). Without a fresh report nothing changes (every board lift is listed, with its rise, no counts of open).
3. The same total everywhere: sheet header `open / total`, top pill summary, home or season tiles, the `status_view` telemetry `total`, and the "opened since you checked" changes. One function, not a copy per screen.
4. Expected result with today's report: **13 of 13 open**. The Android `names.size` and `open` come from one definition of the board.
5. Do not change map drawing, the Stage, the games or strings. No new design: two more rows in a list, nothing else visible changes. No new text.
6. Leave `Runs.mainLifts` for the map layers; only the board and count use the new list.

## Shared fixture (Android owns it, iPhone merges it)

`tools/fixtures/lift-board.json` with cases: today's real report (13 of 13); a report that omits one lift (Khada: not listed, not counted); a report with one lift closed (12 of 13); a stale report (no counts); `inactive` and unnamed lifts excluded; Kobi side included. Android pushes the fixture commit first thing; the iPhone builder starts by reading its own code, then merges that commit. Both unit tests read the fixture.

## Tests and proof

- Android: unit test on the fixture, `android` run green; if the lifts sheet already has a seeded QA step, make it log `lifts board N/M` and assert it.
- iPhone: `GudiDomain` test on the fixture (Linux), `ios.yml` is the compiler; one `shots=` run that shows the lifts sheet if a scene exists. Not on a device.
- Say in the report what was NOT proven.

## Parity and notes

- `docs/PARITY.md`: add one row: the site's lift list has the same main-side rule (not changed here, no site work).
- Not in scope: the lifts MTA lists that we do not have at all (4 carpets, 3 drag lifts, the second Kobi gondola); a separate search session handles them (`docs/handoff/2026-12-20-missing-lifts-and-runs/BRIEF.md`).
- A log line (three lines at most) in `docs/STATUS.md`; return your row to "free" when merged.
