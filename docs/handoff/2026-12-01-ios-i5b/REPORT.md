# iPhone I5b report (place and flight sheets, full trip form, StoreKit fallback)

Branch `claude/ios-i5b`. Gate: manual `shots=trip` run 46563102054 green (app tests, 29 shots), on 611ed72 (the later commits are docs only).

## Built (DEBUG QA routes `trip:place`, `trip:flight`, `trip:form`; the store build is unchanged)
- `Trip/LiveSheets.swift`: `LivePlaceSheet` (airport list, search, any three-letter code), `LiveFlightSheet`, and the form's pieces `LivePickField`, `LiveFlightField`, `LiveButton`, `LiveQuietButton`, `LiveSection`. A date reads weekday small over the date, so it never wraps at any text size.
- `TripFormScreen(live: true)` and `PassEditor(edit:live: true)` choose the new pieces through thin `Form*` wrappers (old look stays for the store build). Day limit, pickers and rules are I5's, unchanged; no pass-price rule touched.
- StoreKit fallback (`Skipass/OfficeButtons.swift`): when the store sheet reports a load failure the sheet closes and the app's App Store web link opens in the system (`SkipassRules.skipassAppStoreURL`). Nothing is logged, measured or sent. The closure is `nonisolated static` and hops to the main actor (boundary row updated).

## Entry views for the shell owner
`TripFormScreen(live: true)`, `PassEditor(edit:live: true)` (its place and flight sheets are live now).

## Seen / not seen
Looked at: place he and ru (large text), flight he, form he, ru and he at AX2. Fixed after the look: the date field wrapped with a stray dot and was cut at AX2; seen fixed on the final run.
Not seen: en/ka night shots in detail, the fallback (the simulator cannot fail a store load), device, VoiceOver, reduce motion. No missing strings.
