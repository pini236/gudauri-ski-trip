# Part 7: links (board IP7)

**Adapts:** `2026-11-27-redesign-small-items` (P.21 ticket office buttons), DV (share sheet states, `2026-11-27-redesign-day-pages`).

- **Ticket office navigation (pending Pini, question 4):** Apple Maps directly, walking: `https://maps.apple.com/?daddr=42.470828,44.487555&dirflg=w` (Ski Pass Office, OSM, medium certainty; confirm in January). Always installed, no query scheme. Android keeps Google Maps. VoiceOver: `app.sr_office_nav`.
- **SKIPASS app (pending Pini, question 5):** `SKStoreProductViewController` for id `6698866856` presented as a sheet: the system shows "Open" when installed and "Get" when not. No `LSApplicationQueriesSchemes` (the scheme is unknown anyway). Architect check (StoreKit). VoiceOver: `app.skipass_app`.
- **Share sheet:** the system `UIActivityViewController` (as today in `StoryCard.swift`, `MeetScreen.swift`), with the picture and a title; the video when the encoder exists (architect).
- **Saving:** add-only to Photos (`PHPhotoLibrary.requestAuthorization(for: .addOnly)`, `NSPhotoLibraryAddUsageDescription` as `app.perm_photos_add`). States as DV: progress inside the button; saved: the button turns `good` with a check and "נשמר בתמונות" for 4 s, a tap in that time opens Photos (`photos-redirect://`); failed: the DV failed state + `.notification(.error)`. The word on iPhone is "תמונות", never "גלריה" (new string, content).
