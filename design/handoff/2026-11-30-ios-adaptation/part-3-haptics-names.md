# Part 3: haptics, the long-press name, reduced motion (board IP3)

**Adapts:** `fx/Haptics.kt` calls across `redesign/`, B10 (`2026-11-26-redesign-b10`). iOS today: `Gudi/FX/Fx.swift` (`tick` = light impact, `click` = medium impact).

## Haptics map (the iPhone vocabulary)

| Moment | Android | iPhone |
|---|---|---|
| Ordinary tap on a button, tile, row, pin | `tick(.2….4)` (~130 places) | **none** (iOS convention) |
| Selection changes: shelf chip, strip scrub per run, run-to-run swipe, picture/live switch, all day / one descent | `tick(.3….5)` | `UISelectionFeedbackGenerator().selectionChanged()` |
| A run chosen on the mountain | `tick(.5)` | `UIImpactFeedbackGenerator(style: .light)` |
| Long press: the button's name | `LongPress` | `.impact(.medium)` |
| Shelf opens from the button (past 35%) | tick | `.impact(.soft)`, intensity 0.6 |
| End of the hold to finish | `tick(.8)` | `UINotificationFeedbackGenerator().notificationOccurred(.success)` |
| Run-done card | `tick(.5)` | `.impact(.medium)` |
| Saved to Photos | `click(.5)` | `.notification(.success)` |
| Save failed, wrong invite code | none | `.notification(.error)` |
| Ticket tear: each of 12 holes · the tear · the landing | `tick(.5)` · `click(1)` · `click(.5)` | `.impact(.rigid, 0.6)` each · `.impact(.heavy)` · `.impact(.soft)` |
| Fly over the run: every 100 m · steep part | `tick(.4)` · `click(.6)` | `.impact(.light, 0.5)` · `.impact(.medium, 0.7)` |
| Games | as today | as today (out of scope) |

- Every call goes through the settings switch (`Fx.hapticsOn`). Call `prepare()` when the gesture starts. Reduced motion does not change haptics.
- Add to `Fx.swift`: `select()`, `success()`, `error()`, `impact(_ style:, _ intensity:)`; keep `tick`/`click` for the games.

## The name on a long press (B10, approved spec)

- Same pill as Android: height 32, radius 16, `ink` background, `bg` text 13.5/600, padding 0 12, 10 from the button toward the screen centre; stays while held and 1.5 s after; in 150 ms (scale .92 + fade), out 150 ms; reduced motion: no scale.
- Buttons: both halves of the picture/live switch, "איפה אני", the compass, record, "אני", any later icon-only column button.
- iOS: `onLongPressGesture(minimumDuration: 0.5)` (or `LongPressGesture` simultaneous with the tap) with the pressed disc; **not** `.contextMenu`, not `.help` (tooltips do not exist on iPhone). The button's action does not run. VoiceOver unchanged (the pill is not announced; each button has its `accessibilityLabel`).

## Reduced motion, transparency, contrast

- `accessibilityReduceMotion`: the same fallbacks as Android (cross-fades instead of glides, no ring breath, the pass tear jumps to torn).
- `accessibilityReduceTransparency` or `colorSchemeContrast == .increased`: glass becomes the opaque `paper` surface and `line` darkens (the everyone handoff).
