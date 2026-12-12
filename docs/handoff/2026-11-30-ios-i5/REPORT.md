# iPhone I5 report (trip, ski pass, season, weather, ticket-office buttons)

Branch `claude/ios-i5`, head `ce4b0d5` plus this report. Gate: manual `shots=trip` run **46527688732** green (app tests, 19 shots); Linux GudiCore and gates green. Looked at the shots of the pass (he day), card, pickers and season sheet on the earlier green run 46524183852; the final run only changed shadows.

## Built (all behind DEBUG `-qaRoute trip:<kind>`; the store build is unchanged)
- `Skipass/LiveSkipassView.swift`: pass on a lanyard, adult/child, tiles 1 to 14, three rows, footnote; rules in `GudiDomain/Skipass/SkipassRules.swift` (+ tests, fixture-backed `Prices`). `Prices` gained `season` and `vat`.
- `Skipass/OfficeButtons.swift`: Apple Maps walking directions; SKIPASS in StoreKit's sheet (board IP7). **No `LSApplicationQueriesSchemes`, `project.yml` untouched, no architect check needed.** Boundary row added to `qa/system-boundaries.md`.
- `Weather/WeatherIcon.swift`: `WeatherIcon(code:gust:night:)` and `WeatherIcon(cond:)`. The shell's `TopPillView` still uses SF symbols: the shell owner swaps them.
- `Season/LiveSeasonSheet.swift`: planned date, trip row, pass row. The wait ring already exists in `TopPillView`.
- `Trip/LiveTripPass.swift`: card with dashed fields, edit chip, stub as its own paper (tear, fall, rise), return card behind with swap. `Trip/LivePickers.swift`: system graphical date sheet and a five-minute wheel (`UIDatePicker`); `PassEditor(edit:live:)` uses the live time sheet.

## Entry views for the shell owner
`LiveSkipassView(prices:trip:today:onBack:)`, `LiveSeasonSheet(open:trip:prices:today:onTrip:onSkipass:)`, `LiveTripPassView(trip:now:onForm:)`, `WeatherIcon`.

## Decisions and gaps
- Day limit 14 (Android's, `Prices.maxDays`); the old screen's 16 stays only in the store build.
- Not done: the place and flight sheets of the pass editor and the full `TripFormScreen` keep the old look; no fallback link when StoreKit cannot load; the pass fit and the swing were not seen moving; no device test; reduce-motion paths and VoiceOver order not run.
- Strings used all exist; nothing missing for content.
