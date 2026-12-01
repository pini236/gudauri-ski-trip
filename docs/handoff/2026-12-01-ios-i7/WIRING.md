# I7 wiring (done 1.12.2026 after I3h merged)

Wired in `ShellView`: menu food tile (`onFood`) and the "+ meetup" pill (`onMeet` -> `.meet(station: nil)`, shown with a group of mine), `shell.food`
(top pill, switch column, Kobi tag, temp tag and dock hidden), `FoodLayer` with the live model forced through `shell.temp = "food"`, `where-am-I` toggled by the layer's button,
QA route `shell:food` (+ `tab`, `half`, `sel=first`), `shell:menu+group=1`. Pins and the compass project again only when the live model's `rev` changes.

Open: painted village picture (the village tab frames its places on the live model); "where am I" sort by distance and framing of me with the nearest places;
the north-up call (the stage has none); the group tile line "n friends - no meetup yet" (the group summary has no member count or next meetup);
device, 30 fps and VoiceOver checks.
