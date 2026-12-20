# Missing lifts and runs: search report (20.12.2026)

Method: MTA page `mta.ski/en/resorts/gudauri-kobi` read as data (status list of 62 assets and the `cms_reference` catalog: 21 lifts, 36 trails; facts only, no map picture touched), compared with `site/data/runs-and-lifts.json`, a full OSM read of the area (`api.openstreetmap.org`, 20.12), `tools/newruns/watch_osm.py --since 2026-12-13 --traces`, one web search. **No data changed, no geometry drawn, no new real source found.** Model: Sonnet was enough; a line for any new item still needs a real source (a GPS recording or imagery), not a stronger model.

## Lifts (MTA 21; ours 16)

| MTA item (catalog) | We have | Source found | Conf. | Proposed change |
|---|---|---|---|---|
| Gudaura 2360 m, Firni 1992, Kobi 2271, Truso 2837, Soliko 2231, Akhali kudebi 1230, Sadzele 1410, Shino 2352, Pirveli 928 | yes, within 1 to 6% | OSM ways | high | none |
| Akhali gudaura 1300 m (our New Goodaura 1235), Kikilo 1400 (ours 1295) | yes | OSM | high | none (-5%, -8%: OSM line a bit short, check ends) |
| Zuma 317 m, **drag lift** in catalog | `drag_lift` (OSM platter, 298 m) | OSM | high | ours is right; MTA's status list calls it a chairlift (their error) |
| Snou parki drag 800 m, 2550 to 2690 m | old `Snow Park` chair (840 m) | OSM way 158744055 still a chair, last edit 14.2.2026 | medium | the T-bar replaces the chair line (decision 110 approx route exists); do not change until seen |
| Tatra T-bar 600 m (2531 to 2670) | none | none; approx route only (`research/new-runs/approx/`) | low | keep approx |
| Alpina drag 220 m (2252 to 2298) | none | not in OSM; in MTA status list as ALPINA | none | no line; needs GPS or imagery |
| Bombora drag 258 m (2700 to 2800) | none (we have the Bombora beginner area, 310 m) | not in OSM | none | same; likely the lift serving our Bombora area |
| Beibi 100 m (2750 to 2800) | none (our `Baby` area 162 m) | not in OSM | none | same; likely serves `Baby` |
| Carpets 200 m (2720 to 2770), 27 m (2182 to 2190), 60 m (2780 to 2800), 90 m (2750 to 2800) | two OSM carpets, 37 m and 29 m (ways 205547600, 473280434) | OSM | medium for the 27 m and 29/37 m ones | the 27 m carpet at 2182 m is by the village (our 37 m or 29 m one); the 60, 90 and 200 m carpets are on the upper hub and absent from OSM |
| second `KOBI` gondola row | one Kobi gondola | MTA status: two assets with different ids, both "KOBI gondola". Catalog has one Kobi (10). OSM calls the upper gondola "Kobi 2" and Truso "Kobi 1" | medium | most likely a duplicate record in MTA's system (or a second cabin line); no second line exists on the ground per catalog and OSM. Do not add |
| Khada (ours) | drawn | not in catalog; Khada **trail** is still listed OPEN by MTA and catalog has Khada 1 and 2 | medium | keep drawn (Pini 13.12); the trail exists, only the old lift is unconfirmed |

Count check: status 21 = 5 gondolas (Goodaura, Firni, 2x Kobi, Truso) + 8 chairs (incl. Zuma) + 4 drags (Snow Park, Alpina, Bombora, "No Name") + 4 carpets ("n1" x2, "No Name", "Beginners Ski Area"). The unnamed drag is probably the Tatra T-bar; Beibi has no status row.

## Runs (MTA status 41, catalog 36; ours 34)

| Item | Finding | Proposed |
|---|---|---|
| Tatra 3, Kobi 2, Kobi 3, New Goodaura 3 | no OSM way, no trace, nothing edited since 13.12 | keep `missing[]`/approx routes (decision 110) |
| Snou parki 1 and 2 (958, 936 m) | our `Snow Park` 1188 m is one line | probably two runs on one corridor; propose split only with a source |
| Khada 1 and 2, Zuma 1 and 2 (350, 450), Akhali gudaura 1 and 2, Kikilo 1 and 2 | catalog has numbered variants; ours has one per name | naming only, no change |
| Beibi 120, Khalicha 90, 60, 27 m (trails) | beginner strips under the carpets | no line without a source |

## The five questions

1. **Ski Way: 8 entries in MTA, 2 drawn** (our `Shino` 1283 m and unnamed `u1217683225`, 371 m New Goodaura top to Kikilo base). MTA gives no names, positions or lengths for the other six, and the map picture cannot be used. Not locatable now; candidates are the OSM `easy` connectors of 96 to 231 m listed below, but that is a guess.
2. **Our 6 unnamed segments** (proposal, nothing renamed): `u1217683225` = a Ski Way (already typed so); `u1234557981` = New Goodaura 2 (existing note, low confidence); `u1259783829` (171 m, from Snow Park, joins Sadzele 1 and 3) = a connector, plausibly a Ski Way; `u668794712` (231 m, joins Tatra 1, ends at Shino) = Ski Way or the foot of Tatra 1/2; `u1259783838` (107 m) and `u1259783839` (96 m) at Khada/Kikilo = Khada connectors or Ski Ways; `u473280432` (length 0, novice) = the beginner strip by the 29 m carpet, no real line.
3. **Doubled MTA names** (Sadzele 2, Goodaura 2, Kudebi 1 and 2, Soliko 1): the catalog lists them once, with one length, and our OSM data also holds each as several ways (Sadzele 2: two ways 884 and 743 m; Goodaura 2: four; Kudebi 1: four). So they are most likely two parts (upper and lower) in MTA's status system, not two runs. Not provable without their geometry.
4. **Length differences above 10%** (ours horizontal vs catalog; our line may be incomplete): Soliko 2 372 vs 2752 (-86%, historical way, known), Firni 1 692 vs 2079 (-67%), Sportuli 2 1283 vs 2749 (-53%), Kikilo 2 1090 vs 2100 (-48%), Firni 2 1612 vs 2418 (-33%), Kudebi 2 1116 vs 1667 (-33%), Sportuli 1 1914 vs 2692 (-29%), Sadzele 2 1631 vs 2205 (-26%), Kikilo 1 1759 vs 2113 (-17%), Khada 618 vs 688/740 (-10 to -16%), Kobi 2902 vs 3208 (-10%); too long: Kudebi 1 2515 vs 1366 (+84%), Sadzele 3 2519 vs 1500 (+68%), Snow Park 1188 vs 958 (+24%). Caveats: our length sums every OSM piece, MTA counts the marketed run (it may start higher or stop at a junction), so +/- is a pointer, not proof. Lifts: all within 8% (table above). Station heights not checked against the terrain model in this pass (see tomorrow).
5. **New real sources since the opening**: none. OSM has zero edits to pistes, lifts, tracks or notes since 13.12, zero public GPS traces since 13.12, and a web search found no article about the opening-day lines. Both T-bars, Alpina, Bombora, Beibi and the upper carpets are absent from OSM.

## Not found / next
- Geometry for every new run and lift (rule 1 holds).
- Tomorrow: rerun `watch_osm.py --since 2026-12-20 --traces` daily; ask Pini for one GPS recording of Tatra 3 or Kobi 3 and the T-bars (`tools/newruns/gpx_candidate.py` checks it); check catalog station heights vs `terrain.json` for the 12 lifts; look at the Kudebi 1 and Sadzele 3 over-length (probably a wrong merge of parts); Georgian/Russian news and videos from 20 to 22.12.
