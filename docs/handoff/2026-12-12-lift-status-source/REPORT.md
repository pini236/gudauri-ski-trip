# Lift status source: which MTA page to rely on (12.12.2026)

Branch `claude/lift-status-source`. Off and not deployed; `fetch_status` still returns 501.

## Comparison

| | A. New resort page `https://mta.ski/en/resorts/gudauri-kobi` | B. Old status page `https://status.mta.ski/en/gudauri/{gudauri,kobi}` | C. Other mta.ski pages / APIs |
|---|---|---|---|
| Reachable from the cloud session | Yes, HTTP 200, 675 KB, plain `curl` | No: `CONNECT tunnel failed, response 502` (egress proxy; earlier notes: HTTP 500 off-season) | `/en` and `/en/resorts` (200) carry the same data for all four MTA resorts. `season.mta.ski`: proxy 403 (host not allowed). `/api/resorts/.../operations` and `/en/resorts/gudauri-kobi/status`: 404. `sitemap.xml`, `robots.txt`: 200, no status or API page listed |
| What it lists | `operationalInventory.assets[]`: 21 lifts and 41 trails, one object each: `assetId` (uuid), `name`, `type` (`lift`/`trail`), `effectiveStatus`, `reason`, `lastVerifiedAt`, `estimatedRecoveryAt`, `operatingFrom`/`operatingTo` (the day's approved hours, 06:00 to 13:00Z = 10:00 to 17:00 Georgia), `liftType`, `difficulty`, `nightLighting`, `snowmaking`. Plus `generatedAt` (server build time) and a separate catalogue (name, length, station heights, ride time) | Fixture of 8.6.2026 (archive copy): lifts only, `id, name, type, status (1 or 2), bottom, top, time, length`; no trails, no update line, wrong open/close dates | Nothing more: no JSON endpoint is named in the page code (no `/api/` path, no fetch URL; only Google Tag Manager, a CRM widget and map links) |
| Status values | Page's own text table: `OPEN` "Open", `CLOSED` "Closed", `DISRUPTED` "Delayed", `PENDING_CONFIRMATION` "Awaiting opening confirmation", `UNKNOWN` "Unknown". Reasons: `TECHNICAL_ISSUE`, `WEATHER`, `SAFETY`, `SCHEDULED_MAINTENANCE`, `DAILY_OPENING`, `ISSUE_RESOLVED`, `OTHER`, `OUTSIDE_OPERATING_HOURS`, `AWAITING_CONFIRMATION`, `PLANNED_OPEN_CLOSE`. Note on the page: "Opening requires an operator confirmation for the current operating session" | Numeric, 1 and 2 both shown "Off"; the value for open was never seen | n/a |
| Seen in data | 12.12.2026 18:31Z: all 62 assets `CLOSED` / `PLANNED_OPEN_CLOSE`, `lastVerifiedAt` 4 and 11.11.2026 | 8.6.2026: all off | n/a |
| Stability | Named JSON fields, a clear status enum, timestamp; a new site (the demo-data and "mapping verified" strings show it is still being built, so field changes are possible) | Older Next.js page, numeric codes, no timestamp | n/a |
| Off-season / open day | Off-season: all CLOSED with a planned reason. Open day: **never seen**; the enum says OPEN exists, but an OPEN asset has not appeared in anything we can read | Off-season: Off; open day never seen | n/a |
| Archived copies from an active day | `archive.org` is blocked for this session (proxy 403) and `web.archive.org` resets the connection; **none could be checked** (I did not try other routes) | same | same |
| Our coverage | 13 of our 14 named lifts' names match (Pirveli, Soliko, Goodaura, New Goodaura, Kikilo, Kudebi, Snow Park, Shino, Zuma, Sadzele, Firni, Truso, Kobi). **Khada has no lift asset** (maybe one of the two "No Name" drag/carpet assets; no proof). 24 of our 34 pistes by exact name, plus 4 MTA trails we do not have (`New Goodaura 3`, `Kobi 2`, `Kobi 3`, `Tatra 3`) | 11 of our lifts mapped (no Firni/Khada), six on the page with no match | n/a |
| Problems | Two assets named `KOBI` (both gondolas); `n1` x2, `No Name` x2, `Beginners Ski Area` (carpets and a drag lift, no safe match); `Ski Way` x8 trails (indistinguishable); five trail names appear twice (`Kudebi 1`, `Kudebi 2`, `Goodaura 2`, `Sadzele 2`, `Soliko 1`); `area` is empty so Gudauri and Kobi cannot be separated by the page | Host unreachable | n/a |

## Recommendation

**Primary: A, the resort page `https://mta.ski/en/resorts/gudauri-kobi`.** It is reachable, it is one request for both zones, it has trails (the old page has none, so `pistes` was always empty), a real timestamp and named string statuses with explicit reasons (weather, technical, safety), and it is the page MTA is investing in. The old page cannot even be fetched from here and its open value was never seen.

**Fallback:** none in code. The old page parser is removed (still in git history); nothing about the old page was observed to be better, and it is unreachable. If A breaks, the right fallback is the 404 ("no recent information", the clients already handle it) rather than a second unverified source. Re-check `status.mta.ski` from the real server (Supabase may reach it) in December before retiring it completely.

## What changed in code

- `server/supabase/functions/api/mta_status.ts`: `extractPage` reads the `assets[]` objects and `generatedAt`; `buildStatus(html, trailKeys, now)` builds `{updated, lifts: {<name>: {open, reason?}}, pistes: {<key>: {open}}}`, **the answer format is unchanged** (the contract already allowed `reason` and trail entries).
- Safety rules kept: only `OPEN` is open and only `CLOSED` is closed; every other value (including a wrong case or a new word) is left out and listed in `unknown`; unrecognised structure gives `null`; unmapped names go to `unknown`. New: assets that share a name must agree (the two `KOBI` gondolas, the duplicate trail names), else the name is left out; `Ski Way` never maps.
- `reason` is passed on only when informative (`weather`, `technical`, `safety`, `maintenance`); the planned or routine reasons say nothing.
- `updated` is the page's `generatedAt` (fetch time when missing, unparseable or in the future). Alert on a stale `updated` still applies (OPERATIONS).
- Fixture `tools/fixtures/mta-status-gudauri-kobi-2026-12-12.json` (the 62 asset objects and the page's lift catalogue, 34 KB). The old June fixture stays as a record, no longer used by tests.
- `server/tests/mta_status.test.ts` rewritten (10 tests, pass; run with Node 22 type stripping through a small Deno shim because Deno is not installed here; CI runs them with Deno). The mapping is checked against the page's own catalogue (length within 12 percent of ours).
- `server/README.md`, lift status section updated.

## Needs the architect or Pini (not done)

- Nothing in the contract or database changed. `reason` values (`weather`, `technical`, `safety`, `maintenance`) are new strings in an existing optional field; the client does not read it yet. Add to `server/CONTRACT.md` when wiring (server session).

## Unknown until a real open day

1. What an open lift looks like: whether `effectiveStatus` is exactly `"OPEN"` (the page's text table says so; never seen in data). A `PENDING_CONFIRMATION` morning state probably exists before the operator confirms opening.
2. Whether `lastVerifiedAt` updates during the day (it is 4 to 11 November now) and whether `generatedAt` reflects live data or a cached render (it matched the fetch time).
3. Whether `DISRUPTED` means running with delays or stopped; it is left out either way.
4. Whether Khada has an asset (maybe a `No Name` lift) and which assets `n1`/`No Name` are; which of the two `KOBI` gondolas is which (if they ever disagree, Kobi is hidden).
5. The page is new and may change field names; the parser returns `null` and the clients show "no recent information" when it does.
6. Does the page lag the lift operator? Compare with the lift's real state on the first open day.
7. Whether Supabase edge functions can fetch `mta.ski` and whether it blocks bots (only a plain `curl` was tried here). Test before the cron job.
8. Archive copies of an active day: not reachable from this session (`archive.org` blocked). If someone can open the Wayback Machine for `mta.ski/en/resorts/gudauri-kobi` from an open day, send a copy of the `operationalInventory` object.
