# Part 8: safe areas (board IP8)

**Adapts:** the root (TP top pill, "אני", the column, runs button A bar), far card (UX part 7), every page header.

- **Top:** the top pill at y 60 (Android 48), "אני" at y 64 (52), both 12 lower, below the Dynamic Island and the status bar (safe area 59). Page back buttons and titles at 64. The far-from-the-mountain card at 118 (106). The rule: Android y + 12 for everything anchored to the top; on devices with a notch or none, use `safeAreaInsets.top + 1` for the pill and keep the same gaps.
- **Bottom:** the bar's bottom 24 from the screen edge (Android 12), above the home indicator (which sits 8 to 13 from the edge); the column moves with it (its bottom at 96). Floating sheets per part 1. Run card dots at 24.
- **Sides:** 12 as Android; the display corner (55) never clips a control: the bar's ends are 10 from the sides and its radius 32 keeps clear.
- **The island:** nothing of ours under or beside it; the pill starts 64 from the end side ("אני") and ends 12 from the start side.
- **Landscape:** not supported (portrait only, as today: `UISupportedInterfaceOrientations` portrait, `UIRequiresFullScreen`).
