# Addendum: Georgian and Russian sources on the new Gudauri runs (13.12.2026)

Pini asked (13.12.2026) to search Georgian and Russian sites for information on the new runs. The manager searched in Russian, Georgian and English and read the articles in full after Pini allowed the hosts (`www.bpn.ge`, `commersant.ge`, `sputnik-georgia.com`, `sputnik-georgia.ru`, `paperpaper.io`, `polis812.ru`, `vestikavkaza.ru`, `www.apsny.ge`, `www.newsgeorgia.ge`, `bm.ge`, `webcams.snownews.info`, `gudauri.com`, `www.gudauriski.ge`; `bm.ge` still answered 403).

## Result: no source says where the new runs are

Every article repeats one announcement (Georgian government decree of 26.07.2026, the Prime Minister on 5 to 6.08.2026, MTA news 18.9 and 9.12.2026):

- two new runs, about 6 km together; names **Tatra 3** and **Kobi 3** appear in MTA news and in the press (paperpaper.io 8.10.2026, polis812.ru, newsgeorgia.ge, apsny.ge);
- the total of marked runs becomes 86 km;
- Khada (600 m) and Snow Park (815 m) chairlifts dismantled by 15.12.2026; two T-bars (1.4 km; the decree says 1.6 km) and a 200 m covered carpet for beginners (Doppelmayr Garaventa builds; the works cost 30 million GEL, about 9.3 million from MTA and 20.7 million from the state);
- snowmaking on 7.5 km of Soliko and Kikilo; night lighting on the New Goodaura ("Gudaura") run;
- MTA is building a new website with interactive maps, live cameras, and an app with a digital pass for next season (commersant.ge); the beginners' area is the aim (35 to 40 percent of visitors are beginners).

**No article gives a start, an end, a map or a description of either run.** `gudauri.com` ("What's new 2026/27", updated 26.9.2026) says in its own words that the operator has not published their names or exact location and that it will add them to its piste map when confirmed. Its new panoramic piste maps (Gudauri side and Kobi side, 2026) show Khada and Snow Park as runs and have no Tatra 3 or Kobi 3; they are built from OpenStreetMap ("Lift and run positions © OpenStreetMap contributors"), so they are not an independent source. The maps are © gudauri.com (publishing only whole, with logo and link); nothing was stored in the repo or traced (accuracy rule 2).

## New facts worth checking (single source: gudauri.com, not the operator)

- **Snow Park is already a drag lift**: "SNOW PARK, drag lift (it replaced the three-seat chairlift), 2720 to 2850 m, 620 m" in a lift table the portal says follows the operator's table, checked November 2026. MTA's live inventory also lists `SNOW PARK` as a drag lift. **The Khada chairlift "is no longer on the operator's lift list".** This supports the removal of both chairlifts from our map; Pini decided (13.12.2026) to remove them only when certain.
- **Sadzele chairlift (to 3258 m) "has not operated for several seasons and is not expected to reopen soon".** Our site and apps show Sadzele as a normal lift. Not checked against MTA (its live inventory lists a SADZELE lift, planned closed). Verify before the opening and decide what the apps say.
- Beginners: a 150 m "juvenile magic carpet" in New Gudauri (the 200 m covered carpet is a separate new one).
- Night skiing in recent seasons: Fridays and Saturdays 20:00 to 22:00 on the lit run under Pirveli; the 2026/27 schedule is not published.
- Kvesheti to Kobi road and tunnels still under construction (portal: first sections due in 2026).

## Ways forward that exist

1. A GPS recording after the opening on 20.12 (Tatra 3 and Kobi 3 are the first targets).
2. Open satellite imagery (the geometry builder is on it; open alpine slopes may show nothing).
3. **Ask the operator directly.** Public contact on `mta.ski`: `info@mta.ski`, telephone `+995 597 772 219`. Pini (or a person he chooses) can ask for the names and locations of the new runs and lifts, or the 2026/27 piste map data. No session writes to MTA.

## MTA map export sent by Pini (13.12.2026, evening)

Pini sent `mta-gudauri-kobi-a4.pdf`, a PDF the MTA map page generated on 13.12.2026 23:46 (status updated 11.11.2026), 7 pages: page 1 the panoramic picture with icons, pages 2 to 7 a list of "Selected map objects (111)" with name and status. The file is MTA's protected illustration (accuracy rule 2) and is **not stored in the repo**; only names, colours and what the list says were read.

- The list holds the new objects as map objects: trails `Tatra 3`, `Kobi 2`, `Kobi 3`, `New Goodaura 3`; lifts include `SNOW PARK`, `SADZELE`, `BOMBORA`, four `Beginners Ski Area`, two `No Name`, two `n1`, `TRUSO`; there is **no Khada lift** (a `Khada` trail only). Every status is `Closed` (4.11.2026, `TRUSO` 11.11.2026).
- The legend now includes `Kids Park`, `Artificial Snowmaking` and `Night Skiing` layers; the picture shows two yellow highlighted corridors (probably night skiing; the legend of page 1 does not name them).
- The picture is one JPEG (3499 x 2625) with icons over it; no run names are printed on it and no vector geometry is in the file. So it does not say where Tatra 3 or Kobi 3 run and gives nothing we may trace.
- The export has a "selected features" mechanism (the object ids are in the file's metadata). An export with **only one trail selected** (Tatra 3, then Kobi 3) would highlight where it starts and ends on the picture; reading start and end is allowed by rule 2 and would help aim a GPS search. It gives no geometry.

## Second MTA export sent by Pini (14.12.2026 00:30 Israel time, "I found something")

`11482920-mta-gudauri-kobi-a4_1.pdf`, again MTA's own export, **not stored in the repo**. Generated with a filter: 41 selected objects, only the intermediate (blue) trails plus the snowmaking, night skiing, dangerous area and 112 icons. It confirms the export filters by layer and by selection.

- Objects listed include `Tatra 1/2/3`, `Kobi`, `Kobi 2`, `Kobi 3`, `New Goodaura 1/2/3`, `Soliko`, `Sportuli`, `Firni`, `Goodaura`, `Kikilo` and a `Khada` trail, all `Closed`.
- Picture: the blue network is drawn as thick lines on an unlabeled panoramic raster, about a dozen snowmaking icons near the middle and lower slopes, **one** yellow night corridor along the New Goodaura side next to the village, two 112 points, a few green blobs not in the legend. No run is named on the picture and no coordinates exist in the file, so it gives no geometry (accuracy rule 2) and nothing to trace.
- Useful for us only as a reading aid: which blue trails exist in the 2026/27 inventory and where the night corridor is. Next ask: an export with only `Tatra 3` selected, then only `Kobi 3`, to read where each starts and ends.
