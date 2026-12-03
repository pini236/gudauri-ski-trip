# Run iPhone 1.2.0 in the iOS Simulator on Pini's Mac

For a **local** Claude Desktop session on Pini's Mac (not a cloud session: the cloud has no simulator). Pini has no iPhone free for TestFlight and wants to play with the app by hand before submitting it to the App Store.

## Rules
- One-off run. Do NOT edit, commit or push anything, do not touch `docs/` (so the rule about updating `docs/STATUS.md` does not apply: no file in the repo changes), do not sign, do not upload anything to Apple or anywhere else.
- `git pull --ff-only` on `main` first. If the working tree is dirty or not on `main`, use a separate `git worktree` of `origin/main` in a temp folder.
- Reply to Pini in plain, short Hebrew. Commands and file names on their own lines or in code blocks, never inside a Hebrew sentence.

## Steps (they mirror `.github/workflows/ios-release-shot.yml`)
1. `xcodebuild -version` must be Xcode 26.x, and `xcrun simctl list runtimes` must show an iOS 26 runtime with an iPhone simulator (prefer "iPhone 17 Pro"). If Xcode or the runtime is missing or older, stop and tell Pini exactly what is missing (Xcode > Settings > Components). Do not install anything big on your own.
2. `xcodegen` must exist (`brew install xcodegen` if not; CI uses 2.44.1).
3. From the repo root:
   ```
   python3 tools/build-ios-data.py
   python3 tools/build-ios-strings.py app/ios/Gudi/Resources/Data/strings.json app/ios/Gudi/Generated/S.swift
   cd app/ios && xcodegen generate
   mkdir -p Gudi.xcodeproj/project.xcworkspace/xcshareddata/swiftpm
   cp Package.resolved Gudi.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved
   ```
4. Build the **Release** configuration for the simulator (derived data in a temp folder outside the repo; roughly 10 to 20 minutes the first time; read only the tail of the log and the `error:` lines):
   ```
   xcodebuild -project Gudi.xcodeproj -scheme Gudi -configuration Release \
     -destination 'generic/platform=iOS Simulator' -derivedDataPath <temp folder> \
     CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" PROVISIONING_PROFILE_SPECIFIER="" build
   ```
5. Boot the simulator, `open -a Simulator`, `xcrun simctl install <udid> <temp folder>/Build/Products/Release-iphonesimulator/Gudi.app`, then launch `io.github.pini236.skiapp` with `-AppleLanguages "(he)" -AppleLocale he_IL`. The app also has its own language button in its menu.
6. Set the location to Gudauri so "where am I" works: `xcrun simctl location <udid> set 42.4770,44.4830`.
7. Leave the Simulator window open and in front. Tell Pini in Hebrew, at most six lines: the mouse is the finger, hold Option to pinch, change the location from Features > Location, `Shift+Command+H` is the home button, the 3D and the sensors behave differently from a real phone. If any step fails, tell him the error in one or two lines and do not change code to work around it.
