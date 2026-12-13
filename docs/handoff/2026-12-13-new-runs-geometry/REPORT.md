# New runs geometry: report (in progress)

Builder session `session_017QrNw65Td9REHgsrb8UDUR`, branch `claude/new-runs-geometry`, 13.12.2026. Brief: `BRIEF.md`.

## Top lines (kept current)

| Candidate | Found? | Source | Confidence | Still missing |
|---|---|---|---|---|
| Tatra 3 | not yet | OSM: none (no way, no history, no note) | n/a | GPS check running |
| Kobi 3 | not yet | OSM: none | n/a | GPS check running |
| New Goodaura 3 | not yet | OSM: none | n/a | GPS check running |
| Kobi 2 (run) | not yet | OSM: two ways named `Kobi` only (668794718, 1259783835), already our `Kobi` | n/a | GPS check running |
| Two new T-bars | not found in OSM | OSM: no `drag_lift`/`t-bar` way except Zuma (platter) | n/a | |
| Covered carpet (200 m) | not found in OSM | OSM: only the two old carpets (37 m, 29 m) | n/a | |
| Khada and old Snow Park chairs removed | not confirmed by OSM | both chairs still in OSM, last edited 14.2.2026 (changeset 178541762) | n/a | MTA says removed (18.9 and 9.12.2026) |

## Evidence (so far)

- OSM API `map` call, bbox `44.44,42.44,44.56,42.54`, read 13.12.2026: 67 ways with `piste:*` or `aerialway`. Newest piste or lift edits: Sadzele 3 (18.10), Sadzele and Kudebi chairs (5.11, pylons added). No way created or deleted with a piste or lift tag since 1.1.2026 other than the Sadzele 1 and 3 ways (14.2) and Kudebi 1 and 2, Goodaura 2, Sportuli 2 splits (25.2).
- Changesets touching the piste and lift ways since 1.9.2025 downloaded and read (175148095, 178541762, 179054925, 179071796, 179175137, 184105687, 190675491, 191497826, 191511752; plus local 181410096, 183271117, 187132947, 190675582, 192554045): no create or delete of Tatra 3, Kobi 3, a T-bar, a carpet; no delete of Khada or Snow Park.
- OSM notes in the bbox (81, open and closed): none mentions a new run or lift.
- Overpass (`overpass-api.de`): connection closed by the proxy tunnel mid-exchange, 13.12.2026; not needed for the above (the OSM API covered it).
