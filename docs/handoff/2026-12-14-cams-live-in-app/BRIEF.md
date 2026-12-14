# Cameras: only cameras with a live stream, watched inside the app (C-Z)

Pini, 14.12.2026 23:20Z: "Do not show the cameras that have no live stream on YouTube, and for those that do, let me watch them directly from the app."
Branch only, the manager merges. Nothing goes to Apple, TestFlight or Google Play from a builder. Opus, medium effort. Time is tight: the store builds wait for this; target a green branch by about 00:30Z.

## Part A: hide the cameras without a live stream (do first, its own commit)

- Today `site/data/services.json` `cams[]` has four cameras; only `soliko` and `kudebi` have `url` (a YouTube watch link, `source` `Vitamin Cafe`). `goodaura` and `vitamin` have none.
- The app shows a camera only if it has a `url` that parses to a YouTube video id (`watch?v=<id>`, `youtu.be/<id>`, `live/<id>`). Everything about a hidden camera disappears: its marker, its lens or row, the counts, the accessibility text. If no camera is left, the cameras chip, the menu tile and the mode do not show at all.
- Data stays as it is (do not edit `services.json`, the `url` rule and the allowlist from the architect's verdict stay; `camsUrl` stays for old app versions). The rule lives in one pure function with a unit test over the real `services.json` (two shown, two hidden) and over synthetic cases (no url, a mta.ski url that is not a video, a malformed id).
- Android: `services/Services.kt`, `redesign/LiveCams.kt`, `ServicesTest`. iPhone: `Services.swift`, `Gudi/Useful/CamsScreen.swift` (and the chip and tile call sites), `ServicesTests`.

## Part B: watch inside the app (second commit; do not merge before the architect's verdict, the manager will say)

Follow the architect's recorded design for in-app YouTube playback, `docs/ARCHITECTURE.md`, row "Run videos play inside both apps" (read that row in full, its points 1 to 4 apply as written), applied to a live stream:

- The camera card keeps its picture and name; its main action plays the stream in the card (or a sheet, whichever fits the existing camera card without a redesign: no new screen design, reuse the card's frame and the app's tokens). The `Vitamin Cafe` source name stays as the caption, and an "open in YouTube" link stays under the player in every state.
- System web view only, no new dependency: Android `WebView`, iPhone `WKWebView`, loading a small packaged HTML page with the iframe `https://www.youtube-nocookie.com/embed/<id>?autoplay=1&playsinline=1&rel=0`, with `https://gudauri-ski-trip.vercel.app` as the base URL so YouTube gets a valid origin and Referer (an embed without one is refused).
- Hardening: the web view is created only when the person taps play and destroyed on close; JavaScript only, no JS bridge, no file access; navigation limited to `youtube-nocookie.com` and its media hosts, any other link opens outside the app; Android third-party cookies off, iPhone a non-persistent data store.
- No new event, no new permission, no new dependency, no policy change. Offline or a refused embed: a short line plus the open link. Reduce Motion, TalkBack and VoiceOver: the play control is a labelled button.
- Strings: reuse existing keys where possible; any new key goes into `i18n/strings.json` in four languages with `python3 tools/build-site-strings.py` and `python3 i18n/check.py` run, and the other platform's builder is told (the same two keys, same names).
- Evidence: a QA shot of the camera card with the player in the emulator or simulator (the CI machines have internet, so the shot shows either the player or YouTube's own refusal message: say honestly which one, never claim it plays if the shot does not show it). Also say plainly that it was not tried on a phone.

## Not in scope

No change to `site/` (the site keeps its link), no data change, no other cameras, no Stage calls, no games, no new events, no new design for the card.

## Reply

At the end send the manager at most ten lines: branch head, the two commit hashes, runs and what the shots show, what is not proven.
