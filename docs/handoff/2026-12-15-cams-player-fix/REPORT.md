# Report: the in-app live camera player (15.12.2026)

Builder: `session_017QrNwADvV54x8vDqspEf2U` (Opus). Branch `claude/cams-player-fix` (not merged, nothing to a store or TestFlight).

## The cause (Android, proven on the emulator)

The web view's page was about 32 px tall. `AndroidView` gave the `WebView` no layout params, so it was on `WRAP_CONTENT`, and a
WebView on `WRAP_CONTENT` sizes its page to the content: the page's `height:100%`, and with it the YouTube frame, collapsed to a
thin strip. YouTube never starts a player that small: the player reported ready and state `-1` (unstarted), and no video host
(`googlevideo.com`, `ytimg.com`) was ever reached. On the screen it is a black box, which is what the old CI shot showed and
most likely what Pini saw.

Evidence: emulator run 49472257976 (`redesign3`, QA log lines `redesign cams ...`): our failure panel, drawn by the page, came
out as a 32 px strip at the top of the 196 dp player (shot `redesign-svc-cams-play-12s`).

The fix: `layoutParams = MATCH_PARENT` on the web view (`redesign/LiveCams.kt`). Run 49477733337 on the fix: the page fills the
frame and YouTube draws its own screen in it.

## Hypotheses tested and ruled out (same run, one variant each, removed after)

- The streams: both ids are live and unchanged (the channel's streams tab, 15.12 about 05:30Z); oEmbed answers. No data fix.
- Third-party cookies off: with them on, the same 32 px page and state `-1`.
- The `youtube-nocookie.com` host or our navigation rule: with `www.youtube.com`, the same; no navigation was blocked
  (only the page's own `favicon.ico` 404; no `nav out` line).
- The rounded clip on the player: without it, the same.
- Referer or origin (error 153): YouTube answered `ready` and sent its state messages to our origin; no error code came.
- Autoplay or gesture rules: not testable while the page was 32 px; after the fix see below.

## What CI can and cannot show

- **Android emulator, after the fix:** YouTube fills the frame with its own screen: run 49477733337 `התוכן הזה לא זמין`
  (content not available), the final run 49484250525 `צריך להיכנס כדי לאמת שלא מדובר בבוט` (the iPhone's bot check, in
  Hebrew). No error code is sent and the state stays `-1`; 8 s after the frame loads our panel covers it (shot
  `redesign-svc-cams-play-12s`).
- **iPhone simulator** (`ios.yml shots=svc`, run 49472269051): the page fills the frame; YouTube shows "Sign in to confirm
  you're not a bot". The iPhone never had the sizing bug.
- Both YouTube screens are what YouTube answers a GitHub datacenter IP. So CI proves: the page loads, YouTube's player loads
  and talks to the page, the panel appears. It does **not** prove playback. Only Pini's phone can show real playback, sound,
  and the fullscreen button. If YouTube refuses there too, he now sees the line and the button, not a black box.

## Failing visibly (both apps)

The page reads the player's state with YouTube's iframe messages (`enablejsapi=1`, `origin` = the site; a `message` listener in
the page, no bridge to the app). On `onError` (any code), or when nothing is playing, buffering or paused 8 s after the frame
loads (20 s cap if the frame never loads), the page covers the player with `app.cam_play_failed` (new key, four languages:
`השידור לא נפתח כאן`) and a big `app.cam_open_youtube` link, opened outside by the navigation rule. If the stream then starts,
the panel goes away. The 8 s count starts at the frame's load because a cold web view took 10 s to load it on the emulator.

Architect conditions kept: view created on tap and destroyed on close or background, JavaScript only, no bridge, no file access,
id strictly parsed, open in YouTube under the player, no new permission, library, event or data.

## Logging

QA only (`Qa.log`, a no-op in release builds): the page's readings (`redesign cams yt state|error|panel ...`), console lines,
`onReceivedError`, `onReceivedHttpError`, navigations sent outside. Removed: the per-host request log and the three variants.
`qa/run.sh`: a 12 s shot of the player, and the WebView's own `Renderer process ... crash detected (code -1)` line on close is
filtered from `errors.txt` (it made `redesign3` red since C-Z); a real renderer crash still fails the step through
`onRenderProcessGone`.

## Checks

- Android: `CamPlayerPageTest` (embed URL, panel link, escaping, QA flag); `android` green on `580712c`, `dbdd56a`, `5def9c7`;
  `android-qa redesign3` green on `5def9c7` (run 49484250525, release build, no errors). Run 49477733337 was cancelled at the
  40 min cap after the emulator's "device away" retries in the people steps (not the cameras).
- iPhone: `iOS` push green on `580712c` and `dbdd56a` (the second after one re-run: the XcodeGen download step failed first);
  `ios.yml shots=svc` run 49472269051 green. The iPhone shot is taken 6 s after launch, so it shows YouTube's bot check, not
  our panel (8 s); the panel on iPhone is not seen in a shot.
- Not on a phone or a device.
