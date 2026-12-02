# Design review: iPhone batch 9 (I10 accessibility and languages)

Reviewer: design reviewer session, 2.12.2026. Read only, no code changed.
Branch `claude/ios-i10` head `ae786be`, run 46798450952 (`shots=i10`).

## Verdict: NO-GO on two string-fit fixes (small); the rest GO

This pass is about strings fitting in four languages, so text that ends in "..." at normal size counts as a blocker here.

## Fixes

- **L1. Top pill lines cut in ru and ka at normal size.** `i10-shell-ka`: "1 საბაგირო გაჩერდა ქარის გ..." and "5 სმ ახალი თოვ..."; `i10-pill-ru-day`: "5 см свежего сн...". The lifts line may wrap to two lines (it does in ru); the weather line must wrap to two lines as well, or use a shorter string from content ("+5 см снега" style). No ellipsis at normal text size.
- **L2. Run card's highlight line cut in ru and ka.** `i10-shelf-ru`: "Самый крутой уча..."; `i10-shelf-ka`: "ყველაზე ციცაბო...". Let it wrap to two lines (the card has room under it) or ask content for a shorter label.

## Checked, fine

- **RTL:** `i10-shell-he`, `i10-shelf-he`, `i10-ridge-he` mirror correctly (pill parts, dock, chips from the right, stats and timeline on the right; the chart's time axis stays left to right, which is right for a clock).
- **ka and ru fit elsewhere:** shelf heads wrap to two lines cleanly (ka), chip row, ridge stats labels, legends and timeline rows in ru and ka.
- **AX3:** `i10-pill-en-ax3`: the pill grows, the Bidara label stays below it, Kobi tag and dock readable. `i10-rundone-ru-ax3`: primary full width, Film and Share stacked full width, nothing cut.
- **Batch 7 nits:** moon by day fixed (now the snow icon with "5 cm of fresh snow"); AX3 pill over a label fixed; AX2 run-done now scrolls.

## Check (not blocking)

- **`i10-shell-ru` is blank** (white screen, mountain not loaded at capture). `i10-pill-ru-day` shows the same screen correctly, so this is shot timing; re-shoot.
- **`i10-rundone-en-ax2`:** the card's head (the saved note and the run name) is hidden behind the pill and "68" is half under it. If this is the card at rest, its head must start below the pill; if it is scrolled, clip the content at the pill's bottom edge instead of drawing it behind the pill.
- **ru all-closed strip head** (batch 7 nit 4): not in this run.
- **AX3 ru pill** "Подъёмники заработают..." is cut; acceptable at AX3, but wrapping would be better.
