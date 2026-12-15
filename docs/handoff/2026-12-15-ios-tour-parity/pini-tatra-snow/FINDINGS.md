# Android (left, Pini's 1446 code, emulator) vs iPhone (right, run 49483198235, code 8c2dfa4f), 15.12.2026 08:40Z

Seen by the manager, per stop. Facts only; execution is the builder's.

| Stop | Android | iPhone | Verdict |
|---|---|---|---|
| Cover and end | Steep, almost top-down camera. Tatra 3's line already drawn, 5 stars, place names (Bidara, New Gudauri), the rest of the map thin and faint | Oblique front camera, no Tatra 3 line, 3 stars, every run bold, no place names | DIFFERENT |
| 1 Carpet | Carpet beside its lift, tag in Hebrew | Same place, tag in English (`Covered carpet`), card bar dark | place OK, tag fixed on e07ab3c3 |
| 2 T-bars | Both T-bars beside Tatra, tag in Hebrew | Same place, tag in English | place OK, tag fixed on e07ab3c3 |
| 3 Tatra 3 | Line between Tatra 1 and Tatra 2 (the data agrees: 113 to 190 m from each), the rest faint | Line seems to sit in the middle of the mountain among bold runs | BROKEN (P-24) |
| 4 Night | Veil dark, wide amber halo with dots ON the New Goodaura lift (data: the lit line is 30 m mean, 62 m max from that lift) | Thin glow about 90 px straight DOWN from the lift, same shape, parallel | BROKEN: constant vertical offset |
| 5 Snow | Wide pale band on Soliko 1, Kikilo 1, Kikilo 2 | Faint beads on no run | BROKEN (P-24) |
| 6 Kobi 3 | Kobi side view, short straight line near Bidara, as the card shows | Long zigzag, two lines, the real Kobi run tagged `Kobi` (grazing front view) | fixed on e07ab3c3 per builder, unproven |
| All stops | The rest of the map goes thin and faint, the item stands out | Every run stays bold, the item is lost | DIFFERENT |

Reading: the night offset is a constant vertical shift, so the WN layer and the live model draw with different poses (a shelf raise or shift in the live render that `toScreen` does not carry is a hypothesis, unproven). `WN-FRAME nbr OK` measures the layer against itself and cannot catch it.
