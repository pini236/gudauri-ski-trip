# iPhone tour parity, round 2: what is still different from Android (15.12.2026)

Context only; the way is yours. A fresh session: the first parity builder (`session_017QrNw8PiYL79hqGvmcgVmP`) went past 500K tokens. Start from `docs/handoff/2026-12-15-ios-tour-parity/REPORT.md` and `COMPARE.md`.

**State:** `main` `4940e325` carries round 1: the "new this season" layer now draws in the stages' full-screen space (it sat one top safe inset low), the tour runs on the live model, the rest of the map steps back, tags and card bars follow Android. Pini compared the pairs (Android left, iPhone right, `docs/handoff/2026-12-15-ios-tour-parity/pini-tatra-snow/after-fix/`) and the four items he cared about agree with their data neighbours. A TestFlight build of this code was dispatched (run 49514086468).

**What Pini wants:** the iPhone tour looks and behaves like Android's: same place, same framing, same pace. He is rightly strict: do not call a stop "same" by eye; check it against the named real runs and lifts next to it, on both platforms, live model against live model only.

**Known differences left (manager's reading of the pairs):**
1. Cover and end: Android's camera is steep, close to top-down; the iPhone's is oblique.
2. Zoom: carpet closer on iPhone than on Android, Kobi 3 farther (Android `wn pose` log lines against the iPhone `WN-FRAME ... z` readout; check what is comparable first).
3. A `Baby` flag shows on the iPhone map at the cover, T-bars and snow stops and not on Android.
4. Unseen items' stars and lines: Android shows them from the cover, iPhone only when the stop is reached. The canvas (`design/handoff/2026-12-14-new-this-season-tour/README.md`) says nothing either way: do not build a choice, ask the manager.
5. Things you reported built that nobody has looked at yet: the Georgian caption on one line, the pre-season sheet text inside its tiles (he, ka, ru, large text), per-stop time (`WN-PACE`, the CI artifact holds no app log; find a way to read it).
6. QA timing: some default-path shots are taken before the live hand-over ends.

**Limits:** branch only (`claude/ios-tour-parity-2`), the manager merges after a green push run and shots looked at (decision 111); nothing goes to Apple; each code change restarts the Mac queue, so batch changes and prove them in one `shots=wn` run with only the scenes you need. No Swift compiler in the cloud (`ios.yml` is the compiler). Model Opus, effort medium; reply to the manager in 10 lines at most; close the session when done.
