# iPhone app hangs in the store version 1.3.2 (Sentry, read 30.12.2026)

Asked by Pini through the data session (his words: pass it to the team manager). Read only: no code changed, nothing built or uploaded.
Source: Sentry org `piniz`, project `gudi-ios`, read by the manager session. Every event is one sample; none has a user id.

## The four hang reports in the project

| Issue | When | Build | Device, system | What the main thread was doing |
|---|---|---|---|---|
| GUDI-IOS-5 | 8.12.2026 | 1.2.1+89 | iPhone16,2, iOS 27.2.1, Cupertino, ethernet, development kernel (looks like Apple's review machine) | inside a SwiftUI render pass, freeing a text layout cache; 2.9 to 3.7 s, app went on |
| GUDI-IOS-8 | 26.12 20:52Z | 1.3.2+103 | iPhone12,1, iOS 26.6.1, Israel, low power mode | idle in the run loop at the moment of capture (not in our code); about 10 s after launch; marked fatal |
| GUDI-IOS-9 | 29.12 13:17Z | 1.3.2+103 | iPhone15,4, iOS 27.3, Georgia, low power mode, battery 25% | inside UIKit's own battery-change handler, waiting for the system power service (`IOPSCopyPowerSourcesByType`, `mach_msg`); 2.7 to 3.5 s, about 6 s after launch, app went on |
| GUDI-IOS-A | 30.12 04:51Z | 1.3.2+103 | iPhone18,3, iOS 27.2.1, Israel, foreground, not low power | inside one SwiftUI render pass started by the root view's `TimelineView` (stack below); marked fatal |

The three 1.3.2 reports are from three different phones (three different `app.device` hashes).

## GUDI-IOS-A, the stack

A main-queue block, then SwiftUI's view graph render, then `TimelineView.UpdateFilter.updateValue`, then our `RootView` closure
(`GudiApp.swift:83`, the `NavigationStack(path:)` line of build 103), then `NavigationStack.init`, then the closure at `:85`
(`.toolbar(.hidden, for: .navigationBar)`), last frame `ToolbarPlacement.navigationBar.getter`. That last frame is a trivial getter,
so the sample shows where the thread was after at least 2 s, not a slow line of ours. Cause NOT found.

Timing, not proof: process start 04:00:02Z, first screen 04:00:03.7Z, hang detected 04:51:07.5Z. The timeline ticks every 60 s from the
first draw, so a tick fell at about 04:51:04, one to three seconds before the hang began. That fits a tick-driven render pass, and it
could also be chance (about one in ten for a random moment). There are no navigation or lifecycle breadcrumbs after 04:00:03, so it is
unknown whether the app stayed in the foreground for the 51 minutes or whether those breadcrumbs are not recorded.

## The code, per minute

`RootView` wraps the whole app (`NavigationStack` and `ShellView`) in `TimelineView(.periodic(from: .now, by: 60))`, so the sky and the
dark mode follow the clock; every tick runs the closure again and hands `ShellView` a new date. The closure itself is light: a lock-guarded
`Strings.lang` set, one dictionary assignment in `Telemetry.set`, a `Ski` struct. No file or network call in it.

## Is it the same in 1.3.3 build 108

- The root structure (`TimelineView`, `NavigationStack`, `ShellView`, the per-minute tick) is unchanged since build 103 (`4917009b`): the only diff in `RootView` is more route cases.
- `ShellView.swift` changed (+106 lines: the recording card, its sheets, a days line), not the tick path.
- The Sentry SDK pin is the same (9.35.0) in both. So the three reports would behave the same in 1.3.3.
- NEW in 1.3.3, not a cause of these three (1.3.2 had no such code): the telemetry events file queue runs on the main actor. Every event
  appends, trims (walks the list) and rewrites the whole queue file atomically, up to 500 events and 256 KB, and a phone with no signal
  keeps the queue full. Not measured (no Swift compiler in the cloud session); a few milliseconds is likely, seconds is not shown by anything.

## GUDI-IOS-9 and the battery

Our code never turns battery monitoring on (no `isBatteryMonitoringEnabled` anywhere in `app/ios`), yet the event carries a battery level,
so something else turns it on; the Sentry SDK is the likely one (NOT verified). Its handler asks the system power service and the main
thread waited about 3 s in low power mode.

## How often

PostHog (project 291066): iPhone store 1.3.2 since 21.12: 1768 opens, 574 cold starts, 233 devices. Three hang reports from three devices
is about 1.3 percent of devices, or one in roughly 190 cold starts. Sentry may miss some, PostHog may miss phones with analytics off.
No link to the cut recordings was looked for beyond the sending session's check (no user id in Sentry).

## Proposal (the manager's, Pini decides)

1. Do not hold 1.3.3 for these. No cause is shown, nothing reproduces, and every candidate fix changes the root view or the telemetry just before the trip.
2. Watch: a second event in the same place (`closure in RootView.body.getter`) would make the tick the main suspect; then the architect reviews moving the tick so it redraws only the sky, not the navigation stack.
3. Next iPhone version, cheap: write the telemetry queue file off the main thread, after the architect's look; measure it first on a Mac run.
4. Optional: check in the Sentry docs or source whether the SDK turns on battery monitoring and whether an option switches it off.
