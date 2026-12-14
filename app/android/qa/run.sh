#!/usr/bin/env bash
# The emulator run (app/android/qa/README.md). Installs the debug build, drives it through the screens with
# "qa." extras (app/.../qa/Qa.kt) and adb input, and keeps screenshots, logs and numbers in $OUT.
# Runs inside reactivecircus/android-emulator-runner on GitHub, from the repo root.
set -uo pipefail

OUT=${OUT:-qa-out}
SCENARIO=${SCENARIO:-all}
# the old home's record sign, in either wording (app.rec_sign became "הקלטת גלישה" on 25.11.2026)
REC_SIGN="~^(מקליטים|הקלטת גלישה)$"
# Reject typos before touching the device. An unknown part used to run the entire suite.
[[ "$SCENARIO" != *$'\n'* && "$SCENARIO" != *$'\r'* ]] || { echo "QA scenario must be a single line" >&2; exit 2; }
ALL_SCENARIOS=(core map descent games school snowball home group meet status run locate weather lang phone store bigtext redesign redesign2 redesign3 redesign4 redesign5)
if [[ "$SCENARIO" == all ]]; then
  SCENARIOS=("${ALL_SCENARIOS[@]}")
else
  case "$SCENARIO" in ,*|*,|*,,*) echo "Empty QA scenario" >&2; exit 2 ;; esac
  IFS=, read -r -a SCENARIOS <<< "$SCENARIO"
  declare -A selected=()
  for i in "${!SCENARIOS[@]}"; do
    part=${SCENARIOS[$i]}
    part="${part#"${part%%[![:space:]]*}"}"
    part="${part%"${part##*[![:space:]]}"}"
    case "$part" in
      core|map|descent|games|school|snowball|home|group|meet|status|run|locate|weather|lang|phone|store|bigtext|dayrecvideo|kobi|gamesreview|redesign|redesign2|redesign3|redesign4|redesign5|storesmoke) ;;
      *) echo "Unknown or empty QA scenario: '$part'" >&2; exit 2 ;;
    esac
    [[ -z "${selected[$part]+present}" ]] || { echo "Duplicate QA scenario: '$part'" >&2; exit 2; }
    selected[$part]=1
    SCENARIOS[$i]=$part
  done
fi
PKG=io.github.pini236.skiapp.test
ACT=$PKG/io.github.pini236.skiapp.MainActivity
APK=app/android/app/build/outputs/apk/preview/debug/app-preview-debug.apk
RELEASE_APK=app/android/app/build/outputs/apk/preview/release/app-preview-release.apk
# the STORE flavor's release build (package without ".test"): only the manual part storesmoke installs it
STORE_PKG=io.github.pini236.skiapp
STORE_APK=app/android/app/build/outputs/apk/store/release/app-store-release.apk
mkdir -p "$OUT/shots"
FAILS=0
n=0
START_SECONDS=$SECONDS
printf 'step\tseconds\texit_status\tnew_failures\n' > "$OUT/timings.tsv"

note() { echo "$*" | tee -a "$OUT/summary.txt"; }
fail() { FAILS=$((FAILS + 1)); note "FAIL: $*"; }
finish() {
  local result=$?
  trap - EXIT
  [[ -z "${LOGCAT:-}" ]] || kill "$LOGCAT" 2> /dev/null || true
  printf 'total\t%s\t%s\t%s\n' "$((SECONDS - START_SECONDS))" "$result" "$FAILS" >> "$OUT/timings.tsv"
  if [[ -s "$OUT/a11y.txt" ]]; then
    sort -u "$OUT/a11y.txt" -o "$OUT/a11y.txt"
    note "a11y: $(grep -c '^small' "$OUT/a11y.txt") touch targets under 44 dp, $(grep -c '^unlabeled' "$OUT/a11y.txt") tappable without words (a11y.txt)"
    head -n 80 "$OUT/a11y.txt" | while IFS= read -r line; do echo "A11Y $line"; done
  fi
  note "total: $((SECONDS - START_SECONDS))s · exit: $result"
  exit "$result"
}
trap finish EXIT
timed() { # timed <step name> <command...>: record failures without hiding the command's result
  local step=$1 started=$SECONDS before=$FAILS result
  shift
  "$@"; result=$?
  if [[ "$result" -ne 0 && "$FAILS" -eq "$before" ]]; then fail "$step exited $result"; fi
  printf '%s\t%s\t%s\t%s\n' "$step" "$((SECONDS - started))" "$result" "$((FAILS - before))" >> "$OUT/timings.tsv"
  note "timing: $step · $((SECONDS - started))s · exit: $result · failures: $((FAILS - before))"
  return "$result"
}

shot() { # shot <name>: a numbered screenshot, and the screen's accessibility findings (qa-out/a11y.txt)
  n=$((n + 1))
  local f; f=$(printf "%s/shots/%02d-%s.png" "$OUT" "$n" "$1")
  adb exec-out screencap -p > "$f" || fail "screenshot $1"
  audit "$1"
  sheet_bottom "$1"
}
# a sheet reaches the screen's bottom (the boards; Pini, 25.11.2026: "the card is cut at the bottom"): on the screens
# that end in a sheet, the two bottom corners and a point 200 px above them are the one flat colour of the sheet. A card
# that floats shows the mountain or a strip under it. The raw frame, so no image library is needed
sheet_bottom() {
  case "$1" in
    redesign-lift-panel|redesign-meet-where|redesign-meet-set|redesign-meet-set-night|redesign-trip-calendar|redesign-group-*|\
    redesign-invite|redesign-member-menu|redesign-signin|redesign-gate|redesign-language|redesign-now-weather|redesign-now-lifts|redesign-join|redesign-reclaim) ;;
    *) return 0 ;;
  esac
  local raw="$OUT/.frame.raw"
  adb exec-out screencap > "$raw" 2>/dev/null || return 0
  local why; why=$(python3 - "$raw" <<'PY'
import struct, sys
b = open(sys.argv[1], "rb").read()
w, h = struct.unpack("<II", b[:8])
head = len(b) - w * h * 4
if head < 12 or head > 16: sys.exit(0)
def px(x, y):
    o = head + (y * w + x) * 4
    return b[o:o + 3]
# at the very sides (6 px in): a floating card has margins, a button inside the sheet does not reach there
pts = [(6, h - 12), (w - 7, h - 12), (6, h - 200), (w - 7, h - 200)]
c = [px(x, y) for x, y in pts]
far = max(max(abs(a - b0) for a, b0 in zip(c[0], q)) for q in c[1:])
if far > 18: print(f"bottom corners {list(c[0])} {list(c[1])}, 200 px up {list(c[2])} {list(c[3])}")
PY
)
  [ -z "$why" ] || fail "redesign: the sheet does not reach the bottom on $1 ($why)"
}
audit() { # audit <screen>: touch targets under 44 dp and tappable things with no words (report only, qa/a11y.py)
  [[ -z "${QA_NO_A11Y:-}" ]] || return 0
  [[ "$1" != *-sure ]] || return 0 # "tap again to delete" lasts a few seconds, and the next step taps it
  [[ -n "${DPI:-}" ]] || DPI=$(adb shell wm density 2> /dev/null | grep -o '[0-9]*$' | tail -n 1)
  adb shell rm -f /sdcard/a11y.xml
  timeout 15 adb shell uiautomator dump /sdcard/a11y.xml 2>&1 | grep -q "dumped to" || return 0
  adb pull /sdcard/a11y.xml "$OUT/a11y.xml" > /dev/null 2>&1 || return 0
  python3 "$(dirname "${BASH_SOURCE[0]}")/a11y.py" "$OUT/a11y.xml" "${DPI:-420}" "$SCENARIO:$1" >> "$OUT/a11y.txt" 2> /dev/null || true
}
burst() { # burst <name> <count> <gap seconds>: frames of an animation
  for i in $(seq 1 "$2"); do shot "$1-$i"; sleep "$3"; done
}

# the app's own log lines (tag SkiQa) stream into a file; each step waits for its line after a mark
adb logcat -c
: > "$OUT/logcat.txt"
logcat_on() { # stream the log into the file; after a break (adb drops it now and then), go on from its last line
  # the last real line's time (not adb's own "- waiting for device -"), so nothing is read twice
  local since; since=$(tac "$OUT/logcat.txt" 2> /dev/null | grep -m1 -E '^[0-9]{2}-[0-9]{2} [0-9:.]{12}' | cut -c1-18)
  if [[ "$since" =~ ^[0-9]{2}-[0-9]{2}\ [0-9:.]{12}$ ]]; then adb logcat -v time -T "$since" >> "$OUT/logcat.txt" 2>&1 &
  else adb logcat -v time >> "$OUT/logcat.txt" 2>&1 &
  fi
  LOGCAT=$!
}
logcat_on
MARK=0
# the stream is dead, or stuck on "waiting for device" while adb has the device back (run 380: after the one-minute
# video the log stopped and every later step missed its line): start it again
logcat_ok() {
  if ! kill -0 "$LOGCAT" 2> /dev/null; then note "log stream broke: started again"; logcat_on; return; fi
  if [ "$(tail -n 1 "$OUT/logcat.txt" | tr -d '\r')" = "- waiting for device -" ] && [ "$(adb get-state 2> /dev/null | tr -d '\r')" = device ]; then
    kill "$LOGCAT" 2> /dev/null; wait "$LOGCAT" 2> /dev/null; note "log stream stuck: started again"; logcat_on
  fi
}
mark() { MARK=$(wc -l < "$OUT/logcat.txt"); }
waitlog() { # waitlog <text> [seconds]
  local deadline=$((SECONDS + ${2:-60}))
  while (( SECONDS < deadline )); do
    logcat_ok
    # grep reads to the end (no -q): with pipefail, an early exit would kill tail and fail the check
    tail -n +"$((MARK + 1))" "$OUT/logcat.txt" | grep "SkiQa.*$1" > /dev/null && return 0
    sleep 0.5
  done
  fail "no '$1' in the log after ${2:-60}s"; return 1
}
logline() { grep "SkiQa.*$1" "$OUT/logcat.txt" | tail -1 | tr -d '\r' | sed 's/[[:space:]]*$//'; } # the last log line with <text>
seen() { # seen <text> [seconds]: as waitlog, but a miss is no failure (the caller tries again)
  local deadline=$((SECONDS + ${2:-30}))
  while (( SECONDS < deadline )); do
    logcat_ok
    tail -n +"$((MARK + 1))" "$OUT/logcat.txt" | grep "SkiQa.*$1" > /dev/null && return 0
    sleep 0.5
  done
  return 1
}
qa() { # qa <extras...>: one string for the device shell, values with spaces in single quotes
  mark
  # adb drops the device for a few seconds now and then (the command is lost and the app never gets it): wait for it
  # and send the command again, up to three times; any other answer from the app is not retried
  local k out
  for k in 1 2 3; do
    out=$(adb shell "am start -W --activity-single-top -n $ACT $*" 2>&1 > /dev/null)
    echo "$out" | grep -qE "device offline|not found|no devices|closed" || return 0
    note "qa: the device was away, sending again ($k)"; timeout 90 adb wait-for-device; sleep 3
  done
}
tap() { adb shell input tap "$1" "$2"; }
hold() { adb shell input swipe "$1" "$2" "$1" "$2" "$3"; } # hold <x> <y> <ms>
drag() { adb shell input swipe "$1" "$2" "$3" "$4" "$5"; } # drag <x1> <y1> <x2> <y2> <ms>
# a page is scrolled near its edge (x 7%, past the system back gesture), where nothing is tappable: a drag over a sign or a link can land as a tap
# while the page is not yet scrollable (main runs 88 to 102: the games sign, a link in "what's ahead")

read -r W H < <(adb shell wm size | sed -n 's/.*: \([0-9]*\)x\([0-9]*\).*/\1 \2/p' | tail -1)
DENSITY=$(adb shell wm density | sed -n 's/.*: \([0-9]*\).*/\1/p' | tail -1)
dp() { echo $(( $1 * DENSITY / 160 )); }
note "device: $(adb shell getprop ro.product.model | tr -d '\r') · Android $(adb shell getprop ro.build.version.release | tr -d '\r') · ${W}x${H} · ${DENSITY}dpi"
note "gpu: $(adb shell dumpsys SurfaceFlinger | grep -m1 'GLES:' | tr -d '\r')"
# no "isn't responding" dialogs from the system's own apps on the slow emulator (unblock() handles any that still show)
adb shell settings put global hide_error_dialogs 1 > /dev/null 2>&1 || true

timed install-debug adb install -r -g "$APK" > /dev/null || exit 1
# the test build carries all four languages (tools/build-app-strings.py); the run, and the store screenshots, are in
# Hebrew, the app's own language setting, whatever the emulator's language is
adb shell cmd locale set-app-locales "$PKG" --locales he > /dev/null 2>&1 || note "could not set the app's language"

# ---- the map ----
map() {
  # from a cold start, whatever ran before (a running app drops a plain start's extras)
  adb shell am force-stop "$PKG"; sleep 1
  mark
  adb shell "am start -W -n $ACT --es qa.tab map --es qa.time 2027-01-12T11:00" | tee -a "$OUT/summary.txt"
  waitlog "scene ready" 120 && waitlog "shadow ready" 120
  sleep 2; shot map-overview-11h
  grep "SkiQa.*shadow ready" "$OUT/logcat.txt" | tail -1 | sed 's/.*SkiQa[^:]*: /startup: /' | tee -a "$OUT/summary.txt"

  # gestures: the app plays them as real touches (the emulator's input has one finger) and logs the camera
  RESET="--es qa.cam '600,-500,11000,20,36'"
  for g in pan pinch-out pinch-in turn tilt-up tilt-down double-tap two-tap; do
    qa "$RESET"; sleep 1
    qa "--es qa.gesture $g"
    waitlog "gesture $g done" 15 && grep "SkiQa.*gesture $g done" "$OUT/logcat.txt" | tail -1 | sed 's/.*SkiQa[^:]*: //' | tee -a "$OUT/summary.txt"
    sleep 0.5; shot "map-gesture-$g"
  done
  qa "$RESET"; sleep 1.5; shot map-camera-reset

  # runs: the reveal, the landing on the whole run and the sign
  for run in "Tatra 2" "Kudebi 1" "Sadzele 2" "Goodaura 1" "Snow Park"; do
    local slug=${run// /-}
    qa "--es qa.run '$run'"
    if waitlog "selected $run" 30; then
      burst "run-$slug" 3 0.45
      sleep 1.5; shot "run-$slug-settled"
    fi
  done
  # the system closes the app in the background: it must come back to the same run (nav/Nav.kt)
  # (am kill does not close it on Android 15; the debug app's own user can kill its process, as the system does)
  # the system closes an app only after it saved its state: wait for that before the kill (a slow emulator may not
  # have stopped the app yet two seconds after Home)
  mark; adb shell input keyevent KEYCODE_HOME
  waitlog "state saved" 30; sleep 1
  local pid; pid=$(adb shell pidof "$PKG" | tr -d '\r')
  [ -n "$pid" ] && adb shell run-as "$PKG" kill -9 "$pid"; sleep 1
  if adb shell pidof "$PKG" > /dev/null; then fail "the app was not closed in the background"; fi
  mark; adb shell "am start -W -n $ACT" > /dev/null
  waitlog "scene ready" 120 && waitlog "restored run Snow Park" 60 && note "restored after the system closed it: Snow Park"
  sleep 1.5; shot map-restored
  qa "--es qa.run none"; waitlog "selected none" 10; sleep 1.5; shot map-cleared

  # the fly-down: the skier's dot and the bar along the way, then the stop
  qa "--es qa.run 'Tatra 2' --ez qa.fly true"
  waitlog "fly started" 30 && burst fly-tatra-2 6 3
  qa "--es qa.run none"; sleep 1

  # the light through a day in January: dawn, noon, the low afternoon sun, sunset, night with the moon
  for t in 09:30/sun 12:30/- 16:30/sun 17:10/- 20:00/- 21:00/moon; do
    local at=${t%/*} face=${t#*/} extra=""
    [ "$face" != "-" ] && extra="--es qa.face $face"
    qa "--es qa.time 2027-01-12T$at $RESET $extra"
    waitlog "shadow ready" 120; sleep 1.5; shot "map-light-${at/:/}${extra:+-$face}"
  done
  qa "--es qa.time 2027-01-12T12:30 $RESET"; waitlog "shadow ready" 120

  # the map from above (A-30): the whole main side, a chosen run in slope colours over its ground, the Kobi side, the
  # whole map again; then back to 3D, and the compass turns it to look north
  mark; qa "--es qa.mapview 2d"; waitlog "map view 2d" 10; waitlog "overview fit" 60; sleep 2.5; shot top-all
  mark; qa "--es qa.run 'Tatra 2'"; waitlog "overview frame Tatra 2" 20; sleep 3; shot top-run
  qa "--es qa.run none"; waitlog "selected none" 10; sleep 1
  mark; tapText "צד Kobi" && waitlog "overview kobi" 10 && { sleep 1.5; shot top-kobi; }
  tapText "הצג הכל" && { sleep 1.5; shot top-fit; }
  mark; tapText "תלת-ממד" && waitlog "map view 3d" 10
  qa "$RESET"; sleep 1; mark; tapText "סיבוב חזרה למבט מדרום" && waitlog "map north" 5 && { sleep 1.5; shot map-north; }
}

scrollDown() { drag $((W * 7 / 100)) $((H * 80 / 100)) $((W * 7 / 100)) $((H * 30 / 100)) 400; sleep .8; }
# ---- the descent (13.6, the site's game): the coats and the runs, the count, jumps and a flip, the bottom, the result ----
descent() {
  # the menu waits for the runs' profiles, seconds after the screen on a cold start (not a fixed wait)
  qa "--es qa.group member --es qa.trip none --es qa.tab descent"; waitlog "descent menu" 40; sleep 1; shot descent-menu
  [ -n "$(where "המעיל שלך")" ] || fail "no coat picker in the descent's menu"
  [ -n "$(where "Tatra 2")" ] || fail "no runs in the descent's menu"
  scrollDown; shot descent-menu-bottom
  mark; qa "--es qa.descent go"; sleep 1.2; shot descent-count
  waitlog "descent start" 3
  sleep 3; shot descent-start
  for i in 1 2 3; do hold $((W / 2)) $((H / 2)) 700; sleep 0.6; shot "descent-jump-$i"; done
  hold $((W / 2)) $((H / 2)) 300; sleep 0.15; hold $((W / 2)) $((H / 2)) 1600; shot descent-flip
  sleep 6; shot descent-later
  # straight to the bottom: the lift, the result, the copy for the group. The count is from the game's start (the mark above),
  # not from here: on a slow emulator the shots above take so long that the avalanche may catch the skier first ("descent
  # done ... caught", 14.11.2026, run 263), and then the run is over already: the shortcut would only revive it
  if tail -n +"$((MARK + 1))" "$OUT/logcat.txt" | grep "SkiQa.*descent done" > /dev/null; then
    note "the run ended by itself before the shortcut to the bottom (a slow emulator)"; sleep 1; shot descent-end
  else
    qa "--es qa.descent bottom"; sleep 4.5; shot descent-end
  fi
  waitlog "descent done" 6
  [ -n "$(where "עוד ירידה")" ] || fail "no 'another run' after the descent"
  tapText "העתקת התוצאה לקבוצה" && { sleep .8; shot descent-copied; waitlog "descent copied" 3; }
  adb shell input keyevent KEYCODE_BACK; sleep 1
  [ -n "$(where "המעיל שלך")" ] || fail "back from the result is not the descent's menu"
  adb shell input keyevent KEYCODE_BACK; sleep 1.5
  [ -n "$(where "הירידה של החבר׳ה")" ] || fail "back from the descent is not the games page"
  # left to right: the run's sign and the time swap sides, the crew stays on the right
  adb shell cmd locale set-app-locales "$PKG" --locales en > /dev/null 2>&1; sleep 3
  qa "--es qa.tab descent"; waitlog "descent menu" 40; sleep 1; shot descent-menu-en
  qa "--es qa.descent go"; sleep 6; shot descent-en
  adb shell cmd locale set-app-locales "$PKG" --locales he > /dev/null 2>&1; sleep 3
  qa "--es qa.tab home"; sleep 1
}

# ---- the games page (13.6, the site's #games, GP2) and the merging game ----
games() {
  # in a group on the pretend server, so a new best goes to the group's table
  local cold=""
  adb shell pidof "$PKG" > /dev/null || cold=1
  qa "--es qa.group member --es qa.tab home --es qa.trip none"
  waitlog "trip none" 20 || return 1
  # As on home's cold start: a drag before the background scene is ready can tap the meeting sign instead.
  # A running app already completed startup in the previous scenario; it will not emit this line again.
  if [ -n "$cold" ]; then waitlog "shadow ready" 90 || return 1; fi
  sleep 1
  # the UX pass: the games page is the menu's "משחקים" tile (the home page and its signs are gone); the hook opens the same route
  qa "--es qa.tab games"; sleep 2
  if [ -n "$(where '~משחקים')" ]; then shot games-page; else fail "no games page"; shot games-missing; fi
  tapText "איחוד כדורי שלג" && { sleep 2; shot merge-start; }
  # a swipe anywhere moves the board: a few, then undo
  mark; local d; for d in L U R D L D; do
    case $d in L) drag $((W * 75 / 100)) $((H / 2)) $((W * 25 / 100)) $((H / 2)) 150 ;; R) drag $((W * 25 / 100)) $((H / 2)) $((W * 75 / 100)) $((H / 2)) 150 ;;
      U) drag $((W / 2)) $((H * 60 / 100)) $((W / 2)) $((H * 35 / 100)) 150 ;; D) drag $((W / 2)) $((H * 35 / 100)) $((W / 2)) $((H * 60 / 100)) 150 ;; esac
    sleep 0.5
  done
  sleep 0.4; shot merge-moved
  waitlog "merge moved" 3
  tapText "ביטול מהלך" && { sleep 0.8; shot merge-undo; }
  # one swipe from a whole snowman: the merge, the puff and the points, then "Snowman!"; the best goes to the group
  qa "--es qa.tab home"; sleep 1
  mark; qa "--es qa.merge near --es qa.tab merge"; sleep 2; shot merge-near
  drag $((W * 75 / 100)) $((H / 2)) $((W * 25 / 100)) $((H / 2)) 150; sleep 0.25; shot merge-merging
  sleep 1.2; shot merge-won
  [ -n "$(where "איש שלג!")" ] || fail "no 'Snowman!' after a whole snowman"
  waitlog "score sent merge" 10 # the new best, to the group's table
  tapText "להמשיך" && { sleep 1; shot merge-go-on; }
  adb shell input keyevent KEYCODE_BACK; sleep 1.5; shot games-back
  [ -n "$(where "איחוד כדורי שלג")" ] || fail "back from the game is not the games page"
  # fresh snow (13.6): a finger, a boot and the snowcat on the snow, the frozen crust, new snow; then the frozen lake
  mark; tapText "שלג טרי" && { sleep 2; shot fresh-start; }
  drag $((W * 20 / 100)) $((H * 30 / 100)) $((W * 80 / 100)) $((H * 42 / 100)) 700; drag $((W * 70 / 100)) $((H * 25 / 100)) $((W * 30 / 100)) $((H * 55 / 100)) 700
  sleep 0.6; shot fresh-finger; waitlog "fresh snow" 5
  tapText "מגף" && { drag $((W * 25 / 100)) $((H * 60 / 100)) $((W * 75 / 100)) $((H * 35 / 100)) 1500; sleep 0.5; shot fresh-boot; }
  tapText "חתול שלג" && { drag $((W * 12 / 100)) $((H * 48 / 100)) $((W * 88 / 100)) $((H * 48 / 100)) 1200; sleep 0.2; shot fresh-snowcat; sleep 1.4; shot fresh-corduroy; }
  tapText "קרום קפוא" && tapText "כדור" && { drag $((W * 30 / 100)) $((H * 30 / 100)) $((W * 60 / 100)) $((H * 50 / 100)) 900; sleep 0.5; shot fresh-crust; }
  tapText "שלג חדש" && { sleep 0.8; shot fresh-falling; sleep 2.5; shot fresh-new-snow; }
  mark; tapText "אגם קפוא" && { sleep 2; shot fresh-lake; }
  # three hits on each spot: a plate holds 1.4 to 2.7 and a hit takes about 1 from the plate under it, so scattered single
  # taps sometimes broke none and nothing was reported (main run for 5c8105b)
  local k r; for k in 1 2 3; do for r in 1 2 3; do tap $((W * (20 + k * 17) / 100)) $((H * (30 + k * 9) / 100)); sleep 0.2; done; done
  shot fresh-lake-hits; sleep 1.5; shot fresh-lake-broken; waitlog "fresh lake" 5
  tapText "קפיאה מחדש" && { sleep 1.5; shot fresh-refreeze; }
  adb shell input keyevent KEYCODE_BACK; sleep 1.5
  [ -n "$(where "איחוד כדורי שלג")" ] || fail "back from fresh snow is not the games page"
  qa "--es qa.mode night"; sleep 1.5; shot games-night
  qa "--es qa.mode auto"
  # left to right: the post on the left, the signs point right, the board does not flip
  adb shell cmd locale set-app-locales "$PKG" --locales en > /dev/null 2>&1; sleep 3
  qa "--es qa.tab games"; sleep 2; shot games-en
  qa "--es qa.merge near --es qa.tab merge"; sleep 2; shot merge-en
  qa "--es qa.tab fresh"; sleep 2; drag $((W * 20 / 100)) $((H * 35 / 100)) $((W * 80 / 100)) $((H * 45 / 100)) 700; sleep 0.5; shot fresh-en
  adb shell cmd locale set-app-locales "$PKG" --locales he > /dev/null 2>&1; sleep 3
  qa "--es qa.tab home"; sleep 1
}

# ---- the games for the design reviewer (8.12.2026; by hand only, scenario gamesreview): the games page (he night, en day,
# text 1.0 and 1.3), Yaniv setup, table, score wheels, and אליאס setup, clock, forehead. The inner screens are reached by the
# visible buttons, so a screen that is not reached is a note (the reviewer sees the shot that was taken), not a failure. ----
gr_tiles_at() { # gr_tiles_at <state>: the whole games page at 360 dp and at 480 dp (the widest phone), day and night (G-16)
  local dp w mode
  for dp in 360 480; do
    w=$((dp * DENSITY / 160)); adb shell wm size "${w}x$H"; sleep 2
    for mode in night day; do
      qa "--es qa.mode $mode --es qa.tab games"; sleep 2.5; shot "gr-tiles-$1-$mode-${dp}dp"
      # the last of the seven tiles is below the fold on a phone: one more shot scrolled to the end
      drag $((w / 2)) $((H * 80 / 100)) $((w / 2)) $((H * 20 / 100)) 400; sleep 1; shot "gr-tiles-$1-$mode-${dp}dp-end"
    done
  done
  adb shell wm size reset; sleep 2
}
gr_tiles() { # G-16: no band at the picture-to-card seam on any tile, before and after the Yaniv tile turns wide (continue)
  gr_tiles_at page
  # Yaniv opened from its tile (that makes it the last played) and dealt (that saves a game): the first card in the continue state
  qa "--es qa.mode night --es qa.tab games"; sleep 2
  local xy; xy=$(where "~^יניב")
  if [ -n "$xy" ]; then
    tap $xy; sleep 3
    if [ -n "$(where "לחלק")" ]; then tapText "לחלק"; sleep 3; else note "G-16: no deal button after the Yaniv tile"; fi
    adb shell input keyevent KEYCODE_BACK; sleep 1.5
    gr_tiles_at continue
  else note "G-16: no Yaniv tile on the games page"; seen_texts; fi
}

gamesreview() {
  # P3 (design review 2): the page is shot fresh first, so the `חדש` stamp is seen: no game started, none last played
  adb shell am force-stop "$PKG"; sleep 1
  adb shell run-as "$PKG" rm -f shared_prefs/games_page.xml > /dev/null 2>&1 || note "P3: the games-page store was not cleared"
  qa "--es qa.group member --es qa.tab home --es qa.trip none --es qa.mode night"
  waitlog "trip none" 20 || return 1
  waitlog "shadow ready" 90; sleep 1
  # the debug build shows the new games page only once the run asks for the redesign (close keeps the mountain shut)
  qa "--es qa.redesign close"; sleep 1
  local scale loc mode
  for scale in 1.0 1.3; do
    adb shell settings put system font_scale $scale; sleep 2
    for loc in he en; do
      mode=night; [ $loc = en ] && mode=day
      adb shell cmd locale set-app-locales "$PKG" --locales $loc > /dev/null 2>&1; sleep 3
      qa "--es qa.mode $mode --es qa.tab games"; sleep 2.5; shot gr-page-$loc-$mode-x$scale
    done
  done
  adb shell settings put system font_scale 1.0; sleep 2
  adb shell cmd locale set-app-locales "$PKG" --locales he > /dev/null 2>&1; sleep 3
  qa "--es qa.mode night --es qa.tab games/yaniv"; sleep 2.5
  # Y-S1: a system "isn't responding" box covered the setup: the dump closes it (unblock), then shoot, and once more after a pause
  uidump; sleep 1; shot gr-yaniv-setup
  sleep 3; uidump; shot gr-yaniv-setup-again
  if tapText "לחלק"; then
    sleep 3; shot gr-yaniv-table-wheels
    sleep 4; shot gr-yaniv-table-later
    # the rounds table lives in the pause sheet (review W9)
    if [ -n "$(where "הפסקה")" ]; then tapText "הפסקה"; sleep 1.2; shot gr-yaniv-pause
      if [ -n "$(where "טבלת הסיבובים")" ]; then tapText "טבלת הסיבובים"; sleep 1.5; shot gr-yaniv-rounds; adb shell input keyevent KEYCODE_BACK; sleep 1; fi
    fi
  else note "no deal button on the Yaniv setup (shot gr-yaniv-setup shows the screen)"; fi
  adb shell input keyevent KEYCODE_BACK; sleep 1
  # the fixed mid-game score of the score README (47 me, 133, 12, 168, 48; limit 200), never saved: the wheels with numbers
  qa "--es qa.mode night --es qa.tab games/yaniv"; sleep 2; qa "--es qa.yaniv scored"; sleep 3; shot gr-yaniv-scored
  if [ -n "$(where "הפסקה")" ]; then tapText "הפסקה"; sleep 1.2
    if [ -n "$(where "טבלת הסיבובים")" ]; then tapText "טבלת הסיבובים"; sleep 1.5; shot gr-yaniv-scored-rounds; adb shell input keyevent KEYCODE_BACK; sleep 1; fi
  fi
  adb shell input keyevent KEYCODE_BACK; sleep 1
  # the table centre (G-17, G-18): my take after a four-card run (the ring on its two ends only) with my kings below; then my throw,
  # the first-hand hint lifting the nines and the dashed frame where they will land (qa.yaniv thrown / frame, never saved)
  qa "--es qa.mode night --es qa.tab games/yaniv"; sleep 2; qa "--es qa.yaniv thrown"; sleep 6; shot gr-yaniv-thrown
  qa "--es qa.yaniv frame"; sleep 4; shot gr-yaniv-frame
  # the reveal (G-19): the same table, my hand made lowest and called on my first turn; no card of the table may show through the rows
  adb shell input keyevent KEYCODE_BACK; sleep 1
  qa "--es qa.mode night --es qa.tab games/yaniv"; sleep 2; qa "--es qa.yaniv reveal"; sleep 9; shot gr-yaniv-reveal; sleep 9; shot gr-yaniv-reveal-end
  if [ -n "$(where "עוד סיבוב")" ]; then tapText "עוד סיבוב"; sleep 0.15; shot gr-yaniv-reveal-out; sleep 2; shot gr-yaniv-after-reveal
  else note "G-19: no next-round button after the reveal (shot gr-yaniv-reveal-end)"; fi
  adb shell input keyevent KEYCODE_BACK; sleep 1
  # Assaf (G-19): the first bot calls holding 7 and I catch it with 6; its row turns red and takes the +30
  qa "--es qa.mode night --es qa.tab games/yaniv"; sleep 2; qa "--es qa.yaniv assaf"; sleep 5; shot gr-yaniv-assaf; sleep 4; shot gr-yaniv-assaf-stamp; sleep 5; shot gr-yaniv-assaf-end
  if [ -n "$(where "עוד סיבוב")" ]; then tapText "עוד סיבוב"; sleep 2; shot gr-yaniv-assaf-after; sleep 3; shot gr-yaniv-assaf-dealt; fi
  adb shell input keyevent KEYCODE_BACK; sleep 1
  qa "--es qa.mode night --es qa.tab games/explain"; sleep 2.5; shot gr-explain-setup
  if tapText "מתחילים"; then
    sleep 3; shot gr-explain-stamp-card
    if [ -n "$(where "מתחילים סיבוב")" ]; then
      tapText "מתחילים סיבוב"; sleep 3; shot gr-explain-clock
      sleep 4; shot gr-explain-clock-later
      qa "--es qa.explain forehead"; sleep 2.5; shot gr-explain-forehead
      qa "--es qa.explain round"; sleep 2.5; shot gr-explain-round-counts
      qa "--es qa.explain review"; sleep 2.5; shot gr-explain-review
      qa "--es qa.explain pick"; sleep 2.5; shot gr-explain-pick
      qa "--es qa.explain end"; sleep 2.5; shot gr-explain-end
    else note "no round start button on the explain stamp card"; fi
  else note "no start button on the explain setup"; fi
  adb shell input keyevent KEYCODE_BACK; sleep 1
  gr_tiles
  qa "--es qa.tab home"; sleep 1
}

# ---- the ski school (13.6): the lessons, a brief, the wedge on the slope, the result; then the skis, the beat, carving and the final test ----
school() {
  qa "--es qa.group member --es qa.trip none --es qa.tab school"; sleep 3; shot school-menu
  [ -n "$(where "עוצרים בפיצה")" ] || fail "no first lesson in the school's menu"
  tapText "עוצרים בפיצה" && { sleep 1; shot school-brief; }
  mark; tapText "לשלג!" && { sleep 2.5; shot school-wedge; }
  waitlog "school start 1" 3
  # the finger low on the slope: a wide wedge, and the skier stops
  hold $((W / 2)) $((H * 80 / 100)) 2500; shot school-wedge-wide
  waitlog "coach_wide_pizza" 3
  # the lesson ended at once: no stop, no star, "try again"
  mark; qa "--es qa.school finish"; sleep 1.5; shot school-result
  waitlog "school done 1 0 stars" 3
  [ -n "$(where "לנסות שוב")" ] || fail "no 'try again' after a lesson with no star"
  tapText "לכל השיעורים" && sleep 1
  # every lesson open: the two skis (the first gate is on the left, so the left ski is the wrong one)
  # from home, so the school's page opens again and reads the stars
  qa "--es qa.tab home"; sleep 1
  qa "--es qa.school open --es qa.tab school"; sleep 2; shot school-menu-open
  tapText "פונים בפיצה" && tapText "לשלג!" && sleep 1.5
  # one look for the left ski, and the right one is its mirror (two equal buttons, the left one on the left): a second look
  # at the screen took long enough for the skier to pass the first gate, so the right ski was wrong for the next one (main run for 0beb1e8)
  local xy; xy=$(where "מגלש שמאל")
  if [ -n "$xy" ]; then
    set -- $xy; mark; tap "$1" "$2"; sleep 0.4; hold $((W - $1)) "$2" 1800; shot school-skis
    waitlog "coach_wrong_right" 3; waitlog "coach_correct_left" 3
  else fail "no 'מגלש שמאל' on screen"; fi
  adb shell input keyevent KEYCODE_BACK; sleep 1
  [ -n "$(where "פונים בפיצה")" ] || fail "back from a lesson is not the school's menu"
  # the beat: taps anywhere, graded
  tapText "מקבילי, בקצב" && tapText "לשלג!" && sleep 2
  mark; local k; for k in 1 2 3 4 5; do tap $((W / 2)) $((H * 55 / 100)); sleep 1.15; done
  shot school-rhythm; seen "beat_" 2 || fail "no grade for a tap on the beat"
  adb shell input keyevent KEYCODE_BACK; sleep 1
  # carving: the finger leans the skis; the gauge at the bottom
  tapText "קרווינג" && tapText "לשלג!" && sleep 1.5
  drag $((W * 30 / 100)) $((H / 2)) $((W * 70 / 100)) $((H / 2)) 1500; drag $((W * 70 / 100)) $((H / 2)) $((W * 30 / 100)) $((H / 2)) 1500
  shot school-carve
  adb shell input keyevent KEYCODE_BACK; sleep 1
  # the final test: gates, other skiers and the wedge button
  tapText "מבחן סיום" && { sleep 1; shot school-final-brief; tapText "לשלג!"; sleep 3; shot school-final; }
  xy=$(where "פיצה"); [ -n "$xy" ] && { hold $xy 1200; shot school-final-wedge; }
  adb shell input keyevent KEYCODE_BACK; sleep 1
  adb shell input keyevent KEYCODE_BACK; sleep 1.5
  [ -n "$(where "בית הספר לסקי")" ] || fail "back from the school is not the games page"
  # left to right: the sign points right, the skis stay where they are, the checklist stays on the right
  adb shell cmd locale set-app-locales "$PKG" --locales en > /dev/null 2>&1; sleep 3
  qa "--es qa.tab school"; sleep 2; shot school-menu-en
  tapText "Stopping in a pizza" && { sleep 1; shot school-brief-en; tapText "To the snow!"; sleep 2.5; shot school-wedge-en; }
  adb shell input keyevent KEYCODE_BACK; sleep 1
  tapText "Turning in a pizza" && tapText "To the snow!" && { sleep 2; shot school-skis-en; }
  adb shell cmd locale set-app-locales "$PKG" --locales he > /dev/null 2>&1; sleep 3
  qa "--es qa.tab home"; sleep 1
}

# ---- the snowball fight (13.6): the coats, the ladder, a throw, the result, back, the summit, left to right ----
snowball() {
  qa "--es qa.group member --es qa.trip none --es qa.tab snowball"; sleep 3; shot snowball-menu
  [ -n "$(where "המעיל שלך")" ] || fail "no coat picker in the snowball fight's menu"
  [ -n "$(where "בחצר המלון")" ] || fail "no first rung on the snowball fight's ladder"
  tapText "כחול" && { sleep .6; shot snowball-coat; }
  scrollDown; shot snowball-menu-bottom
  mark; tapText "לקרב!" && { sleep 2; shot snowball-fight; }
  waitlog "snowball start 1" 3
  # a finger in the middle: up over the wall with the ring and the arc, then the throw
  hold $((W / 2)) $((H * 50 / 100)) 1800 & local hp=$!; sleep 1.2; shot snowball-aim; wait $hp
  waitlog "snowball pop" 4
  # down behind the wall a while: their balls come
  sleep 4; shot snowball-later
  # the fight won at once: the result
  mark; qa "--es qa.snowball win"; sleep 3.5; shot snowball-won
  waitlog "snowball done 1 won" 4
  [ -n "$(where "עוד סיבוב")" ] || fail "no 'another round' after a won fight"
  [ -n "$(where "השלב הבא")" ] || fail "no 'next rung' after a won fight"
  tapText "לתפריט" && { sleep 1; shot snowball-menu-star; }
  # back from a fight is the menu
  scrollDown; tapText "לקרב!" && sleep 1.5; adb shell input keyevent KEYCODE_BACK; sleep 1
  [ -n "$(where "המעיל שלך")" ] || fail "back from a fight is not the snowball menu"
  # every rung open: the summit, three of them in the wind
  qa "--es qa.tab home"; sleep 1
  qa "--es qa.snowball open --es qa.tab snowball"; sleep 2
  scrollDown; tapText "בפסגה, ברוח" && { sleep .5; tapText "לקרב!"; sleep 2.5; shot snowball-summit; }
  adb shell input keyevent KEYCODE_BACK; sleep 1
  adb shell input keyevent KEYCODE_BACK; sleep 1.5
  [ -n "$(where "קרב כדורי שלג")" ] || fail "back from the snowball fight is not the games page"
  # left to right: the same field, the tags where they were
  adb shell cmd locale set-app-locales "$PKG" --locales en > /dev/null 2>&1; sleep 3
  qa "--es qa.tab snowball"; sleep 2; shot snowball-menu-en
  scrollDown; tapText "Fight!" && { sleep 2.5; shot snowball-fight-en; }
  adb shell cmd locale set-app-locales "$PKG" --locales he > /dev/null 2>&1; sleep 3
  qa "--es qa.tab home"; sleep 1
}

# ---- the home page (round 10: H1 to H4, LT1 to LT3) ----
# what is on screen: the accessibility tree (uiautomator), so a step can tap a button by its words
uidump() { # never an old tree: the tool gives up on a screen that is still busy ("could not get idle state"), so try again
  local i
  for i in 1 2 3; do
    adb shell rm -f /sdcard/ui.xml
    adb shell uiautomator dump /sdcard/ui.xml 2>&1 | grep -q "dumped to" && adb pull /sdcard/ui.xml "$OUT/ui.xml" > /dev/null && { unblock >&2; return 0; } # where() prints only its x y
    sleep 1
  done
  : > "$OUT/ui.xml"; return 1
}
# a system "isn't responding" dialog (the emulator's launcher, now and then) covers the app: wait it out and go on,
# and count it as a failure only when it is the app's own
unblock() {
  local hit; hit=$(python3 - "$OUT/ui.xml" <<'PY'
import re, sys
import xml.etree.ElementTree as ET
nodes = list(ET.parse(sys.argv[1]).getroot().iter())
title = next((n.get("text") for n in nodes if "responding" in (n.get("text") or "")), None)
wait = next((n for n in nodes if n.get("resource-id") == "android:id/aerr_wait"), None)
if title and wait is not None:
    x1, y1, x2, y2 = map(int, re.findall(r"\d+", wait.get("bounds")))
    print((x1 + x2) // 2, (y1 + y2) // 2, title)
PY
)
  [ -z "$hit" ] && return 0
  set -- $hit; local x=$1 y=$2; shift 2
  case "$*" in *Launcher*|*"System UI"*) note "system dialog closed: $*" ;; *) fail "not responding: $*" ;; esac
  tap "$x" "$y"; sleep 2
  adb shell uiautomator dump /sdcard/ui.xml > /dev/null && adb pull /sdcard/ui.xml "$OUT/ui.xml" > /dev/null
}
where() { # where <text>: the middle ("x y") of the element whose text or description is it (else holds it), a tappable one first; "~<regex>" searches; never a disabled one
  uidump
  python3 - "$OUT/ui.xml" "$1" <<'PY'
import re, sys
import xml.etree.ElementTree as ET
t = sys.argv[2]
found = []
def walk(n, tappable):
    tap = tappable or n.get("clickable") == "true"
    got = [g.strip() for g in (n.get("text") or "", n.get("content-desc") or "") if g.strip()]
    b = re.match(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", n.get("bounds") or "")
    if b and got and n.get("enabled") != "false":
        if t.startswith("~"): rank = 1 if any(re.search(t[1:], g) for g in got) else 9
        else: rank = 0 if t in got else 1 if any(t in g for g in got) else 9
        # a text field counts as tappable: its label above it says the same words and does nothing
        field = (n.get("class") or "").endswith("EditText")
        if rank < 9: found.append((rank, 0 if tap or field else 1, len(found), tuple(map(int, b.groups()))))
    for c in n: walk(c, tap)
try: root = ET.parse(sys.argv[1]).getroot()
except ET.ParseError: sys.exit(0)
walk(root, False)
if found:
    x1, y1, x2, y2 = min(found)[3]; print((x1 + x2) // 2, (y1 + y2) // 2)
PY
}
seen_texts() { # what is on the screen, for the log when a step finds nothing (so a failure can be read without the screenshots)
  python3 - "$OUT/ui.xml" <<'PY' 2>/dev/null | head -c 700
import sys, xml.etree.ElementTree as ET
t = []
for n in ET.parse(sys.argv[1]).iter("node"):
    for g in (n.get("text") or "", n.get("content-desc") or ""):
        g = g.strip()
        if g and g not in t: t.append(g)
print("  on screen:", " | ".join(t[:40]))
PY
}

tapText() { # waits up to about 3 s for the words to show
  local xy i
  for i in 1 2 3; do xy=$(where "$1"); [ -n "$xy" ] && break; sleep 1; done
  if [ -z "$xy" ]; then fail "no '$1' on screen"; seen_texts; return 1; fi
  tap $xy
}

# the trips the run sets (never packed in the app, decision 27): made-up flight numbers, never the group's flight
TRIP_HE='{"v":1,"out":{"date":"2027-01-10","flight":"GD 101","from":"TLV · תל אביב","to":"TBS · טביליסי","departs":"16:00","arrives":"20:35"},"ret":{"date":"2027-01-15","flight":"GD 102","from":"TBS · טביליסי","to":"TLV · תל אביב","departs":"01:35","arrives":"02:15"}}'
TRIP_EN='{"v":1,"out":{"date":"2027-01-10","flight":"GD 101","from":"TLV · Tel Aviv","to":"TBS · Tbilisi","departs":"16:00","arrives":"20:35"},"ret":{"date":"2027-01-15","flight":"GD 102","from":"TBS · Tbilisi","to":"TLV · Tel Aviv","departs":"01:35","arrives":"02:15"}}'

home() {
  # a guest with no trip, early December at midday in Gudauri (H1)
  qa "--es qa.tab home --es qa.trip none --es qa.mode auto --es qa.time 2026-12-01T13:35"; waitlog "trip none" 40
  # the map loads in the background: on a slow emulator a drag before it is done lands as a tap on a sign
  waitlog "shadow ready" 90; sleep 2; shot home-guest
  drag $((W / 2)) $((H * 3 / 4)) $((W / 2)) $((H / 4)) 400; sleep 1; shot home-guest-signs
  drag $((W / 2)) $((H / 4)) $((W / 2)) $((H * 3 / 4)) 300; sleep 0.5

  # round 39: the countdown to the opening (the shot above is 19 days out), the day before, the day itself, and after it
  # with no lift report: what was planned, never "delayed". The clock is the resort's own (Asia/Tbilisi)
  qa "--es qa.time 2026-12-19T10:00"; sleep 1.5; shot home-season-tomorrow
  qa "--es qa.time 2026-12-20T10:00"; sleep 1.5; shot home-season-today
  qa "--es qa.time 2026-12-22T10:00"; sleep 1.5; shot home-season-late
  qa "--es qa.time 2026-12-01T13:35"; sleep 1.5
  # round 40: the ski-pass row opens the screen; five days and a child; eight days have no ticket (7 + 1), and the screen says so
  tapText "כרטיס סקי" && sleep 1.5 && shot skipass-day
  tapText "עוד יום סקי" && sleep 0.5 && shot skipass-five
  tapText "~^ילד" && sleep 0.5 && shot skipass-child
  tapText "עוד יום סקי" && tapText "עוד יום סקי" && tapText "עוד יום סקי" && sleep 0.5 && shot skipass-eight
  adb shell input keyevent KEYCODE_BACK; sleep 1

  # round 20: the pass is the form. "When do you fly?" opens one calendar: two taps (out, back), the ski days shaded
  mark; tapText "מתי טסים?" && sleep 1.2 && shot trip-calendar
  tapText "~^20$" && sleep 0.5 && tapText "~^27$" && sleep 0.8 && shot trip-calendar-picked
  tapText "שמירה" && waitlog "trip saved" 10 && { sleep 1.5; shot home-trip-new; }
  # what is not filled waits on the pass: "+ number" opens its own small sheet
  mark; tapText "+ מספר" && sleep 1.2 && { adb shell input text "GD101"; sleep 0.6; keyboardOff; shot trip-flight-sheet
    tapText "שמירה" && waitlog "trip saved" 10 && sleep 1; }
  mark; tapText "+ שעה" && sleep 1.2 && shot trip-time-picker && tapText "בחירה" && waitlog "trip saved" 10 && sleep 1
  # the airport: from the list or a three-letter code, no free names (K-5); a new trip starts from Tel Aviv, as on the site.
  # The keyboard comes up slowly on the emulator: type only once it shows, and close the sheet if a step is missing
  tapText "TLV" && sleep 1.2 && shot trip-place-sheet
  if focusField "חיפוש עיר או קוד שדה"; then
    adb shell input text "Berlin"; sleep 0.8; keyboardOff; shot trip-place-name
    if focusField "חיפוש עיר או קוד שדה"; then
      adb shell input keyevent KEYCODE_MOVE_END; for _ in 1 2 3 4 5 6; do adb shell input keyevent KEYCODE_DEL; done
      adb shell input text "lca"; sleep 0.8; keyboardOff; shot trip-place-code
    fi
  fi
  mark; tapText "~^להשתמש ב" && waitlog "trip saved" 10 || { adb shell input keyevent KEYCODE_BACK; sleep 1; }
  sleep 1; shot home-trip-picked

  # the whole trip (H3), day and night (H4), the tear and the swipe to the return pass
  qa "--es qa.trip '$TRIP_HE'"; waitlog "trip set" 20; sleep 1.5; shot home-trip-day
  local xy; xy=$(where "לתלוש את הספח")
  if [ -n "$xy" ]; then
    set -- $xy
    tap "$1" "$2"; burst home-tear 4 0.25; sleep 2.5; shot home-tear-back
    # the return pass peeks from behind (AB5, AB6): a tap on it brings it to the front, and the swipe still works
    tapText "להביא קדימה את כרטיס החזור" && { burst home-shuffle 4 0.15; sleep 1; shot home-return-pass; }
    drag $((W * 80 / 100)) "$2" $((W * 25 / 100)) "$2" 300; sleep 1.2; shot home-swipe-back
  else fail "no stub on the pass"; fi
  qa "--es qa.mode night"; sleep 2; shot home-trip-night
  qa "--es qa.mode auto --es qa.time 2026-12-01T16:50"; sleep 2; shot home-trip-sunset
  # during the trip the stub says which ski day it is, and after the return it has no count (A-43)
  qa "--es qa.mode auto --es qa.time 2027-01-12T10:00"; sleep 2; shot home-trip-skiday
  qa "--es qa.mode auto --es qa.time 2027-01-16T10:00"; sleep 2; shot home-trip-over
  qa "--es qa.mode auto --es qa.time 2026-12-01T13:35"; sleep 1
  tapText "עריכה" && sleep 1.5 && shot trip-form-filled && adb shell input keyevent KEYCODE_BACK && sleep 1

  # the signs lead on, and back home
  # (the season board under the pass pushes the signs below the fold: scroll to them first)
  drag $((W / 2)) $((H * 3 / 4)) $((W / 2)) $((H / 4)) 400; sleep 1
  tapText "מפת מסלולים" && sleep 3 && shot home-sign-map
  tapText "בית" && sleep 1.5 && shot home-back
  drag $((W / 2)) $((H * 3 / 4)) $((W / 2)) $((H / 4)) 400; sleep 1
  tapText "נקודת מפגש" && sleep 1 && shot home-sign-meet && adb shell input keyevent KEYCODE_BACK && sleep 1
  # home below the signs: the two links (A-32; round 20: no tally)
  drag $((W * 7 / 100)) $((H * 80 / 100)) $((W * 7 / 100)) $((H * 20 / 100)) 400; sleep 1; shot home-bottom
  drag $((W / 2)) $((H * 20 / 100)) $((W / 2)) $((H * 80 / 100)) 300; drag $((W / 2)) $((H * 20 / 100)) $((W / 2)) $((H * 80 / 100)) 300; sleep 1
  # about and settings (13.7): the account's pass, the settings, who built it, the credits
  if tapText "אודות והגדרות"; then
    sleep 1; shot home-about
    # the reset asks twice: armed while it is on screen, before the credits scroll it away
    tapText "איפוס השיאים במשחקים" && sleep 0.5 && shot home-about-reset-armed
    # slow drags: a quick one from the edge flings the page to its end
    drag $((W * 7 / 100)) $((H * 80 / 100)) $((W * 7 / 100)) $((H * 45 / 100)) 1000; sleep 1; shot home-about-2
    drag $((W * 7 / 100)) $((H * 80 / 100)) $((W * 7 / 100)) $((H * 45 / 100)) 1000; sleep 1; shot home-about-3
    # the licenses (A-24): the row at the end of the credits, the list, and one license's full text
    drag $((W * 7 / 100)) $((H * 80 / 100)) $((W * 7 / 100)) $((H * 45 / 100)) 1000; sleep 1
    if tapText "רישיונות קוד פתוח"; then
      sleep 1.2; shot home-licenses
      tapText "Karantina" && sleep 1.2 && shot home-license-text && adb shell input keyevent KEYCODE_BACK && sleep 0.8
      adb shell input keyevent KEYCODE_BACK && sleep 0.8
    fi
    adb shell input keyevent KEYCODE_BACK && sleep 1
  else fail "no way to about from home"; fi

  # left to right (LT1 to LT3): the post on the left, the arrows and the stub on the right
  for l in en ru ka; do
    adb shell cmd locale set-app-locales "$PKG" --locales "$l" > /dev/null 2>&1; sleep 3
    qa "--es qa.tab home --es qa.trip '$TRIP_EN' --es qa.time 2026-12-01T13:35"; sleep 2; shot "home-$l"
    qa "--es qa.trip none"; sleep 1.5; shot "home-$l-guest"
  done
  # a phone in a language the app does not have (French) gets English, not Hebrew (3.10.2026)
  adb shell cmd locale set-app-locales "$PKG" --locales fr > /dev/null 2>&1; sleep 3
  qa "--es qa.tab home --es qa.trip none"; sleep 2; shot home-fr-english
  [ -n "$(where "When do you fly?")" ] && note "a French phone: English" || fail "a French phone is not in English"
  adb shell cmd locale set-app-locales "$PKG" --locales he > /dev/null 2>&1; sleep 3
  qa "--es qa.trip '$TRIP_HE'"; sleep 1
}

# ---- accounts and the group (A1 to A5, Q1 to Q10), on the pretend server of debug builds (group/DevServer.kt) ----
focusField() { # focusField <field text>: taps the field and waits up to 5 s for the keyboard (the emulator is slow to bring it up)
  tapText "$1" || return 1
  local i; for i in 1 2 3 4 5 6 7 8 9 10; do adb shell dumpsys input_method | grep -q "mInputShown=true" && return 0; sleep 0.5; done
  fail "no keyboard for '$1'"; return 1
}
typeIn() { # typeIn <field text> <latin text>: adb types Latin only, so the run's names are Latin
  tapText "$1" && sleep 0.4 && adb shell input text "${2// /%s}" && sleep 0.4
}
keyboardOff() { adb shell dumpsys input_method | grep -q "mInputShown=true" && adb shell input keyevent KEYCODE_BACK; sleep 0.8; }
group() {
  # a stranger: the group sign leads to the way in (A1); creating asks to sign in (A2), then the new group (Q1)
  qa "--es qa.group none --es qa.tab home --es qa.trip '$TRIP_HE' --es qa.mode auto --es qa.time 2026-12-01T13:35"; waitlog "group seed none" 20
  qa "--es qa.tab group"; sleep 2; shot group-entry
  tapText "יצירת קבוצה" && sleep 1 && shot group-sign-in
  tapText "גוגל" && sleep 2 && shot group-new
  typeIn "גודאורי 2027" "Gudauri 2027"
  typeIn "השם שהחבר׳ה מכירים" "Noa"
  keyboardOff; shot group-new-filled
  tapText "יצירת הקבוצה" && sleep 2.5 && shot group-created
  tapText "הזמנה" && sleep 2 && shot group-invite
  tapText "כל מצטרף חדש מחכה לאישור של מנהל" && sleep 1.5 && shot group-invite-approval
  adb shell input keyevent KEYCODE_BACK; sleep 1

  # invited: the link (Q3) as a guest, in without signing up, and the offer to keep the place (A5)
  qa "--es qa.group invited --es qa.tab j/KZBQRM"; waitlog "group seed invited" 20; sleep 2.5; shot group-invited
  typeIn "השם שהחבר׳ה מכירים" "Avi"; keyboardOff
  tapText "כניסה לקבוצה" && sleep 3 && shot group-save-offer
  tapText "לא עכשיו" && sleep 1 && shot group-joined
  qa "--es qa.tab account"; sleep 1.5; shot account-guest
  # the code typed by hand (Q4), a wrong one, and "I'm already in the group" (Q5)
  qa "--es qa.group invited --es qa.tab join"; sleep 1.5; shot group-code
  adb shell input text "KZBQRM"; sleep 0.5; keyboardOff; shot group-code-typed
  tapText "המשך" && sleep 2.5 && shot group-code-invited
  tapText "בחירת השם שלי" && sleep 2 && shot group-reclaim
  qa "--es qa.tab j/AAAAAA"; sleep 2.5; shot group-bad-code

  # a guest member without a flight: the flights (Q6), "I'm on the same flight" (Q7), meetups (Q8), scores (Q9)
  qa "--es qa.group member --es qa.trip none --es qa.tab group"; waitlog "group seed member" 20; sleep 2.5; shot group-flights
  # "I'm on the same flight" on a flight I am not on (A-34, as on the site): one tap, and I am on it
  tapText "אני על אותה טיסה" && sleep 2 && shot group-same-flight-done
  tapText "מפגשים" && sleep 1.5 && shot group-meetups
  tapText "שיאים" && sleep 1.5 && shot group-scores
  tapText "חברים" && sleep 1.5 && shot group-members

  # an admin: a request to approve, a member's menu, the group at night and in English (Q10)
  qa "--es qa.group admin --es qa.tab group"; waitlog "group seed admin" 20; sleep 2.5; shot group-admin
  tapText "חברים" && sleep 1.5 && shot group-admin-members
  tapText "אישור" && sleep 1.5 && shot group-admin-approved
  # an admin fills in a new flight for a member who has none: "fill in for them", then "another flight" (the trip form)
  tapText "טיסות" && sleep 1.5 && tapText "מילוי בשבילו" && sleep 1.2 && tapText "טיסה אחרת" && sleep 2 && shot group-admin-fill-new
  adb shell input keyevent KEYCODE_BACK && sleep 1 && tapText "חברים" && sleep 1
  tapText "פעולות על דנה מזרחי" && sleep 1 && shot group-admin-menu
  # out of the group in two taps (as on the site): the item asks once more, the menu stays open
  tapText "הוצאה מהקבוצה" && sleep 0.8 && shot group-admin-remove-sure && adb shell input keyevent KEYCODE_BACK && sleep 0.8
  # a meetup is deleted for everyone in two taps: the X, then "tap again"
  tapText "מפגשים" && sleep 1.5 && tapText "מחיקת המפגש" && sleep 0.8 && shot group-meetup-delete-sure
  tapText "~לחיצה נוספת מוחקת" && sleep 1.5 && shot group-meetup-deleted
  tapText "חברים" && sleep 1
  qa "--es qa.tab account"; sleep 1.5; shot account
  qa "--es qa.tab group --es qa.mode night"; sleep 2.5; shot group-night
  qa "--es qa.mode auto"
  adb shell cmd locale set-app-locales "$PKG" --locales en > /dev/null 2>&1; sleep 3
  qa "--es qa.group admin --es qa.tab group"; sleep 2.5; shot group-en
  adb shell cmd locale set-app-locales "$PKG" --locales he > /dev/null 2>&1; sleep 3
  # in two groups (K-4): the group sign leads to "my groups" in the account, by start date; a row opens its group
  qa "--es qa.group two --es qa.tab group"; waitlog "group seed two" 20; sleep 2.5; shot account-groups
  tapText "סקי עם המשפחה" && sleep 2.5 && shot account-groups-open
  qa "--es qa.group none --es qa.tab home --es qa.trip '$TRIP_HE'"; sleep 1
}

# ---- the meeting point (M1 to M3, round 8's MP1 to MP3) and a meetup saved in the group (Q8) ----
meet() {
  # the page scrolls under the map: drag below it (a drag on the map moves the map)
  local up="$((W * 7 / 100)) $((H * 85 / 100)) $((W * 7 / 100)) $((H * 35 / 100)) 400" down="$((W * 7 / 100)) $((H * 70 / 100)) $((W * 7 / 100)) $((H * 98 / 100)) 300"
  totop() { for _ in 1 2 3 4 5 6 7; do drag $down; sleep 0.3; done; sleep 0.8; }
  # a trip (its ski days are the day chips), mid-December at noon in Gudauri: nothing is picked at first (MP1)
  qa "--es qa.group none --es qa.tab home --es qa.trip '$TRIP_HE' --es qa.mode auto --es qa.time 2026-12-15T12:00"; waitlog "trip set" 20
  mark; qa "--es qa.tab meet"; waitlog "meet ready" 45; waitlog "meet relief ready" 45; sleep 2; shot meet-empty
  drag $up; sleep 1; shot meet-empty-below
  # one tap on a spot of the post (M2) prints the card (M3); the map flies to it
  mark; tapText "רכבל הבוקר" && waitlog "meet picked" 5 && { sleep 1.5; shot meet-preset; }
  drag $up; sleep 1; shot meet-card
  drag $up; sleep 1; shot meet-ways-share
  totop; shot meet-picked-map
  # clear it, and bring it back (MP3); the undo shows for 4.5 s, so it is tapped before anything slow
  mark; tapText "ניקוי הבחירה" && waitlog "meet cleared" 5 && { sleep 0.5; tapText "החזרה" && sleep 1.5 && shot meet-undone; }
  mark; tapText "ניקוי הבחירה" && waitlog "meet cleared" 5 && { sleep 0.5; shot meet-cleared; }
  # a pin on the map: the zoom buttons, then a tap on the picked pin clears it (a tap on another one picks that)
  tapText "להתקרב" && sleep 0.8 && tapText "להתקרב" && sleep 1 && shot meet-zoomed
  # a link from the site (the top of Shino and Firni, 13:00 on the 12th), then at night
  mark; qa "--es qa.tab meet/472374253t/1300/20270112"; waitlog "meet ready" 15; sleep 2; shot meet-link
  qa "--es qa.mode night"; sleep 2; shot meet-link-night; drag $up; sleep 1; shot meet-link-night-card
  qa "--es qa.mode auto"; sleep 1
  # in English, left to right
  adb shell cmd locale set-app-locales "$PKG" --locales en > /dev/null 2>&1; sleep 3
  mark; qa "--es qa.tab meet/158744075b/0930/20270111"; waitlog "meet ready" 15; sleep 2; shot meet-en; drag $up; sleep 1; shot meet-en-card
  adb shell cmd locale set-app-locales "$PKG" --locales he > /dev/null 2>&1; sleep 3

  # a member: the group's meetups, "new meetup" leads here, and saving goes back to the group with the meetup in it (Q8)
  qa "--es qa.group member --es qa.tab group/g1/meetups"; waitlog "group seed member" 20; sleep 2.5; shot meet-group-before
  mark; tapText "מפגש חדש" && waitlog "meet ready" 15 && sleep 1.5
  drag $up; sleep 1; tapText "צהריים" && sleep 1.5
  drag $up; sleep 0.8; drag $up; sleep 0.8; drag $up; sleep 1; shot meet-group-save
  mark; tapText "שמירה בקבוצה" && waitlog "meetup saved" 10 && { sleep 2; shot meet-group-after; }
  # the reminders (Q8): each meetup ahead reminds a quarter of an hour before; one turned off, then the next one rings
  waitlog "reminders armed" 10; tapText "תזכורת רבע שעה לפני" && sleep 1 && shot meet-group-remind-off
  # the shade draws a new notification a moment after it opens: the picture waits for it
  mark; qa "--es qa.remind next"; waitlog "reminder shown" 10 && { adb shell cmd statusbar expand-notifications
    for _ in 1 2 3 4 5 6; do [ -n "$(where "~בעוד רבע שעה")" ] && break; sleep 1; done; sleep 0.5; shot meet-reminder
    tapText "~בעוד רבע שעה" && sleep 3 && shot meet-from-reminder || adb shell cmd statusbar collapse; }
  # a tap on a meetup in the group opens its card
  qa "--es qa.tab group/g1/meetups"; sleep 2
  tapText "~התחנה" && sleep 2 && shot meet-from-group
  qa "--es qa.group none --es qa.tab home"; sleep 1
  # the notification permission is no longer asked when the app opens (15.11.2026): it is asked at the first tap on "Record"
  # (and at the first meetup ahead). Taken away, an open asks nothing; the tap on the entry asks, and "Allow" gives it back
  adb shell pm revoke "$PKG" android.permission.POST_NOTIFICATIONS > /dev/null 2>&1
  adb shell pm clear-permission-flags "$PKG" android.permission.POST_NOTIFICATIONS user-set user-fixed > /dev/null 2>&1 || true
  adb shell pm revoke "$PKG" android.permission.ACCESS_FINE_LOCATION > /dev/null 2>&1 || true
  adb shell pm revoke "$PKG" android.permission.ACCESS_COARSE_LOCATION > /dev/null 2>&1 || true
  adb shell am force-stop "$PKG"; sleep 1
  mark; adb shell am start -n "$ACT" > /dev/null; waitlog "scene ready" 60
  seen "notifications asked" 6 && fail "the app asked about notifications when it opened"
  if [ -n "$(where "$REC_SIGN")" ]; then
    mark; tapText "$REC_SIGN"; waitlog "notifications asked" 15 && { sleep 2; shot record-asks-notifications
      tapText "Allow" && waitlog "notifications allowed" 10 && { sleep 1; shot record-notifications-allowed; }; }
    adb shell input keyevent KEYCODE_BACK; sleep 1
  else note "no record entry on home: the notification ask at the first tap was not tried"; fi
  adb shell pm grant "$PKG" android.permission.POST_NOTIFICATIONS > /dev/null 2>&1 || true
}

# ---- the language from the home page (3.10.2026): the tag in the head opens the list; a tap saves the language ----
lang() {
  # the app opens on the mountain (the redesign): the language is in "me", settings, language (R14); each language from
  # the list, and the app comes back in it, mirrored, with its fonts (LT1 to LT3, FT1)
  adb shell cmd locale set-app-locales "$PKG" --locales he > /dev/null 2>&1; sleep 3
  qa "--es qa.group none --es qa.trip none --es qa.mode auto --es qa.time 2026-12-01T13:35"; waitlog "trip none" 20
  rd_live_start lang
  shot lang-he-closed
  lang_sheet() { mark; qa "--es qa.redesign people:lang"; sleep 2; }
  lang_sheet; shot lang-he-open
  qa "--es qa.mode night"; sleep 2; shot lang-he-open-night
  qa "--es qa.mode auto"; adb shell input keyevent KEYCODE_BACK; sleep 1
  local pick
  for pick in "English:en" "Русский:ru" "ქართული:ka"; do
    local name=${pick%%:*} code=${pick#*:}
    lang_sheet
    mark; tapText "$name" && waitlog "lang set $code" 5 || fail "lang: $name was not set"
    # the screen comes back in the language: on the mountain again
    sleep 4; mark; qa "--es qa.redesign live"; seen "redesign live drawn" 30; sleep 2; shot "lang-$code-closed"
    lang_sheet; shot "lang-$code-open"
    [ "$code" = en ] && { qa "--es qa.mode night"; sleep 2; shot lang-en-open-night; qa "--es qa.mode auto"; sleep 1; }
    adb shell input keyevent KEYCODE_BACK; sleep 1
  done
  # "from the phone": back to the phone's language (the emulator's English); then the run goes on in Hebrew
  lang_sheet; mark; tapText "~^ტელეფონის მიხედვით" && waitlog "lang set auto" 5 && { sleep 4; qa "--es qa.redesign live"; seen "redesign live drawn" 30; shot lang-auto; }
  adb shell cmd locale set-app-locales "$PKG" --locales he > /dev/null 2>&1; sleep 3
  qa "--es qa.tab home"; sleep 1
}

# ---- the phone's own language, with no choice in the app (decision 47): Hebrew only on a phone set to Hebrew ----
# the emulator's whole system language changes (root, then the system restarts); a fresh install has no app choice
phone() {
  # root, to change the whole system's language; the emulator sometimes answers late, so a few tries
  local rooted="" r
  for r in 1 2 3 4; do adb root 2>&1 | grep -qE "restarting|already" && { rooted=1; break; }; sleep 4; adb wait-for-device; done
  if [ -z "$rooted" ]; then fail "no root: the phone's language not tested"; adb shell am start -W -n "$ACT" > /dev/null; return; fi
  sleep 3; adb wait-for-device
  adb uninstall "$PKG" > /dev/null; adb install -r -g "$APK" > /dev/null || { fail "reinstall"; return; }
  # the notifications question covered the home page on the first open (runs 96, 97): granted outright, as in the rest
  adb shell pm grant "$PKG" android.permission.POST_NOTIFICATIONS > /dev/null 2>&1 || true
  # no language chosen in the app: the system keeps an app's choice across a quick reinstall (the run set Hebrew at its
  # start), and this part runs on an emulator of its own, with no "from the phone" before it (3.10.2026)
  local _cl _got=""
  for _cl in 1 2 3 4 5; do
    adb shell cmd locale set-app-locales "$PKG" > /dev/null 2>&1; sleep 2
    _got=$(adb shell cmd locale get-app-locales "$PKG" 2>&1 | tr -d '\r')
    echo "$_got" | grep -qE 'are \[[^]]' || break
  done
  echo "$_got" | grep -qE 'are \[[^]]' && fail "phone: the app's language is still chosen after the clear ($_got)" || note "phone: the app's language is cleared ($_got)"
  local loc
  for loc in he-IL ru-RU ka-GE en-US; do
    adb shell setprop persist.sys.locale "$loc"; adb shell setprop ctl.restart zygote
    sleep 5; adb wait-for-device
    local i; for i in $(seq 1 60); do [ "$(adb shell getprop sys.boot_completed | tr -d '\r')" = 1 ] && break; sleep 2; done; sleep 10
    # after the restart the whole system starts again, and is busy well past "booted": run 37484751167 opened the app
    # at a load of 40 (the system's own UI skipped 721 frames), its window did not get the focus within 5 s, and the
    # system called it not responding. Wait until the load settles. The load is a one-minute average that decays towards
    # the emulator's own idle load of about 7.5: from about 37 right after the restart it is 24 after about 35 s and 16
    # after 75 s (run 37598203276). Waiting for "below 8" (added 6.10.2026) never came true in time and cost 100 s a
    # language, which took this part from 4 minutes to 10 (the runs from a419686 on); "below 16" still hit its 75 s cap
    # twice (9 minutes). Below 24 (60% of the load that failed), up to 45 s; the seconds waited are noted, to tune it
    local load="" waited=0; for i in $(seq 1 15); do load=$(adb shell cat /proc/loadavg 2> /dev/null | cut -d' ' -f1 | tr -d '\r')
      awk -v l="${load:-99}" 'BEGIN { exit !(l < 24) }' && break; sleep 3; waited=$((waited + 3)); done
    kill "$LOGCAT" 2> /dev/null; logcat_on # the restart dropped the log stream
    note "system language asked $loc (load $load after ${waited} s): $(adb shell getprop persist.sys.locale | tr -d '\r'), the system says $(adb shell am get-config 2> /dev/null | grep -m1 -oE '^config: [^ ]+' | tr -d '\r')"
    # the system may still be coming back from the restart (its "booted" flag outlives it): start the app until it answers
    local opened=""
    for i in 1 2 3; do
      mark; adb shell am start -W -n "$ACT" --es qa.tab home --es qa.trip none --es qa.mode auto > /dev/null 2>&1
      seen "trip none" 30 && { opened=1; break; }; sleep 5
    done
    [ -z "$opened" ] && fail "the app did not open on a phone in $loc"
    sleep 3; shot "phone-$loc"
    tail -n +"$((MARK + 1))" "$OUT/logcat.txt" | grep -m1 "SkiQa.*language " | sed 's/.*SkiQa[^:]*: /  app: /' | tee -a "$OUT/summary.txt"
    # the screen reader of the test can be slow to come back after the restart: a few tries
    local want="When do you fly?" got=""; [ "$loc" = he-IL ] && want="מתי טסים?"
    for i in 1 2 3 4 5; do got=$(where "$want"); [ -n "$got" ] && break
      # a system question over the page (notifications), in the phone's language: answered, and looked at again
      local w xy; for w in "Allow" "יש אישור" "Разрешить" "დაშვება"; do xy=$(where "$w"); [ -n "$xy" ] && { tap $xy; break; }; done
      sleep 2; done
    [ -n "$got" ] && note "a phone in $loc: ${want}" || fail "a phone in $loc does not show '$want'"
  done
  adb unroot > /dev/null 2>&1; sleep 3; adb wait-for-device
  adb shell cmd locale set-app-locales "$PKG" --locales he > /dev/null 2>&1; sleep 2
  adb shell am start -W -n "$ACT" > /dev/null # the app running again, for whatever comes next
}

# ---- the run view (13.3, the site's T1 to T4): the sign and the panel, the profile that moves the dot, a swipe to the
# next run, a lift's panel, the list of runs with the filters, and English (map/RunSheet.kt) ----
runview() {
  local up="$((W * 7 / 100)) $((H * 90 / 100)) $((W * 7 / 100)) $((H * 50 / 100)) 500" xy
  adb shell am force-stop "$PKG"; sleep 1; mark
  adb shell "am start -W -n $ACT --es qa.tab map --es qa.time 2027-01-12T11:00 --es qa.stats off" > /dev/null
  waitlog "scene ready" 120 && waitlog "shadow ready" 120
  mark; qa "--es qa.run 'Tatra 2'"; waitlog "selected Tatra 2" 20; sleep 3; shot run-head
  mark; tapText "הצגת כל הפרטים" && waitlog "panel open" 5 && { sleep 1.5; shot run-panel; }
  # the profile: a finger along it moves the dot on the mountain. Often already on the screen; a scroll can fling past
  # it (5.10.2026), so look first, then a short scroll at a time
  xy=$(where "מיקום לאורך המסלול, מלמעלה למטה")
  local k; for k in 1 2; do [ -n "$xy" ] && break; drag $((W * 7 / 100)) $((H * 80 / 100)) $((W * 7 / 100)) $((H * 60 / 100)) 600; sleep 1; xy=$(where "מיקום לאורך המסלול, מלמעלה למטה"); done
  if [ -n "$xy" ]; then set -- $xy; mark; drag $((W / 8)) "$2" $((W * 5 / 8)) "$2" 900; waitlog "profile scrub Tatra 2" 5; sleep 1.5; shot run-profile
  else fail "no elevation profile"; fi
  # round 20: how the profile is worked out, behind the (i); "what's ahead" as three numbers, then the videos
  tapText "איך זה חושב" && sleep 1 && shot run-profile-info
  drag $up; sleep 1; shot run-ahead
  drag $up; sleep 1; shot run-videos
  # the next run: a swipe across the sign (as on the site, to the left is the next one)
  xy=$(where "~^המסלול הבא: "); if [ -n "$xy" ]; then set -- $xy; mark; drag $((W * 3 / 4)) "$2" $((W / 6)) "$2" 300; waitlog "selected " 10 && { sleep 3; shot run-next; }; else fail "no step to the next run"; fi
  # a lift's panel (round 20: no connections in the run's panel): from the meeting point's "on the map"
  mark; qa "--es qa.run none --es qa.tab meet/158744075b/0930/20270111"; waitlog "meet ready" 15; sleep 1.5
  for i in 1 2 3 4 5; do xy=$(where "לראות במפת המסלולים"); [ -n "$xy" ] && break; drag $up; sleep 1; done
  mark; tapText "לראות במפת המסלולים" && waitlog "lift open" 10 && { sleep 3; shot lift-panel; drag $up; sleep 1; shot lift-panel-runs; }
  # the list of all runs, and the filters (Back closes the lift's panel first)
  adb shell input keyevent KEYCODE_BACK; sleep 1; qa "--es qa.run none"; sleep 2
  mark; tapText "כל המסלולים" && waitlog "run list open" 5 && { sleep 1.5; shot run-list; }
  mark; tapText "אדום" && waitlog "filter red off" 5 && { sleep 2; shot run-list-no-red; }
  mark; tapText "אדום" && waitlog "filter red on" 5
  drag $up; sleep 1; shot run-list-runs
  for i in 1 2 3 4; do xy=$(where "Sadzele 1"); [ -n "$xy" ] && break; drag $up; sleep 1; done
  mark; tapText "Sadzele 1" && waitlog "selected Sadzele 1" 10 && { sleep 3; shot run-from-list; }
  # a run's link from the site, while the app is open (A-31): the same app comes forward on that run
  # (every link opens on the mountain now, the run chosen there: Pini, 24.11.2026); in the debug build the mountain
  # opens only when asked, so the live mountain is opened over home first
  qa "--es qa.run none --es qa.tab home"; sleep 2; mark; qa "--es qa.redesign open"; sleep 1; qa "--es qa.redesign live"
  seen "redesign live drawn" 60; qa "--es qa.redesign season:off"; sleep 1
  mark; adb shell "am start -W -a android.intent.action.VIEW -d 'https://gudauri-ski-trip.vercel.app/?utm_source=app&utm_medium=share#map/run/Tatra%201' -p $PKG" > /dev/null
  waitlog "redesign link pick:Tatra 1" 15 && waitlog "redesign live framed Tatra 1" 75 && { sleep 3; shot run-link; }
  # English: the same panel, left to right
  adb shell cmd locale set-app-locales "$PKG" --locales en > /dev/null 2>&1; sleep 3
  adb shell am force-stop "$PKG"; sleep 1; mark
  adb shell "am start -W -n $ACT --es qa.tab map --es qa.time 2027-01-12T11:00 --es qa.stats off" > /dev/null
  waitlog "scene ready" 120 && waitlog "shadow ready" 120
  mark; qa "--es qa.run 'Tatra 2'"; waitlog "selected Tatra 2" 20; sleep 3; shot run-head-en
  mark; tapText "Show all the details" && waitlog "panel open" 5 && { sleep 1.5; shot run-panel-en; drag $up; sleep 1; shot run-profile-en; }
  adb shell cmd locale set-app-locales "$PKG" --locales he > /dev/null 2>&1; sleep 3
  qa "--es qa.run none --es qa.tab home"; sleep 1
}

# ---- the lift status (13.4, the site's S1 to S3): no report, an old one, a fresh one (status/LiftStatus.kt) ----
status() {
  local up="$((W * 7 / 100)) $((H * 85 / 100)) $((W * 7 / 100)) $((H * 45 / 100)) 400"
  # no report, out of season: the home's board sleeps under the snow (S3), and a tap opens the snowy signs over the map
  adb shell am force-stop "$PKG"; sleep 1; mark
  adb shell "am start -W -n $ACT --es qa.tab home --es qa.trip none --es qa.mode auto --es qa.group none --es qa.time 2026-10-03T11:00 --es qa.status none" > /dev/null
  waitlog "status pinned none" 30; waitlog "scene ready" 120
  sleep 2; drag $up; sleep 1; shot status-home-asleep
  # round 20: the board on home is switched off and does not open anything; the map's bar opens the snowy signs.
  # The steps after it are on the map, as when the board still led there
  mark; qa "--es qa.tab map --es qa.sheet on"; waitlog "status board snowy" 10 && { sleep 2; shot status-snowy; drag $up; sleep 1; shot status-snowy-below; }
  # in season, a report two hours old: no current information, and the map as it is
  mark; qa "--es qa.sheet off --es qa.time 2027-01-12T11:00 --es qa.status stale"; waitlog "status pinned stale" 10; sleep 2; shot status-stale-bar
  mark; tapText "אין מידע עדכני על הרכבלים" && waitlog "status board snowy" 10 && { sleep 2; shot status-stale-board; }
  # a fresh one: the bar counts the open lifts (S1); on the mountain closed lifts grey and dashed, closed runs dashed
  mark; qa "--es qa.sheet off --es qa.status fresh"; waitlog "status on map" 10; sleep 2.5; shot status-live-map
  # from above: closed lifts and runs grey and dashed, and chairs moving on the open lifts (A-35, the site's)
  mark; qa "--es qa.mapview 2d"; waitlog "overview fit" 60; sleep 2.5; burst status-live-top 2 0.8
  qa "--es qa.mapview 3d"; sleep 1
  # the board (S2): its rows flip in, what changed since the last look, and "only what's open for me"
  mark; tapText "~מתוך 12" && waitlog "status board live" 10 && { burst status-board-flip 3 0.2; sleep 1.5; shot status-board; }
  drag $up; sleep 1; shot status-board-below
  mark; tapText "רק מה שפתוח בשבילי" && waitlog "for me on" 5 && { sleep 0.8; shot status-forme; }
  adb shell input keyevent KEYCODE_BACK; sleep 2; shot status-forme-map
  # home: the board without its snow, and how many lifts are open
  qa "--es qa.forme off --es qa.tab home"; sleep 2; drag $up; sleep 1; shot status-home-live
  # left to right (the language change starts the screen again, so the run's time and report go again)
  adb shell cmd locale set-app-locales "$PKG" --locales en > /dev/null 2>&1; sleep 3
  qa "--es qa.time 2027-01-12T11:00 --es qa.status fresh --es qa.tab map --es qa.sheet on"; sleep 2.5; shot status-en
  qa "--es qa.status none --es qa.sheet off"; sleep 0.5; qa "--es qa.sheet on"; sleep 2; shot status-en-snowy
  adb shell cmd locale set-app-locales "$PKG" --locales he > /dev/null 2>&1; sleep 3
  qa "--es qa.sheet off --es qa.tab home"; sleep 1
}

# ---- where am I (round 19, decision 58): the short explanation, then the dot on made-up locations (the shared test
# points, tools/fixtures/location-m7.json). The log says only the state, never the place (m-7) ----
geo() { adb emu geo fix "$2" "$1" > /dev/null 2>&1; } # geo <lat> <lon>: the emulator's GPS
locate() {
  local perm="android.permission.ACCESS_FINE_LOCATION" coarse="android.permission.ACCESS_COARSE_LOCATION"
  adb shell am force-stop "$PKG"; adb shell pm revoke "$PKG" "$perm" 2> /dev/null; adb shell pm revoke "$PKG" "$coarse" 2> /dev/null
  adb shell cmd location set-location-enabled true 2> /dev/null; sleep 1; mark
  adb shell "am start -W -n $ACT --es qa.tab map --es qa.trip none --es qa.time 2027-01-12T11:00" > /dev/null
  waitlog "scene ready" 120; sleep 2; shot locate-off
  # without a permission, the explanation comes before the phone asks; "not now" leaves the button off
  tapText "איפה אני" && { sleep 1.5; shot locate-ask; tapText "לא עכשיו"; sleep 1; }
  adb shell pm grant "$PKG" "$perm"; adb shell pm grant "$PKG" "$coarse"
  geo 42.482631 44.483401; sleep 1
  mark; tapText "איפה אני" && waitlog "where on precise" 10
  # Tatra 2, accurate: the dot snaps to the run, and the camera comes to it
  waitlog "where run Tatra 2" 30 && { sleep 3; shot locate-run; }
  # up the Goodaura gondola: the lift on the third reading in a row (the phone reads every 2 seconds, so 4 between)
  mark; geo 42.480067 44.493006; sleep 4; geo 42.480492 44.493044; sleep 4; geo 42.480916 44.493085; sleep 4; geo 42.481341 44.493127
  waitlog "where lift Goodaura" 20 && { sleep 2; shot locate-lift; }
  # in the village, away from the runs; and far away, outside the mountain
  mark; geo 42.470395 44.49234; waitlog "where free" 20 && { sleep 2; shot locate-free; }
  mark; geo 41.7151 44.8271; waitlog "where outside" 20 && { sleep 1.5; shot locate-outside; }
  # from above, back on Tatra 2
  mark; geo 42.482631 44.483401; waitlog "where run Tatra 2" 20
  qa "--es qa.mapview 2d"; waitlog "overview fit" 60; sleep 2.5; shot locate-top
  qa "--es qa.mapview 3d"; sleep 1.5
  # with a run's panel open, the button sits above it
  mark; qa "--es qa.run 'Tatra 1'"; waitlog "selected Tatra 1" 15 && { sleep 2.5; shot locate-panel; adb shell input keyevent KEYCODE_BACK; sleep 1; }
  # off: nothing is left of it
  mark; tapText "איפה אני" && waitlog "where off" 10 && { sleep 1; shot locate-off-again; }
  # English, on Tatra 2
  adb shell cmd locale set-app-locales "$PKG" --locales en > /dev/null 2>&1; sleep 3
  mark; qa "--es qa.tab map"; sleep 2; tapText "Where am I" && waitlog "where run Tatra 2" 20 && { sleep 2.5; shot locate-en; }
  adb shell cmd locale set-app-locales "$PKG" --locales he > /dev/null 2>&1; sleep 3
  # approximate only (Android 12's choice; revoking restarts the app): a big circle, no run, and "precise location"
  adb shell pm revoke "$PKG" "$perm"; sleep 1; mark
  adb shell "am start -W -n $ACT --es qa.tab map --es qa.trip none --es qa.time 2027-01-12T11:00" > /dev/null
  waitlog "scene ready" 120; sleep 2
  mark; tapText "איפה אני" && waitlog "where on approximate" 10 && { geo 42.482631 44.483401; waitlog "where approx" 30 && { sleep 2.5; shot locate-approx; }; }
  adb shell pm grant "$PKG" "$perm"
  dayrec_steps
}

# ---- the ski day's recorder (decision 76, docs/ARCHITECTURE.md m-8): the service, the log, the cut day. Made-up places
# on the emulator's GPS; the app's log says counts and states, never a place (condition 1). It runs inside the "locate"
# part, which already has the permission and the GPS steps (a new part would need the workflow's list) ----
dayrec_walk() { # dayrec_walk <n>: n readings a second apart, walking down Tatra 2 (the shared test points)
  local i lat=42.482631 lon=44.483401
  for i in $(seq 1 "$1"); do
    geo "$(awk -v a=$lat -v i=$i 'BEGIN { printf "%.6f", a - i * 0.00004 }')" "$(awk -v a=$lon -v i=$i 'BEGIN { printf "%.6f", a + i * 0.00002 }')"; sleep 1
  done
}
# the recorder service is not among the running services of the app (it has really gone, not only logged its end)
dayrec_service_gone() { ! adb shell dumpsys activity services "$PKG" 2> /dev/null | grep -q "DayRecService"; }

dayrec_steps() {
  local perm="android.permission.ACCESS_FINE_LOCATION" coarse="android.permission.ACCESS_COARSE_LOCATION"
  adb shell pm grant "$PKG" android.permission.POST_NOTIFICATIONS > /dev/null 2>&1 || true
  adb shell pm grant "$PKG" "$perm"; adb shell pm grant "$PKG" "$coarse"
  adb shell cmd location set-location-enabled true 2> /dev/null
  adb shell am force-stop "$PKG"; sleep 1; geo 42.482631 44.483401
  mark; adb shell "am start -W -n $ACT --es qa.tab map --es qa.trip none --es qa.time 2027-01-12T11:00 --es qa.dayrec wipe" > /dev/null
  waitlog "scene ready" 120
  # the capability is the site's data (resorts.json lists "dayrec" for Gudauri since the reference tool merged): the entry shows
  qa "--es qa.dayrec feature"; waitlog "dayrec feature true" 10
  # a day: a tap starts the service (a notification stays), the readings go to the file, and the Stop button ends it
  qa "--es qa.dayrec start"; waitlog "dayrec start result Started" 10 && waitlog "dayrec start$" 20
  dayrec_walk 8
  adb shell cmd statusbar expand-notifications; sleep 2; shot dayrec-notification
  # the app in the background and the screen off: the recording goes on (the wake lock), a hole of a few seconds is only a hole
  adb shell cmd statusbar collapse; adb shell input keyevent KEYCODE_HOME; sleep 1
  dayrec_walk 5
  adb shell input keyevent KEYCODE_SLEEP; sleep 1; dayrec_walk 8; adb shell input keyevent KEYCODE_WAKEUP; adb shell wm dismiss-keyguard 2> /dev/null; sleep 1
  mark; adb shell cmd statusbar expand-notifications; sleep 2
  tapText "עצירה" && waitlog "dayrec stop user" 15
  adb shell cmd statusbar collapse; sleep 1
  # the day's analysis is written beside the log before the service goes (the network and the numbers load on the phone)
  waitlog "dayrec result written" 90
  qa "--es qa.dayrec report"; waitlog "dayrec day points=" 10
  local line; line=$(tail -n +"$((MARK + 1))" "$OUT/logcat.txt" | grep -m1 "SkiQa.*dayrec day points=" | sed 's/.*dayrec day //')
  note "dayrec day 1: $line"
  local pts; pts=$(sed -n 's/^points=\([0-9]*\).*/\1/p' <<< "$line")
  { [ -n "$pts" ] && [ "$pts" -ge 12 ]; } || fail "the recorded day has too few points: '$line'"
  grep -q "cut=false end=user" <<< "$line" || fail "the day did not end by the user's tap: '$line'"
  grep -q "result=true" <<< "$line" || fail "the day has no analysis result beside it: '$line'"
  grep -q "speed=0 " <<< "$line" && note "dayrec: the emulator gives no speed (fine)"
  # a whole recorded day of the reference tool's test values, through the analysis on the phone (the packaged numbers and
  # terrain, the same code as the unit tests): the counts have to be the ones the tool wrote down
  local fx; fx="$(cd "$(dirname "$0")/../../.." && pwd)/tools/fixtures"
  adb push "$fx/dayrec-logs/full_day.jsonl" "/sdcard/Android/data/$PKG/files/replay.jsonl" > /dev/null
  qa "--es qa.dayrec replay"; waitlog "dayrec replay analysis=" 180
  local rep want; rep=$(tail -n +"$((MARK + 1))" "$OUT/logcat.txt" | grep -m1 "SkiQa.*dayrec replay analysis=" | sed 's/.*dayrec replay //')
  want=$(python3 -c "import json,sys; c=json.load(open('$fx/dayrec-cases.json')); s=[x for x in c['cases'] if x['name']=='full_day'][0]['expected']['final']['stats']; print('descents=%d lifts=%d' % (s['descents'], s['lifts']))")
  note "dayrec replay: $rep"
  grep -q "$want" <<< "$rep" || fail "the replayed day differs from the reference ($want): '$rep'"
  grep -q "moments=true" <<< "$rep" || fail "the replayed day has no moments beside it: '$rep'"
  # the screens of the day (round 29), in the test build: the entry on home and the map, the end of the day, "my days"
  local did; did=$(tail -n +"$((MARK + 1))" "$OUT/logcat.txt" | grep -m1 "SkiQa.*dayrec replay id " | sed 's/.*dayrec replay id //' | tr -d '\r ')
  qa "--es qa.tab home --es qa.time 2027-01-12T11:00"; sleep 3; shot dayrec-home
  qa "--es qa.tab map"; sleep 5; shot dayrec-map-entry
  if [ -n "$did" ]; then
    qa "--es qa.tab days/$did"; sleep 6; shot dayrec-day
    drag 540 1900 540 600 400; sleep 1; shot dayrec-day-timeline
    qa "--es qa.tab days"; sleep 3; shot dayrec-days
    # the example day (never counted): a whole day with the story over it, and the timeline
    qa "--es qa.tab days/sample"; sleep 8; shot dayrec-sample
    drag 540 1900 540 600 400; sleep 1; shot dayrec-sample-timeline
    # the day again on the 3D map: the dot goes along the line (the shared 3D map needs its scene first)
    qa "--es qa.tab days/sample/replay"; sleep 12; shot dayrec-replay
    tapText "הפעלה" && { sleep 4; shot dayrec-replay-play; }
  else fail "the replayed day has no id to open"; fi
  qa "--es qa.dayrec wipe"
  # the phone killed the app in the middle of a day: the file stays cut, and the next opening goes on with it
  qa "--es qa.dayrec start"; waitlog "dayrec start result Started" 10; dayrec_walk 6
  adb shell am force-stop "$PKG"; sleep 2
  mark; adb shell "am start -W -n $ACT --es qa.tab map --es qa.trip none --es qa.dayrec report" > /dev/null
  waitlog "scene ready" 120
  tail -n +"$((MARK + 1))" "$OUT/logcat.txt" | grep "SkiQa.*dayrec day" | grep -q "cut=true" || fail "the killed day is not found cut"
  qa "--es qa.dayrec resume"; waitlog "dayrec resume result Started" 10; dayrec_walk 5
  qa "--es qa.dayrec stop"; waitlog "dayrec stop user" 15
  qa "--es qa.dayrec report"; waitlog "dayrec day points=" 10
  tail -n +"$((MARK + 1))" "$OUT/logcat.txt" | grep "SkiQa.*dayrec day" | grep -q "resumes=1" || fail "the day that was gone on with has no resume line"
  # a day that is not gone on with is closed by the next opening (reason crash_recovery)
  qa "--es qa.dayrec start"; waitlog "dayrec start result Started" 10; dayrec_walk 4
  adb shell am force-stop "$PKG"; sleep 2
  mark; adb shell "am start -W -n $ACT --es qa.tab map --es qa.trip none --es qa.dayrec finish" > /dev/null
  waitlog "dayrec stop crash_recovery" 60
  # only the approximate location: no recording, and the answer says why
  adb shell pm revoke "$PKG" "$perm"; sleep 1; mark
  adb shell "am start -W -n $ACT --es qa.tab map --es qa.trip none --es qa.dayrec start" > /dev/null
  waitlog "dayrec start result NeedPrecise" 60
  # the same answer by the entry on home: a screen that says what is in the way, with the way to the settings (not a toast)
  qa "--es qa.tab home"; sleep 3; tapText "$REC_SIGN" && { sleep 2; shot dayrec-blocked; adb shell input keyevent KEYCODE_BACK; sleep 1; }
  adb shell pm grant "$PKG" "$perm"
  # the live screen (round 29): the map under the numbers, then the signal-lost message when the readings stop for a while
  qa "--es qa.tab home"; sleep 3
  if [ -n "$(where "$REC_SIGN")" ]; then
    tapText "$REC_SIGN"; sleep 2
    for w in "המשך" "כל היום"; do [ -n "$(where "$w")" ] && { tapText "$w"; sleep 3; }; done
    sleep 1; shot dayrec-live-search # before the first reading: the numbers breathe
    # the counter goes by the tap whatever the GPS does (13.11.2026, Pini's phone: nothing moved while it waited for a first reading)
    uidump; c1=$(grep -oE 'text="[^"]*[0-9]:[0-9]{2}[^"]*"' "$OUT/ui.xml" | head -1); sleep 4; uidump; c2=$(grep -oE 'text="[^"]*[0-9]:[0-9]{2}[^"]*"' "$OUT/ui.xml" | head -1)
    note "live counter: '$c1' then '$c2'"; { [ -n "$c1" ] && [ "$c1" != "$c2" ]; } || fail "the live counter did not count (first '$c1', then '$c2')"
    dayrec_walk 4; sleep 2; shot dayrec-live
    # the sensors' callbacks arrive on the recorder's own thread (qa/system-boundaries.md): the emulator simulates the accelerometer,
    # so a quiet phone, a blow of about 5 g and quiet again are fed while recording. A handler that touched something of the main
    # thread would crash here (the run's errors.txt fails on it); the blow's window written to the log is the proof it ran (a note
    # only if the emulator did not deliver it, as its sensor batching differs from phone to phone)
    mark
    for g in 9.8 9.8 49 9.8 9.8; do adb emu sensor set acceleration "0:0:$g" > /dev/null 2>&1; sleep 1; done
    adb emu sensor set gyroscope "0.3:0.2:0.1" > /dev/null 2>&1; sleep 7
    waitlog "dayrec blow window written" 20 || note "the emulator did not deliver a blow (no window written): the sensor handler ran quietly, nothing crashed"
    # the choice at the top of the screen: the same recording goes on, the service applies the switch (Diag logs it) and the choice shows
    tapText "ירידה אחת" && { waitlog "dayrec mode run applied" 10; dayrec_walk 3; shot dayrec-live-one; }
    tapText "כל היום" && { waitlog "dayrec mode day applied" 10; dayrec_walk 3; }
    sleep 24; shot dayrec-live-weak
    # Stop in the notification while the live screen is open (13.11.2026, Pini: "Stop in the notification does not stop"): the service
    # stops, and the screen goes to the day that ended instead of staying on a counter that goes on
    adb shell cmd statusbar expand-notifications; sleep 3; shot dayrec-notification
    if tapText "עצירה"; then
      waitlog "dayrec stop user" 15 || fail "Stop in the notification did not stop the recording"
      sleep 4; dayrec_service_gone || fail "the recorder service is still running after Stop in the notification"
      adb shell cmd statusbar collapse; sleep 6; shot dayrec-live-stopped-outside
      [ -n "$(where '~^(היום של[יך]|הקלטה בלי ירידות)$')" ] || fail "after Stop in the notification the live screen did not go to the day that ended"
    else
      adb shell cmd statusbar collapse; fail "no Stop button in the recording's notification"
      [ -n "$(where 'סיום')" ] && { tapText "סיום"; sleep 3; }
    fi
  fi
  qa "--es qa.dayrec wipe"
}

# ---- the weather by altitude (round 19, m-6): the app's own answers (qa.weather: fresh, stale, none), never the site ----
weather() {
  local up="$((W * 7 / 100)) $((H * 85 / 100)) $((W * 7 / 100)) $((H * 40 / 100)) 500"
  adb shell am force-stop "$PKG"; sleep 1; mark
  # during the trip, ski day 2 of 4: "today on the mountain" under the pass, with the lift status inside it
  adb shell "am start -W -n $ACT --es qa.tab home --es qa.group none --es qa.mode auto --es qa.time 2027-01-12T10:00 --es qa.status none --es qa.weather fresh" > /dev/null
  waitlog "weather pinned fresh" 30; qa "--es qa.trip '$TRIP_HE'"; waitlog "trip set" 20; sleep 2
  drag $up; sleep 1; shot weather-today
  drag $up; sleep 1; shot weather-today-below
  # a live report: Sadzele and Kudebi say MTA's word instead of the estimate
  qa "--es qa.status fresh"; waitlog "status pinned fresh" 10; sleep 2; shot weather-today-live
  # an old forecast, and none
  qa "--es qa.status none --es qa.weather stale"; waitlog "weather pinned stale" 10; sleep 2; shot weather-today-stale
  qa "--es qa.weather none"; waitlog "weather pinned none" 10; sleep 2; shot weather-today-none
  # before the trip: the ski days once the first is in the forecast; the last ones say when they open
  qa "--es qa.time 2026-12-29T10:00 --es qa.weather fresh"; waitlog "weather pinned fresh" 10; sleep 1
  qa "--es qa.tab home"; sleep 2; drag $up; sleep 1; shot weather-ahead
  # the map: the button beside "all runs", the list in a sheet, and the three points on the mountain
  # (the map's scene was already made at start, behind home: no "scene ready" comes again)
  qa "--es qa.time 2027-01-12T10:00 --es qa.weather fresh --es qa.tab map"; sleep 4; shot weather-map-buttons
  mark; tapText "מזג אוויר" && waitlog "weather layer on fresh" 10 && { sleep 1.5; shot weather-map-sheet; }
  adb shell input keyevent KEYCODE_BACK; sleep 2.5; shot weather-map-pins
  qa "--es qa.mapview 2d"; waitlog "overview fit" 60; sleep 2.5; shot weather-map-top
  qa "--es qa.mapview 3d"; sleep 1.5
  mark; tapText "מזג אוויר" && waitlog "weather layer off" 10
  # the run's panel: the conditions at its top and bottom, after the details
  mark; qa "--es qa.run 'Tatra 2'"; waitlog "selected Tatra 2" 20; sleep 2
  mark; tapText "הצגת כל הפרטים" && waitlog "panel open" 5 && { sleep 1.5; for i in 1 2 3 4; do [ -n "$(where "התנאים במסלול")" ] && break; drag $up; sleep 1; done; shot weather-run; }
  adb shell input keyevent KEYCODE_BACK; sleep 1
  # English
  adb shell cmd locale set-app-locales "$PKG" --locales en > /dev/null 2>&1; sleep 3
  qa "--es qa.time 2027-01-12T10:00 --es qa.weather fresh --es qa.tab home"; sleep 2; drag $up; sleep 1; shot weather-today-en
  # the new language starts the app again with its last intent (the run): no run, so the buttons show
  qa "--es qa.tab map --es qa.run none"; waitlog "selected none" 20; sleep 3; mark; tapText "Weather" && waitlog "weather layer on" 10 && { sleep 1.5; shot weather-map-sheet-en; }
  adb shell cmd locale set-app-locales "$PKG" --locales he > /dev/null 2>&1; sleep 3
}

# ---- the redesign POC: the painted mountain (decision 85; in every build since the store version, behind BuildConfig.REDESIGN) ----
# The mountain opens only when asked (qa.redesign open), so no other part sees it. adb has one finger, so a pinch cannot
# be made: the free view is set as a pinch leaves it (qa.redesign view:<zoom>,<x>,<y>), and every touch is a real one, at
# the place the screen says the run is drawn now (qa.redesign spot:<run>). The bug of 0.1.573: after a pinch, a touch
# picked another run.
rd_touch() { # rd_touch <run>: touch <run> where it is drawn now; the screen must choose it
  # (it answers once the view is still: after the shelf's way back, on a slow emulator, up to half a minute)
  mark; qa "--es qa.redesign 'spot:$1'"; waitlog "redesign spot $1" 40 || return 1
  local xy; xy=$(tail -n +"$((MARK + 1))" "$OUT/logcat.txt" | grep "SkiQa.*redesign spot $1" | tail -1 | sed 's/.*redesign spot .* \([0-9]*\) \([0-9]*\)$/\1 \2/')
  case "$xy" in *none*|*spot*|"") fail "redesign: no place to touch $1"; return 1 ;; esac
  mark; tap $xy; waitlog "redesign chosen $1" 10
}
rd_back() { mark; adb shell input keyevent KEYCODE_BACK; waitlog "redesign cleared" 10; sleep 1; }
# the same on the live model: where its line is drawn now (qa.redesign spot:<run>), a real tap, chosen; and let go
rd_live_touch() { # rd_live_touch <run>
  # before the season the first touch only closes the countdown (Pini's bug, 25.11.2026): close it first
  qa "--es qa.redesign season:off"; sleep 1
  mark; qa "--es qa.redesign 'spot:$1'"; waitlog "redesign live spot $1" 20 || return 1
  local xy; xy=$(tail -n +"$((MARK + 1))" "$OUT/logcat.txt" | grep "SkiQa.*redesign live spot $1" | tail -1 | sed 's/.*redesign live spot .* \([0-9]*\) \([0-9]*\)$/\1 \2/')
  case "$xy" in *none*|*spot*|"") fail "redesign: no place on the live model to touch $1"; return 1 ;; esac
  mark; tap $xy; waitlog "redesign live chosen $1" 10
}
rd_live_back() { mark; qa "--es qa.redesign unpick"; waitlog "redesign live unpicked" 10; sleep 1; }
# the redesign's parts (each in a job of its own, about 15 minutes): the frame helpers, and a part's way into the live
# model as the first part leaves it (the app opened on the painted mountain, the live model drawn, the season off)
rd_drawn() { seen "redesign live drawn" 25 || true; sleep 4; }
rd_settled() { seen "redesign live drawn" 6 || true; sleep 2; }
# each area of the redesign once, for the reviewer's pass (large text, night): open, settle, shoot, close; a miss is no failure
rd_areas() { # rd_areas <prefix>
  local open close name wait
  # the list on its own descriptor: adb shell reads standard input and would eat the rest of it. A fourth field: a log
  # line the area writes once it is up (the village loads its picture); "tab:<name>" opens a page of the app (my days),
  # and the mountain is opened again after it
  while IFS='|' read -r name open close wait <&3; do
    [ -z "$name" ] && continue
    mark
    # a page of the app opens under the mountain in the emulator's build: the mountain closes first
    case "$open" in tab:*) qa "--es qa.redesign close"; sleep 1; mark; qa "--es qa.redesign day --es qa.tab ${open#tab:}" ;; *) qa "--es qa.redesign $open" ;; esac
    if [ -n "$wait" ]; then waitlog "$wait" 30 || note "rd_areas: $name did not log '$wait'"; sleep 1.5; else sleep 1; rd_settled; fi
    shot "redesign-$1-$name"
    # the pins stand on the picture, which is never mirrored: in Hebrew too the ticket office (x 304 of 390) is on the
    # right half (Modifier.offset mirrored them, the review of 25.11)
    # (the app logs where each pin really landed and where it was meant to be; a pin may slide to stay on the screen,
    # never more than its own width, so 250 px apart is a pin on the wrong building)
    if [ "$name" = village ]; then
      local bad; bad=$(tail -n +"$((MARK + 1))" "$OUT/logcat.txt" | sed -n 's/.*redesign village pin \(.*\) at \([0-9-]*\) of [0-9]* wanted \([0-9-]*\).*/\1|\2|\3/p' \
        | awk -F'|' '{ d = $2 - $3; if (d < 0) d = -d; n++; if (d > 250) print $1 " at " $2 " wanted " $3 } END { if (!n) print "none" }')
      if [ "$bad" = none ]; then fail "redesign: the village logged no pin"; elif [ -n "$bad" ]; then fail "redesign: a village pin is not on its place: $bad"; fi
    fi
    case "$close" in
      home) qa "--es qa.tab home"; sleep 2; mark; qa "--es qa.redesign open"; sleep 1; qa "--es qa.redesign live"; seen "redesign live drawn" 30; qa "--es qa.redesign season:off" ;;
      *) qa "--es qa.redesign $close" ;;
    esac
    sleep 1.2
  done 3<<'AREAS'
me|people:me|people:off
settings|people:settings|people:off
lang|people:lang|people:off
about|people:about|people:off
group|people:group|people:off
meet|meet|meet:off
lifts|lifts|lifts:off
weather|weather|lifts:off
trip|trip|trip:off
skipass|skipass|skipass:off
season|season|season:off
days|tab:days|home|redesign days
village|village|village:off|redesign village open
AREAS
}
rd_prep() { # before a part's first touch: the load settled (up to a minute), and no system box over the screen
  local load="" i; for i in $(seq 1 20); do load=$(adb shell cat /proc/loadavg 2> /dev/null | cut -d' ' -f1 | tr -d '\r')
    awk -v l="${load:-99}" 'BEGIN { exit !(l < 12) }' && break; sleep 3; done; note "$1: load $load"
  uidump && unblock || true
}
rd_live_start() {
  rd_prep "$1"
  adb shell am force-stop "$PKG"; sleep 1; mark
  adb shell "am start -W -n $ACT --es qa.tab home --es qa.mode auto --es qa.redesign open" > /dev/null
  waitlog "redesign ready" 75; sleep 3
  mark; qa "--es qa.mode day --es qa.redesign live"; waitlog "redesign live open" 15
  waitlog "redesign live drawn" 60 || fail "$1: the live model drew nothing but the clear colour"
  mark; qa "--es qa.redesign season:off"; waitlog "redesign season closed" 10
  sleep 3; uidump && unblock || true
}


# The core (Pini, 25.11.2026: "לא צריך להגזים עם הבדיקות"): the app's main activity only, about 10 minutes, the part
# every push runs. The app starts and the mountain draws; a tap on a run opens its sheet; the village; me; and a
# recording started and stopped. Every other part stays, by hand.
core() {
  adb shell pm grant "$PKG" android.permission.POST_NOTIFICATIONS > /dev/null 2>&1 || true
  adb shell pm grant "$PKG" android.permission.ACCESS_FINE_LOCATION; adb shell pm grant "$PKG" android.permission.ACCESS_COARSE_LOCATION
  adb shell cmd location set-location-enabled true 2> /dev/null
  rd_live_start core
  adb shell pidof "$PKG" > /dev/null || fail "core: the app is not running after the start"
  rd_settled; shot core-mountain
  # a real tap on a run's line: chosen, its sheet up
  if rd_live_touch "Tatra 2"; then sleep 2; shot core-run; else fail "core: a tap on Tatra 2 did not choose it"; fi
  rd_live_back
  # the village
  mark; qa "--es qa.redesign village"; if waitlog "redesign village open" 20; then sleep 1.5; shot core-village; else fail "core: the village did not open"; fi
  mark; qa "--es qa.redesign village:off"; sleep 1
  # me (nobody signed in)
  mark; qa "--es qa.group none --es qa.redesign people:me"; if waitlog "redesign people me" 15; then rd_settled; shot core-me; else fail "core: me did not open"; fi
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  # a recording: the live screen, started, a few readings down Tatra 2, stopped (the debug build shows the day's screens
  # on the mountain only once asked: qa.redesign day)
  mark; qa "--es qa.mode day --es qa.redesign day"; sleep 1
  mark; qa "--es qa.mode day --es qa.stats off --es qa.tab day"; waitlog "redesign rec open" 20 || fail "core: the live screen did not open"
  mark; qa "--es qa.dayrec start"; waitlog "dayrec start result Started" 20 || fail "core: the recording did not start"
  geo 42.482631 44.483401; dayrec_walk 6; sleep 4; shot core-rec
  mark; qa "--es qa.dayrec stop"; waitlog "dayrec stop user" 15 || fail "core: the recording did not stop"
  sleep 2; adb shell pidof "$PKG" > /dev/null || fail "core: the app is not running at the end"
}

redesign() {
  rd_prep redesign
  adb shell am force-stop "$PKG"; sleep 1; mark
  adb shell "am start -W -n $ACT --es qa.tab home --es qa.mode auto --es qa.redesign open" > /dev/null
  # a cold start on the emulator: the map's own shadows alone took 33 s in run 292, and the painted screen waits for them
  waitlog "redesign ready" 75; sleep 3; uidump && unblock || true; shot redesign-open
  # a run away from the close-up's side, on the whole mountain: the mountain rises above the sheet
  rd_touch "Kudebi 1" && { sleep 2.5; shot redesign-chosen; }; rd_back
  # a run of the Tatra side: the close-up picture comes in
  rd_touch "Tatra 2" && { sleep 2.5; shot redesign-closeup; }
  # back from the close-up: the whole mountain, and a touch there is right again
  rd_back; sleep 0.5; shot redesign-back
  rd_touch "Sportuli 1" && sleep 2; rd_back
  # zoomed in (as a pinch leaves it), a real drag, then a touch: the run under the finger
  mark; qa "--es qa.redesign view:2.2,180,520"; waitlog "redesign view zoom" 10; sleep 1; shot redesign-zoom
  drag $((W / 2)) $((H / 2)) $((W / 2 + W / 6)) $((H / 2 + H / 10)) 400; sleep 1; shot redesign-zoom-dragged
  rd_touch "Goodaura 1" && { sleep 2.5; shot redesign-zoom-chosen; }; rd_back
  mark; qa "--es qa.redesign view:2.6,300,300"; waitlog "redesign view zoom" 10; sleep 1
  rd_touch "Kikilo 1" && sleep 2; rd_back
  # day and night (the switch: day is the morning picture, night is night)
  qa "--es qa.mode day"; sleep 3; shot redesign-day
  # a chosen run by day (the lit corridor as on the board), and one moment of the choice held at 0, 150, 300, 600, 900 ms
  rd_touch "Tatra 2" && { sleep 2.5; shot redesign-day-chosen; }; rd_back
  for ms in 0 150 300 600 900; do
    qa "--es qa.redesign 'frame:Tatra 2,$ms'"; waitlog "redesign frame Tatra 2 $ms" 10; sleep 1; shot "redesign-moment-$ms"
  done
  rd_back
  qa "--es qa.mode night"; sleep 3; shot redesign-night
  rd_touch "Tatra 1" && { sleep 2.5; shot redesign-night-chosen; }; rd_back
  # phase B: the live model under the picture (the picture fades away over it), by day and night, a drag, and back
  mark; qa "--es qa.mode day --es qa.redesign live"; waitlog "redesign live open" 15
  waitlog "redesign live textures ok" 30 || fail "redesign: the live textures did not pass the designer's checks"
  waitlog "redesign live drawn" 30 || fail "redesign: the live model drew nothing but the clear colour"
  # part 2 (Q10): before the season the mountain opens on the count of days; the designer's frames are of the mountain itself
  mark; qa "--es qa.redesign season:off"; waitlog "redesign season closed" 10
  sleep 4; shot redesign-live
  # the designer's frames (design/handoff/2026-11-20-redesign-live/ref): the opening at the seven keys of 12 January
  # (the shadows are worked out off the GL thread, a few seconds on the emulator), then three free views
  # the intent that carries a command brings the activity back, and with it a new GL surface: the textures are decoded
  # again, so the frame waits for the model's next full draw (on a phone without that, the shadows' few seconds)
  # part 2's layers: a full draw when the intent brought a new surface (the emulator's), otherwise the frame already there
  for k in dawn:9.0 morning:10.6 noon:13.0 after:15.9 sunset:17.35 blue:18.3 night:22.0; do
    mark; qa "--es qa.redesign 'hour:${k#*:}'"; waitlog "redesign live hour" 10; rd_drawn; shot "redesign-live-open-${k%%:*}"
  done
  rd_look() { mark; qa "--es qa.redesign 'hour:$1'"; waitlog "redesign live hour" 10
    mark; qa "--es qa.redesign 'look:$2'"; waitlog "redesign live look" 10; rd_drawn; shot "redesign-live-$3"; }
  rd_look 15.9 "75,16,7100" east-after
  rd_look 13.0 "180,18,7100" north-noon
  rd_look 10.6 "0,22,2600,Tatra 2" close-morning
  rd_look 22.0 "0,22,2600,Tatra 2" close-night
  rd_look 13.0 "0,30,2200,@-420:4470" village-noon
  rd_look 10.6 "0,16,6617" open-again
  # a run chosen as a tap chooses it: the light down it, the framing, its sign on the top and the sheet (K10)
  mark; qa "--es qa.redesign 'pick:Tatra 2'"; waitlog "redesign live framed Tatra 2" 20; sleep 2; rd_drawn; shot redesign-live-chosen-sheet
  mark; qa "--es qa.redesign unpick"; waitlog "redesign live unpicked" 10; rd_drawn
  # Pini's 24.11 note: a chosen run whole, in the middle above the sheet, never on the sky (Kikilo 1 and Kobi too)
  for rk in "Kikilo 1" "Kobi"; do
    mark; qa "--es qa.redesign 'pick:$rk'"; waitlog "redesign live framed $rk" 30 || fail "redesign: $rk was not framed"
    sleep 2; rd_drawn; shot "redesign-live-chosen-${rk// /-}"
    mark; qa "--es qa.redesign unpick"; waitlog "redesign live unpicked" 10; mark; qa "--es qa.redesign front"; sleep 2; rd_drawn
  done
  # the moment of the choice on the live model held at 0, 150, 300, 600 and 900 ms (as phase A's frame:), each from
  # the opening view: the ring, the shade, the light down the run, the framing, the sign, then the sheet
  for ms in 0 150 300 600 900; do
    mark; qa "--es qa.redesign unpick"; waitlog "redesign live unpicked" 10
    mark; qa "--es qa.redesign 'look:0,16,6617'"; waitlog "redesign live look" 10
    mark; qa "--es qa.redesign 'moment:Tatra 2,$ms'"; waitlog "redesign live moment Tatra 2 $ms" 20 || fail "redesign: the live moment $ms was not held"
    waitlog "redesign live held $ms" 25 || fail "redesign: the held moment $ms was not drawn"; sleep 1; shot "redesign-live-moment-$ms"
  done
  mark; qa "--es qa.redesign unpick"; waitlog "redesign live unpicked" 10
  mark; qa "--es qa.redesign 'look:0,16,6617'"; waitlog "redesign live look" 10; rd_drawn
  # section 10: Kobi chosen from the opening turns to its side (through the east, about 1 s), then frames it; the sign
  # "Kobi side" stays after letting it go, and brings the front back
  mark; qa "--es qa.redesign 'pick:Kobi'"; waitlog "redesign live side kobi" 30 || fail "redesign: Kobi did not turn the camera to its side"
  waitlog "redesign live kobi sign true" 15 || fail "redesign: no Kobi side sign"
  waitlog "redesign live framed Kobi" 20; sleep .3; shot redesign-live-kobi-turned
  rd_drawn; shot redesign-live-kobi-close
  mark; qa "--es qa.redesign unpick"; waitlog "redesign live unpicked" 10; rd_drawn; shot redesign-live-kobi-sign
  mark; qa "--es qa.redesign front"; waitlog "redesign live front" 10
  waitlog "redesign live turned" 20 || fail "redesign: the turn back to the front did not end"
  seen "redesign live kobi sign false" 5 || fail "redesign: the sign did not bring the front back"
  rd_drawn; shot redesign-live-front
  drag $((W / 2)) $((H / 2)) $((W / 2 - W / 5)) $((H / 2)) 500; sleep 1.5; shot redesign-live-dragged
  # part 4b (K07): the bottom bar opens the shelf; by lift, then easy to hard, the next card, and a pick
  mark; qa "--es qa.redesign front"; waitlog "redesign live front" 10; waitlog "redesign live turned" 20
  mark; tapText "מסלולים" || qa "--es qa.redesign shelf"
  if waitlog "redesign shelf open" 15; then
    waitlog "redesign shelf center" 10 || fail "redesign: the shelf has no middle card"; rd_settled; shot redesign-shelf-lift
    mark; qa "--es qa.redesign shelf:sort:easy"; waitlog "redesign shelf sort easy" 10 || fail "redesign: the shelf's order did not change"
    rd_settled; shot redesign-shelf-easy
    mark; qa "--es qa.redesign shelf:next"; waitlog "redesign shelf center" 10 || fail "redesign: the next card did not come to the middle"; rd_settled; shot redesign-shelf-next
    # a tap on the mountain behind the open shelf picks nothing: no run card under the shelf (1.12.2026)
    # real touches (adb input, through the stage's own tap path, not the onChoose callback): a grid over the mountain, then a double tap
    mark; for xy in "0.30 0.25" "0.50 0.30" "0.70 0.35" "0.40 0.40" "0.60 0.22"; do set -- $xy; tap "$(awk "BEGIN{print int($W*$1)}")" "$(awk "BEGIN{print int($H*$2)}")"; sleep 0.4; done
    tap "$(awk "BEGIN{print int($W*0.5)}")" "$(awk "BEGIN{print int($H*0.3)}")"; tap "$(awk "BEGIN{print int($W*0.5)}")" "$(awk "BEGIN{print int($H*0.3)}")"; sleep 1.5
    if tail -n +"$((MARK + 1))" "$OUT/logcat.txt" | grep -E "SkiQa.*(redesign picture (tap|framed)|redesign live (chosen|framed))" > /dev/null; then fail "redesign: a real tap on the mountain while the shelf is open picked or framed a run"; fi
    rd_settled; shot redesign-shelf-tap
    mark; qa "--es qa.redesign shelf:sort:long"; sleep 1; rd_settled; shot redesign-shelf-long
    # tags sit on their run (dot on the line) and draw under the cards (2.12.2026): the next card puts a low run under the shelf
    mark; qa "--es qa.redesign shelf:next"; sleep 1; rd_settled; shot redesign-shelf-long-next
    # Pini's case: Tatra 1 in the middle, the pill on its own line (not a neighbour's), by difficulty and longest, then Tatra 2
    mark; qa "--es qa.redesign shelf:sort:easy"; sleep 1; mark; qa "--es qa.redesign shelf:to:Tatra_1"; sleep 2; rd_settled; shot redesign-shelf-tatra1-easy
    mark; qa "--es qa.redesign shelf:to:Tatra_2"; sleep 2; rd_settled; shot redesign-shelf-tatra2-easy
    mark; qa "--es qa.redesign shelf:sort:long"; sleep 1; mark; qa "--es qa.redesign shelf:to:Tatra_1"; sleep 2; rd_settled; shot redesign-shelf-tatra1-long
    mark; qa "--es qa.redesign shelf:sort:lift"; sleep 1
    # back (the system's, as Pini's swipe on 0.1.867) returns to the view before the shelf, the names on their places
    from=$(logline "redesign layer from" | sed 's/.*layer from //')
    mark; adb shell input keyevent KEYCODE_BACK
    # 25 s: on the emulator the mountain is drawn again after the shelf (textures, shadow, the band), up to 9 s at load 16
    if waitlog "redesign layer back" 25; then
      back=$(logline "redesign layer back" | sed 's/.*layer back //')
      [ "${back% drift*}" = "$from" ] || fail "redesign: back from the shelf did not return to the view before it ($from, now ${back% drift*})"
      [ "${back##* drift }" = "0" ] || fail "redesign: after back from the shelf the names sit ${back##* drift } px off their places"
      rd_settled; shot redesign-shelf-back
    else fail "redesign: back from the shelf did not return the view"; fi
  else fail "redesign: the shelf did not open"; fi
  # part 4b (K06): the runs from the top of Goodaura, and a pick from its sheet
  mark; qa "--es qa.redesign station:Goodaura"
  if waitlog "redesign station " 10; then rd_settled; shot redesign-station-goodaura
    mark; adb shell input keyevent KEYCODE_BACK
    if waitlog "redesign layer back" 25; then
      back=$(logline "redesign layer back" | sed 's/.*layer back //')
      [ "${back##* drift }" = "0" ] || fail "redesign: after back from the station the names sit ${back##* drift } px off their places"
      rd_settled; shot redesign-station-back
    else fail "redesign: back from the station did not return the view"; fi
  else fail "redesign: the sheet from the station did not open"; fi
  # the farthest pinch at the opening angle (Pini, 0.1.867: the mountain's cut edge over the sky), at dawn and at noon
  mark; qa "--es qa.redesign hour:7.2"; waitlog "redesign live hour" 10
  mark; qa "--es qa.redesign far"; waitlog "redesign live far" 10 && { rd_drawn; shot redesign-far-dawn; }
  mark; qa "--es qa.redesign hour:12"; waitlog "redesign live hour" 10; rd_drawn; shot redesign-far-noon
  # the far ground in detail (the designer's ring handoff, 25.11.2026): a low sun, the ridges' shade on the far
  # mountains; the shadow is worked out off the drawing thread, its time noted (the architect: 150 ms on a middling
  # phone, otherwise the outer ring has none)
  mark; qa "--es qa.redesign hour:16.4"; waitlog "redesign ring shadow" 20; rd_drawn; shot redesign-far-afternoon
  note "ring: $(logline 'redesign ring ready' | sed 's/.*ring ready //') triangles; shadow $(logline 'redesign ring shadow' | sed 's/.*ring shadow //'); band shadow $(logline 'redesign ring band shadow' | sed 's/.*band shadow //')"
  logline "redesign ring ready" | grep -q "relief true" || fail "redesign: the ring's relief map did not load"
  logline "redesign ring ready" | grep -q "band true" || fail "redesign: the band of the front seam did not load"
  # the front seam (the designer's step 4, Y03): the model's south edge from the front, close and from far, at noon and
  # in a low sun; the ground must go on as one, with no flat band and no line
  local sh; for sh in "12:noon" "16.4:afternoon"; do
    mark; qa "--es qa.redesign hour:${sh%%:*}"; waitlog "redesign live hour" 10
    mark; qa "--es qa.redesign 'look:0,22,2600,@-400:7300'"; waitlog "redesign live look" 10; rd_drawn; shot "redesign-seam-near-${sh#*:}"
    mark; qa "--es qa.redesign 'look:0,14,9000,@-400:7300'"; waitlog "redesign live look" 10; rd_drawn; shot "redesign-seam-far-${sh#*:}"
  done
  # and before step 4, the same two looks at noon (the architect's condition 4: the seam before and after)
  mark; qa "--es qa.redesign hour:12"; waitlog "redesign live hour" 10
  # the north edge too, from the north, close up (the architect's condition 5), and the frames on both: a slow turn of
  # 5 s each, with the seam and before it (the extra texture read), p50 and p99 noted, not a failure
  seam_frames() { # seam_frames <label>
    seen "redesign live drawn" 8; adb shell dumpsys gfxinfo "$PKG" reset > /dev/null 2>&1
    adb shell input swipe $((W * 3 / 10)) $((H / 3)) $((W * 7 / 10)) $((H / 3)) 5000
    local g; g=$(adb shell dumpsys gfxinfo "$PKG" 2>/dev/null | tr -d '\r')
    note "seam $1 frames: 50th $(sed -n 's/^50th percentile: //p' <<<"$g" | head -1), 99th $(sed -n 's/^99th percentile: //p' <<<"$g" | head -1)"
  }
  mark; qa "--es qa.redesign 'look:180,22,2600,@-400:-7300'"; waitlog "redesign live look" 10; rd_drawn; shot "redesign-seam-north-noon"
  mark; qa "--es qa.redesign 'look:0,14,9000,@-400:7300'"; waitlog "redesign live look" 10; rd_drawn; seam_frames after
  mark; qa "--es qa.redesign seam:off"; waitlog "redesign seam off" 30 || fail "redesign: the seam's before did not build"
  mark; qa "--es qa.redesign 'look:0,14,9000,@-400:7300'"; waitlog "redesign live look" 10; rd_drawn; seam_frames before
  mark; qa "--es qa.redesign 'look:0,22,2600,@-400:7300'"; waitlog "redesign live look" 10; rd_drawn; shot "redesign-seam-near-noon-before"
  mark; qa "--es qa.redesign 'look:0,14,9000,@-400:7300'"; waitlog "redesign live look" 10; rd_drawn; shot "redesign-seam-far-noon-before"
  mark; qa "--es qa.redesign 'look:180,22,2600,@-400:-7300'"; waitlog "redesign live look" 10; rd_drawn; shot "redesign-seam-north-noon-before"
  mark; qa "--es qa.redesign seam:on"; waitlog "redesign seam on" 30
  note "seam: $(logline 'redesign shadow total' | sed 's/.*shadow total //')"
  mark; qa "--es qa.redesign far"; waitlog "redesign live far" 10; rd_drawn
  # the frames with the far ground and without it (the architect's condition 7: relative, the emulator draws in software):
  # a slow turn for 5 s on each, counted from the mountain drawn again; noted, not a failure
  for rg in on off; do
    mark; qa "--es qa.redesign ring:$rg"; waitlog "redesign ring $rg" 10; seen "redesign live drawn" 8
    adb shell dumpsys gfxinfo "$PKG" reset > /dev/null 2>&1
    adb shell input swipe $((W * 3 / 10)) $((H / 3)) $((W * 7 / 10)) $((H / 3)) 5000
    gfx=$(adb shell dumpsys gfxinfo "$PKG" 2>/dev/null | tr -d '\r')
    note "ring $rg frames: $(sed -n 's/^Total frames rendered: //p' <<<"$gfx" | head -1) rendered, 50th $(sed -n 's/^50th percentile: //p' <<<"$gfx" | head -1), 90th $(sed -n 's/^90th percentile: //p' <<<"$gfx" | head -1), 99th $(sed -n 's/^99th percentile: //p' <<<"$gfx" | head -1)"
  done
  mark; qa "--es qa.redesign ring:on"; waitlog "redesign ring on" 10
  # (two intents back to back lost the turn's end on a busy emulator: let the first one's redraw settle, and give the turn longer)
  mark; qa "--es qa.redesign hour:off"; sleep 3; qa "--es qa.redesign front"; waitlog "redesign live turned" 40
  # the air of height changes the mountain too: at the opening, at noon, the picture without it and with it
  # (the architect's condition 6: no difference to see); the mean difference over the screen noted
  mark; qa "--es qa.redesign hour:12"; waitlog "redesign live hour" 10
  mark; qa "--es qa.redesign air:off"; waitlog "redesign air off" 10; rd_drawn; shot redesign-open-air-off
  mark; qa "--es qa.redesign air:on"; waitlog "redesign air on" 10; rd_drawn; shot redesign-open-air-on
  a=$(ls "$OUT"/shots/*-redesign-open-air-off.png | tail -1); b=$(ls "$OUT"/shots/*-redesign-open-air-on.png | tail -1)
  note "air of height at the opening: $(python3 -c "
from PIL import Image, ImageChops, ImageStat
x=Image.open('$a').convert('RGB'); y=Image.open('$b').convert('RGB'); d=ImageChops.difference(x,y)
m=ImageStat.Stat(d).mean; print('mean difference %.2f of 255, %.1f%% of pixels over 8' % (sum(m)/3, 100*sum(1 for p in d.convert('L').getdata() if p>8)/(d.width*d.height)))
" 2>/dev/null || echo 'not measured')"
  mark; qa "--es qa.redesign hour:off"; waitlog "redesign live hour" 10
  # part 4b (K08): the lenses, at noon (the sun) with a fresh report (open), and easy to hard; the sun as the suite has it (no sun: the sheet says so)
  mark; qa "--es qa.status fresh --es qa.redesign lens:sun"
  if waitlog "redesign lens sun" 20; then rd_settled; shot redesign-lens-sun; else fail "redesign: the sun lens did not draw"; fi
  mark; qa "--es qa.redesign lens:open"; waitlog "redesign lens open" 20 && { rd_settled; shot redesign-lens-open; } || fail "redesign: the open lens did not draw"
  mark; qa "--es qa.redesign lens:slope"; waitlog "redesign lens slope" 20 && { rd_settled; shot redesign-lens-slope; } || fail "redesign: the slope lens did not draw"
  mark; qa "--es qa.redesign lens:snow"; waitlog "redesign lens snow" 20 && { rd_settled; shot redesign-lens-snow; } || fail "redesign: the snow lens did not answer"
  mark; qa "--es qa.redesign lens:off --es qa.status none"; sleep 1
}

redesign3() {
  # the first part's second half, in a job of its own: from the village on
  rd_live_start redesign3
  # ש2 (W04): the mountain is one item for the screen reader, with the next and the previous run as its actions
  rd_settled; uidump; if grep -q 'content-desc="ההר\. מסלולים' "$OUT/ui.xml"; then note "screen reader: the mountain item is there"
  else fail "redesign: no mountain item for the screen reader (W04)"; fi
  # part 4b (K17): the village from the bottom bar, its picture, tags, pins and sheet, and back
  # the village's sign when it is on the screen, or the command (the sign may be under a sheet on a slow emulator)
  mark; if [ -n "$(where "הכפר")" ]; then tapText "הכפר"; else qa "--es qa.redesign village"; fi
  if waitlog "redesign village open" 20; then sleep 1.5; shot redesign-village
    mark; qa "--es qa.redesign village:full"; sleep 1; shot redesign-village-full
    # the games page (the UX pass: the cabin's row is gone; the menu's "משחקים" tile, opened by the hook); back to the mountain
    # (the emulator's build: the games are a page of their own; home and the mountain again by the commands)
    if qa "--es qa.tab games"; sleep 3; shot redesign-games-page; [ -n "$(where '~משחקים|איחוד כדורי')" ] || note "redesign: no games title on the page (see redesign-games-page)"; then qa "--es qa.tab home"; sleep 2
      mark; qa "--es qa.redesign open"; sleep 1; qa "--es qa.redesign live"; seen "redesign live drawn" 30; qa "--es qa.redesign season:off"; rd_settled
    else fail "redesign: the cabin's row was not in the village"; fi
    mark; qa "--es qa.redesign village:off"; sleep 1
  else fail "redesign: the village did not open"; fi
  # the completion round, part 2 (Q01 to Q03): the lifts without a report (today), then with one (two closed, their
  # tags on the mountain), and one lift
  mark; qa "--es qa.status none --es qa.redesign lifts"; rd_settled; shot redesign-lifts-none
  mark; qa "--es qa.status fresh --es qa.redesign lifts:off"; rd_settled; shot redesign-lifts-tags
  mark; qa "--es qa.redesign lifts"; rd_settled; shot redesign-lifts-live
  mark; qa "--es qa.redesign lift:Goodaura"; waitlog "redesign lift panel Goodaura" 10 || fail "redesign: the lift's panel did not open"
  rd_settled; shot redesign-lift-panel
  mark; qa "--es qa.redesign lifts:off --es qa.status none"; sleep 1
  # the light by the clock again (the frames above held an hour), so "night" below is night
  mark; qa "--es qa.redesign hour:off"; waitlog "redesign live hour off" 10
  # part 2 (Q04, Q05): the meeting point, where (the pins and the three spots), a flag on a lift's top (its drop and the
  # sheet), cleared with its undo, and at night
  mark; qa "--es qa.redesign meet"; waitlog "redesign meet where" 10 || fail "redesign: the meeting point did not open"
  rd_settled; shot redesign-meet-where
  # a real touch on a pin, not a command (ק10 of the review of 25.11): its tappable place is 44 and reads its station's name
  # a pin above the sheet (under it the sheet takes the touch): the first one in the screen's top half
  local pin; uidump; pin=$(python3 - "$OUT/ui.xml" "$H" <<'PY'
import re, sys
import xml.etree.ElementTree as ET
h = int(sys.argv[2])
for n in ET.parse(sys.argv[1]).iter("node"):
    d = n.get("content-desc") or ""; b = re.match(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", n.get("bounds") or "")
    if not b or n.get("clickable") != "true" or not re.search(r"Goodaura|Kudebi|Sadzele|Tatra|Soliko|Pirveli", d): continue
    x0, y0, x1, y1 = map(int, b.groups())
    if x1 - x0 < 200 and 250 < (y0 + y1) // 2 < h * 0.5: print((x0 + x1) // 2, (y0 + y1) // 2); break
PY
)
  if [ -z "$pin" ]; then fail "redesign: no station pin to touch"; else
    mark; adb shell input tap $pin
    waitlog "redesign meet set" 10 || fail "redesign: a touch on the pin did not set a meeting ($pin)"
    mark; qa "--es qa.redesign meet:clear"; waitlog "redesign meet cleared" 10; sleep .5
  fi
  mark; qa "--es qa.redesign meet:lift:Goodaura"; waitlog "redesign meet set" 10 || fail "redesign: no flag on Goodaura's top"
  rd_settled; shot redesign-meet-set
  mark; qa "--es qa.redesign meet:share"; waitlog "redesign meet image file" 20 || fail "redesign: the meeting point's picture was not written"
  seen "redesign meet image file clean" 5 || fail "redesign: the meeting point's picture has a place in it"
  rd_settled; shot redesign-meet-share
  mark; qa "--es qa.redesign meet:share:off"; sleep .8
  mark; qa "--es qa.redesign meet:clear"; waitlog "redesign meet cleared" 10 || fail "redesign: the meeting point did not clear"
  rd_settled; shot redesign-meet-cleared
  mark; qa "--es qa.mode night --es qa.redesign meet:preset:end"; waitlog "redesign meet set" 10 || fail "redesign: the end of day spot did not set"
  rd_settled; shot redesign-meet-set-night
  mark; qa "--es qa.mode auto --es qa.redesign meet:off"; waitlog "redesign meet closed" 10; sleep 1
  # a meeting point's link from the site (Pini, 25.11.2026: never the old screen): the app comes forward on the mountain,
  # the meeting point open on that station
  mark; adb shell "am start -W -a android.intent.action.VIEW -d 'https://gudauri-ski-trip.vercel.app/?utm_source=app&utm_medium=share#meet/158744075b/0930/20270111' -p $PKG" > /dev/null
  waitlog "redesign link meet:station:158744075b" 15 || fail "redesign: the meeting point's link did not reach the mountain"
  if waitlog "redesign meet set 158744075b" 20; then rd_settled; shot redesign-meet-link; else fail "redesign: the meeting point's link did not open on its station"; fi
  seen "meet ready" 2 && fail "redesign: the meeting point's link opened the old screen"
  mark; qa "--es qa.redesign meet:clear"; waitlog "redesign meet cleared" 10; qa "--es qa.redesign meet:off"; waitlog "redesign meet closed" 10; sleep 1
  # a group's meetup today on the plain mountain (the flag from the phone's copy), then gone
  mark; qa "--es qa.redesign meet:flag"; waitlog "redesign meet flag" 10 || fail "redesign: no group flag"
  rd_settled; shot redesign-meet-group-flag
  mark; qa "--es qa.redesign meet:flag:off"; sleep .5
  # part 2 (Q07, Q08): "your trip" over the mountain: the empty card and its calendar, then the pass, swapped and torn
  mark; qa "--es qa.trip none"; sleep .5
  mark; qa "--es qa.redesign trip"; waitlog "redesign trip open empty" 10 || fail "redesign: the empty trip did not open"; rd_settled; shot redesign-trip-empty
  mark; qa "--es qa.redesign trip:cal"; waitlog "redesign trip calendar" 10; rd_settled; shot redesign-trip-calendar
  # the calendar after two taps (the way out and back: the range, the ski days with their dots and the summary line)
  mark; qa "--es qa.redesign cal:tap:2027-01-10"; waitlog "redesign trip calendar tap 2027-01-10" 10
  mark; qa "--es qa.redesign cal:tap:2027-01-15"; waitlog "redesign trip calendar tap 2027-01-15" 10; rd_settled; shot redesign-trip-calendar-range
  mark; qa "--es qa.redesign trip:off"; sleep .5
  mark; qa "--es qa.trip '$TRIP_HE'"; waitlog "trip set" 20
  mark; qa "--es qa.redesign trip"; waitlog "redesign trip open pass" 10 || fail "redesign: the trip pass did not open"; rd_settled; shot redesign-trip-pass
  mark; qa "--es qa.redesign trip:swap"; rd_settled; shot redesign-trip-return
  mark; qa "--es qa.redesign trip:tear"; rd_settled; shot redesign-trip-torn
  mark; qa "--es qa.mode night --es qa.redesign trip"; rd_settled; shot redesign-trip-night
  mark; qa "--es qa.mode auto --es qa.redesign trip:off"; sleep .5
  # part 5 (T09): the full form, from "edit": both cards, the number in place, ski days outside the trip, delete armed,
  # the night, and the return gone (one line, "add the return"); nothing is saved
  mark; qa "--es qa.redesign trip:form"; waitlog "redesign trip form edit" 10 || fail "redesign: the trip form did not open"; rd_settled; shot redesign-trip-form
  mark; qa "--es qa.redesign form:num"; sleep 1.5; shot redesign-trip-form-number
  adb shell input keyevent 4; sleep 1
  mark; qa "--es qa.redesign form:skiOut"; waitlog "redesign trip form ski outside" 10; sleep 1; shot redesign-trip-form-error
  mark; qa "--es qa.redesign form:arm"; waitlog "redesign trip delete armed" 10; sleep 1; shot redesign-trip-form-delete
  mark; qa "--es qa.mode night --es qa.redesign form:noRet"; rd_settled; shot redesign-trip-form-night
  mark; qa "--es qa.mode auto --es qa.redesign trip:off"; sleep .5
  # part 2 (Q09): the ski pass over the mountain, for the trip's four days, a child, and two weeks
  mark; qa "--es qa.redesign skipass"; waitlog "redesign skipass open" 10 || fail "redesign: the ski pass did not open"; rd_settled; shot redesign-skipass
  mark; qa "--es qa.redesign skipass:child"; waitlog "redesign skipass child" 10; rd_settled; shot redesign-skipass-child
  mark; qa "--es qa.redesign skipass:days:9"; waitlog "redesign skipass days 9" 10; rd_settled; shot redesign-skipass-9
  mark; qa "--es qa.mode night --es qa.redesign skipass:adult"; rd_settled; shot redesign-skipass-night
  mark; qa "--es qa.mode auto --es qa.redesign skipass:off"; sleep .5
  # part 2 (Q10): before the season, no report: the count of days, its sheet (the trip, the ski pass), and closed to the pill
  mark; qa "--es qa.status none --es qa.redesign season"; waitlog "redesign season shown" 10 || fail "redesign: the season count did not show"; rd_settled; shot redesign-season
  mark; qa "--es qa.mode night --es qa.redesign season"; rd_settled; shot redesign-season-night
  mark; qa "--es qa.mode auto --es qa.redesign season:off"; waitlog "redesign season closed" 10; rd_settled; shot redesign-season-pill
  # part 3 (R01 to R15, design/handoff/2026-11-23-redesign-people): the people over the mountain, with the pretend
  # server's group; an admin first (the account), then a guest in it, then nobody
  mark; qa "--es qa.group admin --es qa.redesign people:me"; waitlog "redesign people me account 1" 15 || fail "redesign: me (an account) did not open"; rd_settled; shot redesign-me
  mark; qa "--es qa.redesign people:settings"; waitlog "redesign people settings" 10; rd_settled; shot redesign-settings
  mark; qa "--es qa.redesign people:lang"; waitlog "redesign people lang" 10; rd_settled; shot redesign-language
  mark; qa "--es qa.redesign people:about"; waitlog "redesign people about" 10; rd_settled; shot redesign-about
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  mark; qa "--es qa.redesign people:group"; waitlog "redesign people group flights" 15 || fail "redesign: the group did not open on its flights"; rd_settled; shot redesign-group-flights
  for t in meetups scores members; do
    mark; qa "--es qa.redesign people:tab:$t"; waitlog "redesign people group $t" 10 || fail "redesign: the group's $t did not show"; sleep 1.5; shot "redesign-group-$t"
  done
  mark; qa "--es qa.mode night --es qa.redesign people:tab:meetups"; rd_settled; shot redesign-group-night
  mark; qa "--es qa.mode auto --es qa.redesign people:off"; waitlog "redesign people closed" 10
  # part 6 (U01, U03, U07 to U09, U11): the reminders' sheet before the phone's question, the notifications off, and the
  # group with no signal, a change refused, never kept and loading (the emulator's switches; its phone allows notifications)
  # the group opens on its own tab once the group is read (a moment after the sheet); only then the meetups tab
  mark; qa "--es qa.redesign people:group"; waitlog "redesign people group" 15; sleep 3
  mark; qa "--es qa.redesign people:tab:meetups"; waitlog "redesign people group meetups" 10 || fail "redesign: the meetups tab did not open"
  mark; qa "--es qa.redesign people:notifask"; waitlog "redesign edge notif ask" 10 || fail "redesign: the reminders sheet did not open"; sleep 1.5; shot redesign-edge-notif-ask
  tapText "לא עכשיו" || adb shell input keyevent 4; sleep 1
  mark; qa "--es qa.redesign people:notifoff"; waitlog "redesign edge notif off" 10 || fail "redesign: the notifications-off line did not show"; sleep 1; shot redesign-edge-notif-off
  mark; qa "--es qa.redesign people:notifon"; sleep .5
  mark; qa "--es qa.redesign people:edge:offline"; waitlog "redesign edge group offline" 10 || fail "redesign: the group's no-signal line did not show"; sleep 1; shot redesign-edge-group-offline
  mark; qa "--es qa.redesign people:edge:refused"; waitlog "redesign edge group refused" 10 || fail "redesign: the refused line did not show"; sleep 1; shot redesign-edge-group-refused
  mark; qa "--es qa.redesign people:edge:never"; waitlog "redesign edge group never saved" 10 || fail "redesign: the never-kept group did not show"; sleep 1; shot redesign-edge-group-never
  mark; qa "--es qa.redesign people:edge:loading"; sleep 1.5; shot redesign-edge-loading
  mark; qa "--es qa.redesign people:edge:off"; sleep .5
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  # U12: the consent to record the games, in the settings
  mark; qa "--es qa.redesign people:settings"; waitlog "redesign edge replay" 10 || fail "redesign: the replay consent box did not show"
  adb shell input swipe 540 1700 540 500 400; sleep 1; shot redesign-edge-replay
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  # U05: no signal on the mountain (the switch shows it without cutting the emulator's own network): in the season, with
  # no live report, the pill says "no recent information · no signal"
  mark; qa "--es qa.time 2027-01-12T10:00 --es qa.status stale --es qa.redesign net:off"; waitlog "redesign edge net off" 10 || fail "redesign: the no-signal switch did not take"; rd_settled; shot redesign-edge-offline-pill
  mark; qa "--es qa.status none --es qa.redesign net:auto"; sleep 1
  mark; qa "--es qa.redesign people:invite"; waitlog "redesign people invite" 15 || fail "redesign: the invite did not open"; rd_settled; shot redesign-invite
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  # completion part 5 (T01, T04 to T08), the admin's seed: a new group, the member's menu and the red rows, name and
  # dates, deleting the account (armed), the licences and one licence's text
  mark; qa "--es qa.redesign people:new"; waitlog "redesign people new" 10; rd_settled; shot redesign-new-group
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  mark; qa "--es qa.redesign people:group"; waitlog "redesign people group" 15; qa "--es qa.redesign people:tab:members"; waitlog "redesign people group members" 10
  mark; qa "--es qa.redesign people:menu"; waitlog "redesign people member menu" 10 || fail "redesign: the member's menu did not open"; sleep 1.5; shot redesign-member-menu
  mark; qa "--es qa.redesign people:closemenu"; sleep 1; qa "--es qa.redesign people:arm:remove"; waitlog "redesign people armed rm:" 10; sleep 1; shot redesign-member-remove
  mark; qa "--es qa.redesign people:namedates"; waitlog "redesign people name dates" 10; sleep 1.5; shot redesign-name-dates
  mark; qa "--es qa.redesign people:closemenu"; sleep 1; qa "--es qa.redesign people:arm:leave"; waitlog "redesign people armed leave" 10; sleep 1; shot redesign-leave-armed
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  mark; qa "--es qa.redesign people:delete"; waitlog "redesign people delete" 10; rd_settled; shot redesign-delete
  if tapText "מחיקת החשבון שלי"; then waitlog "redesign people delete armed" 10 && { sleep 1; shot redesign-delete-armed; }; fi
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  mark; qa "--es qa.redesign people:licenses"; waitlog "redesign people licenses" 10; rd_settled; shot redesign-licenses
  mark; qa "--es qa.redesign people:license:karantina"; waitlog "redesign people license karantina" 10 || fail "redesign: a licence's text did not show"; sleep 1; shot redesign-license-text
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  # T02, T03 with nobody signed in: "I'm already in the group" on the seeded code
  mark; qa "--es qa.group invited --es qa.redesign people:join:KZBQRM"; waitlog "redesign people join" 15; rd_settled; shot redesign-join
  mark; qa "--es qa.redesign people:reclaim"; waitlog "redesign people reclaim" 15 || fail "redesign: the reclaim list did not show"; rd_settled; shot redesign-reclaim
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  # T10: all the places near Goodaura's bottom station
  mark; qa "--es qa.redesign lift:Goodaura"; waitlog "redesign lift panel Goodaura" 15
  mark; qa "--es qa.redesign places:bottom"; waitlog "redesign places" 10 && { sleep 1.5; shot redesign-places; }
  mark; qa "--es qa.redesign lifts:off"; sleep 1
  mark; qa "--es qa.group member --es qa.redesign people:me"; waitlog "redesign people me guest" 15 || fail "redesign: me (a guest) did not open"; rd_settled; shot redesign-me-guest
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  mark; qa "--es qa.group none --es qa.redesign people:me"; waitlog "redesign people me nobody" 15 || fail "redesign: me (nobody) did not open"; rd_settled; shot redesign-me-nobody
  mark; qa "--es qa.redesign people:signin"; waitlog "redesign people signin" 10; rd_settled; shot redesign-signin
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  mark; qa "--es qa.redesign people:gate"; waitlog "redesign people gate" 10; rd_settled; shot redesign-gate
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  # row 18 of docs/QA.md section 5: the reminder opens the new design (Redesign.link), never today's home
  mark; qa "--es qa.redesign people:off"; sleep 1
  mark; qa "--es qa.remind next"; waitlog "reminder shown" 15 && { adb shell cmd statusbar expand-notifications
    for _ in 1 2 3 4 5 6; do [ -n "$(where "~בעוד רבע שעה")" ] && break; sleep 1; done; sleep 0.5; shot redesign-reminder
    mark; tapText "~בעוד רבע שעה" && { sleep 3; shot redesign-from-reminder
      { for _k in 1 2 3 4 5 6 7 8; do [ -n "$(where '~ימים למפגש|שליחה בוואטסאפ')" ] && break; sleep 2; done; [ -n "$(where '~ימים למפגש|שליחה בוואטסאפ')" ]; } || fail "redesign: the reminder did not open the new design (the meetup bar and sheet)"; } || adb shell cmd statusbar collapse; }
  # first-run hints v2 (HN00 to HN12): the emulator build has no timer, so a tap is the next hint and back closes them all
  # (the draining ring cannot be shot). The village pair first (it opens with the village sheet), then the mountain's six.
  # the mountain must be bare for the hints: the meeting sheet, the lifts and the season sheet closed first
  mark; qa "--es qa.redesign people:off"; sleep 1
  mark; qa "--es qa.redesign meet:off"; waitlog "redesign meet closed" 10; qa "--es qa.redesign lifts:off"; qa "--es qa.redesign season:off"; sleep 1
  mark; qa "--es qa.redesign village"; waitlog "redesign village open" 20; sleep 1
  mark; qa "--es qa.redesign hint:reset"; waitlog "redesign hint step trip" 15 && { sleep 1; shot redesign-hint-village-trip; }
  mark; tap $((W / 2)) $((H / 2)); waitlog "redesign hint step group" 10 && { sleep 1; shot redesign-hint-village-group; }
  mark; adb shell input keyevent 4; waitlog "redesign hint done hints_village" 10 || note "hints: the village pair did not close"
  mark; qa "--es qa.redesign village:off"; sleep 1
  # the mountain's six, one shot each
  mark; qa "--es qa.redesign hint:reset"; waitlog "redesign hint step run" 25 && { sleep 1; shot redesign-hint-1-run; }
  for id in find rec village mode me; do
    mark; tap $((W / 2)) $((H / 2)); waitlog "redesign hint step $id" 10 && { sleep 1; shot "redesign-hint-$id"; } || note "hints: no step $id"
  done
  mark; tap $((W / 2)) $((H / 2)); waitlog "redesign hint done hints_mountain" 10 || fail "redesign: the last hint did not end the sequence"
  # one in the night, one in English
  mark; qa "--es qa.mode night --es qa.redesign hint:reset"; waitlog "redesign hint step run" 25 && { sleep 1; shot redesign-hint-night; }
  mark; adb shell input keyevent 4; waitlog "redesign hint done hints_mountain" 10; qa "--es qa.mode auto"; sleep 1
  adb shell cmd locale set-app-locales "$PKG" --locales en > /dev/null 2>&1; sleep 3
  mark; qa "--es qa.redesign hint:reset"; waitlog "redesign hint step run" 25 && { sleep 1; shot redesign-hint-en; }
  mark; adb shell input keyevent 4; waitlog "redesign hint done hints_mountain" 10
  # P.25: before the season the top pill's lifts part is the wait ring; a tap opens the season sheet (the countdown tile is gone)
  mark; qa "--es qa.status none"; sleep 2; rd_settled; shot redesign-season-pill
  if [ -n "$(where '~days to opening')" ]; then
    mark; tapText "~days to opening"; waitlog "redesign season tile sheet" 10 && { rd_settled; shot redesign-season-sheet-tile; }
  else note "the top pill's wait ring was not on the screen"; fi
  mark; qa "--es qa.redesign season:off"; waitlog "redesign season closed" 10
  sleep 3; uidump && unblock || true
}


# The core (Pini, 25.11.2026: "לא צריך להגזים עם הבדיקות"): the app's main activity only, about 10 minutes, the part
# every push runs. The app starts and the mountain draws; a tap on a run opens its sheet; the village; me; and a
# recording started and stopped. Every other part stays, by hand.
core() {
  adb shell pm grant "$PKG" android.permission.POST_NOTIFICATIONS > /dev/null 2>&1 || true
  adb shell pm grant "$PKG" android.permission.ACCESS_FINE_LOCATION; adb shell pm grant "$PKG" android.permission.ACCESS_COARSE_LOCATION
  adb shell cmd location set-location-enabled true 2> /dev/null
  rd_live_start core
  adb shell pidof "$PKG" > /dev/null || fail "core: the app is not running after the start"
  rd_settled; shot core-mountain
  # a real tap on a run's line: chosen, its sheet up
  if rd_live_touch "Tatra 2"; then sleep 2; shot core-run; else fail "core: a tap on Tatra 2 did not choose it"; fi
  rd_live_back
  # the village
  mark; qa "--es qa.redesign village"; if waitlog "redesign village open" 20; then sleep 1.5; shot core-village; else fail "core: the village did not open"; fi
  mark; qa "--es qa.redesign village:off"; sleep 1
  # me (nobody signed in)
  mark; qa "--es qa.group none --es qa.redesign people:me"; if waitlog "redesign people me" 15; then rd_settled; shot core-me; else fail "core: me did not open"; fi
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  # a recording: the live screen, started, a few readings down Tatra 2, stopped (the debug build shows the day's screens
  # on the mountain only once asked: qa.redesign day)
  mark; qa "--es qa.mode day --es qa.redesign day"; sleep 1
  mark; qa "--es qa.mode day --es qa.stats off --es qa.tab day"; waitlog "redesign rec open" 20 || fail "core: the live screen did not open"
  mark; qa "--es qa.dayrec start"; waitlog "dayrec start result Started" 20 || fail "core: the recording did not start"
  geo 42.482631 44.483401; dayrec_walk 6; sleep 4; shot core-rec
  mark; qa "--es qa.dayrec stop"; waitlog "dayrec stop user" 15 || fail "core: the recording did not stop"
  sleep 2; adb shell pidof "$PKG" > /dev/null || fail "core: the app is not running at the end"
}

redesign() {
  rd_prep redesign
  adb shell am force-stop "$PKG"; sleep 1; mark
  adb shell "am start -W -n $ACT --es qa.tab home --es qa.mode auto --es qa.redesign open" > /dev/null
  # a cold start on the emulator: the map's own shadows alone took 33 s in run 292, and the painted screen waits for them
  waitlog "redesign ready" 75; sleep 3; uidump && unblock || true; shot redesign-open
  # a run away from the close-up's side, on the whole mountain: the mountain rises above the sheet
  rd_touch "Kudebi 1" && { sleep 2.5; shot redesign-chosen; }; rd_back
  # a run of the Tatra side: the close-up picture comes in
  rd_touch "Tatra 2" && { sleep 2.5; shot redesign-closeup; }
  # back from the close-up: the whole mountain, and a touch there is right again
  rd_back; sleep 0.5; shot redesign-back
  rd_touch "Sportuli 1" && sleep 2; rd_back
  # zoomed in (as a pinch leaves it), a real drag, then a touch: the run under the finger
  mark; qa "--es qa.redesign view:2.2,180,520"; waitlog "redesign view zoom" 10; sleep 1; shot redesign-zoom
  drag $((W / 2)) $((H / 2)) $((W / 2 + W / 6)) $((H / 2 + H / 10)) 400; sleep 1; shot redesign-zoom-dragged
  rd_touch "Goodaura 1" && { sleep 2.5; shot redesign-zoom-chosen; }; rd_back
  mark; qa "--es qa.redesign view:2.6,300,300"; waitlog "redesign view zoom" 10; sleep 1
  rd_touch "Kikilo 1" && sleep 2; rd_back
  # day and night (the switch: day is the morning picture, night is night)
  qa "--es qa.mode day"; sleep 3; shot redesign-day
  # a chosen run by day (the lit corridor as on the board), and one moment of the choice held at 0, 150, 300, 600, 900 ms
  rd_touch "Tatra 2" && { sleep 2.5; shot redesign-day-chosen; }; rd_back
  for ms in 0 150 300 600 900; do
    qa "--es qa.redesign 'frame:Tatra 2,$ms'"; waitlog "redesign frame Tatra 2 $ms" 10; sleep 1; shot "redesign-moment-$ms"
  done
  rd_back
  qa "--es qa.mode night"; sleep 3; shot redesign-night
  rd_touch "Tatra 1" && { sleep 2.5; shot redesign-night-chosen; }; rd_back
  # phase B: the live model under the picture (the picture fades away over it), by day and night, a drag, and back
  mark; qa "--es qa.mode day --es qa.redesign live"; waitlog "redesign live open" 15
  waitlog "redesign live textures ok" 30 || fail "redesign: the live textures did not pass the designer's checks"
  waitlog "redesign live drawn" 30 || fail "redesign: the live model drew nothing but the clear colour"
  # part 2 (Q10): before the season the mountain opens on the count of days; the designer's frames are of the mountain itself
  mark; qa "--es qa.redesign season:off"; waitlog "redesign season closed" 10
  sleep 4; shot redesign-live
  # the designer's frames (design/handoff/2026-11-20-redesign-live/ref): the opening at the seven keys of 12 January
  # (the shadows are worked out off the GL thread, a few seconds on the emulator), then three free views
  # the intent that carries a command brings the activity back, and with it a new GL surface: the textures are decoded
  # again, so the frame waits for the model's next full draw (on a phone without that, the shadows' few seconds)
  # part 2's layers: a full draw when the intent brought a new surface (the emulator's), otherwise the frame already there
  for k in dawn:9.0 morning:10.6 noon:13.0 after:15.9 sunset:17.35 blue:18.3 night:22.0; do
    mark; qa "--es qa.redesign 'hour:${k#*:}'"; waitlog "redesign live hour" 10; rd_drawn; shot "redesign-live-open-${k%%:*}"
  done
  rd_look() { mark; qa "--es qa.redesign 'hour:$1'"; waitlog "redesign live hour" 10
    mark; qa "--es qa.redesign 'look:$2'"; waitlog "redesign live look" 10; rd_drawn; shot "redesign-live-$3"; }
  rd_look 15.9 "75,16,7100" east-after
  rd_look 13.0 "180,18,7100" north-noon
  rd_look 10.6 "0,22,2600,Tatra 2" close-morning
  rd_look 22.0 "0,22,2600,Tatra 2" close-night
  rd_look 13.0 "0,30,2200,@-420:4470" village-noon
  rd_look 10.6 "0,16,6617" open-again
  # a run chosen as a tap chooses it: the light down it, the framing, its sign on the top and the sheet (K10)
  mark; qa "--es qa.redesign 'pick:Tatra 2'"; waitlog "redesign live framed Tatra 2" 20; sleep 2; rd_drawn; shot redesign-live-chosen-sheet
  mark; qa "--es qa.redesign unpick"; waitlog "redesign live unpicked" 10; rd_drawn
  # Pini's 24.11 note: a chosen run whole, in the middle above the sheet, never on the sky (Kikilo 1 and Kobi too)
  for rk in "Kikilo 1" "Kobi"; do
    mark; qa "--es qa.redesign 'pick:$rk'"; waitlog "redesign live framed $rk" 30 || fail "redesign: $rk was not framed"
    sleep 2; rd_drawn; shot "redesign-live-chosen-${rk// /-}"
    mark; qa "--es qa.redesign unpick"; waitlog "redesign live unpicked" 10; mark; qa "--es qa.redesign front"; sleep 2; rd_drawn
  done
  # the moment of the choice on the live model held at 0, 150, 300, 600 and 900 ms (as phase A's frame:), each from
  # the opening view: the ring, the shade, the light down the run, the framing, the sign, then the sheet
  for ms in 0 150 300 600 900; do
    mark; qa "--es qa.redesign unpick"; waitlog "redesign live unpicked" 10
    mark; qa "--es qa.redesign 'look:0,16,6617'"; waitlog "redesign live look" 10
    mark; qa "--es qa.redesign 'moment:Tatra 2,$ms'"; waitlog "redesign live moment Tatra 2 $ms" 20 || fail "redesign: the live moment $ms was not held"
    waitlog "redesign live held $ms" 25 || fail "redesign: the held moment $ms was not drawn"; sleep 1; shot "redesign-live-moment-$ms"
  done
  mark; qa "--es qa.redesign unpick"; waitlog "redesign live unpicked" 10
  mark; qa "--es qa.redesign 'look:0,16,6617'"; waitlog "redesign live look" 10; rd_drawn
  # section 10: Kobi chosen from the opening turns to its side (through the east, about 1 s), then frames it; the sign
  # "Kobi side" stays after letting it go, and brings the front back
  mark; qa "--es qa.redesign 'pick:Kobi'"; waitlog "redesign live side kobi" 30 || fail "redesign: Kobi did not turn the camera to its side"
  waitlog "redesign live kobi sign true" 15 || fail "redesign: no Kobi side sign"
  waitlog "redesign live framed Kobi" 20; sleep .3; shot redesign-live-kobi-turned
  rd_drawn; shot redesign-live-kobi-close
  mark; qa "--es qa.redesign unpick"; waitlog "redesign live unpicked" 10; rd_drawn; shot redesign-live-kobi-sign
  mark; qa "--es qa.redesign front"; waitlog "redesign live front" 10
  waitlog "redesign live turned" 20 || fail "redesign: the turn back to the front did not end"
  seen "redesign live kobi sign false" 5 || fail "redesign: the sign did not bring the front back"
  rd_drawn; shot redesign-live-front
  drag $((W / 2)) $((H / 2)) $((W / 2 - W / 5)) $((H / 2)) 500; sleep 1.5; shot redesign-live-dragged
  # part 4b (K07): the bottom bar opens the shelf; by lift, then easy to hard, the next card, and a pick
  mark; qa "--es qa.redesign front"; waitlog "redesign live front" 10; waitlog "redesign live turned" 20
  mark; tapText "מסלולים" || qa "--es qa.redesign shelf"
  if waitlog "redesign shelf open" 15; then
    waitlog "redesign shelf center" 10 || fail "redesign: the shelf has no middle card"; rd_settled; shot redesign-shelf-lift
    mark; qa "--es qa.redesign shelf:sort:easy"; waitlog "redesign shelf sort easy" 10 || fail "redesign: the shelf's order did not change"
    rd_settled; shot redesign-shelf-easy
    mark; qa "--es qa.redesign shelf:next"; waitlog "redesign shelf center" 10 || fail "redesign: the next card did not come to the middle"; rd_settled; shot redesign-shelf-next
    # a tap on the mountain behind the open shelf picks nothing: no run card under the shelf (1.12.2026)
    # real touches (adb input, through the stage's own tap path, not the onChoose callback): a grid over the mountain, then a double tap
    mark; for xy in "0.30 0.25" "0.50 0.30" "0.70 0.35" "0.40 0.40" "0.60 0.22"; do set -- $xy; tap "$(awk "BEGIN{print int($W*$1)}")" "$(awk "BEGIN{print int($H*$2)}")"; sleep 0.4; done
    tap "$(awk "BEGIN{print int($W*0.5)}")" "$(awk "BEGIN{print int($H*0.3)}")"; tap "$(awk "BEGIN{print int($W*0.5)}")" "$(awk "BEGIN{print int($H*0.3)}")"; sleep 1.5
    if tail -n +"$((MARK + 1))" "$OUT/logcat.txt" | grep -E "SkiQa.*(redesign picture (tap|framed)|redesign live (chosen|framed))" > /dev/null; then fail "redesign: a real tap on the mountain while the shelf is open picked or framed a run"; fi
    rd_settled; shot redesign-shelf-tap
    mark; qa "--es qa.redesign shelf:sort:long"; sleep 1; rd_settled; shot redesign-shelf-long
    # tags sit on their run (dot on the line) and draw under the cards (2.12.2026): the next card puts a low run under the shelf
    mark; qa "--es qa.redesign shelf:next"; sleep 1; rd_settled; shot redesign-shelf-long-next
    # Pini's case: Tatra 1 in the middle, the pill on its own line (not a neighbour's), by difficulty and longest, then Tatra 2
    mark; qa "--es qa.redesign shelf:sort:easy"; sleep 1; mark; qa "--es qa.redesign shelf:to:Tatra_1"; sleep 2; rd_settled; shot redesign-shelf-tatra1-easy
    mark; qa "--es qa.redesign shelf:to:Tatra_2"; sleep 2; rd_settled; shot redesign-shelf-tatra2-easy
    mark; qa "--es qa.redesign shelf:sort:long"; sleep 1; mark; qa "--es qa.redesign shelf:to:Tatra_1"; sleep 2; rd_settled; shot redesign-shelf-tatra1-long
    mark; qa "--es qa.redesign shelf:sort:lift"; sleep 1
    # back (the system's, as Pini's swipe on 0.1.867) returns to the view before the shelf, the names on their places
    from=$(logline "redesign layer from" | sed 's/.*layer from //')
    mark; adb shell input keyevent KEYCODE_BACK
    # 25 s: on the emulator the mountain is drawn again after the shelf (textures, shadow, the band), up to 9 s at load 16
    if waitlog "redesign layer back" 25; then
      back=$(logline "redesign layer back" | sed 's/.*layer back //')
      [ "${back% drift*}" = "$from" ] || fail "redesign: back from the shelf did not return to the view before it ($from, now ${back% drift*})"
      [ "${back##* drift }" = "0" ] || fail "redesign: after back from the shelf the names sit ${back##* drift } px off their places"
      rd_settled; shot redesign-shelf-back
    else fail "redesign: back from the shelf did not return the view"; fi
  else fail "redesign: the shelf did not open"; fi
  # part 4b (K06): the runs from the top of Goodaura, and a pick from its sheet
  mark; qa "--es qa.redesign station:Goodaura"
  if waitlog "redesign station " 10; then rd_settled; shot redesign-station-goodaura
    mark; adb shell input keyevent KEYCODE_BACK
    if waitlog "redesign layer back" 25; then
      back=$(logline "redesign layer back" | sed 's/.*layer back //')
      [ "${back##* drift }" = "0" ] || fail "redesign: after back from the station the names sit ${back##* drift } px off their places"
      rd_settled; shot redesign-station-back
    else fail "redesign: back from the station did not return the view"; fi
  else fail "redesign: the sheet from the station did not open"; fi
  # the farthest pinch at the opening angle (Pini, 0.1.867: the mountain's cut edge over the sky), at dawn and at noon
  mark; qa "--es qa.redesign hour:7.2"; waitlog "redesign live hour" 10
  mark; qa "--es qa.redesign far"; waitlog "redesign live far" 10 && { rd_drawn; shot redesign-far-dawn; }
  mark; qa "--es qa.redesign hour:12"; waitlog "redesign live hour" 10; rd_drawn; shot redesign-far-noon
  # the far ground in detail (the designer's ring handoff, 25.11.2026): a low sun, the ridges' shade on the far
  # mountains; the shadow is worked out off the drawing thread, its time noted (the architect: 150 ms on a middling
  # phone, otherwise the outer ring has none)
  mark; qa "--es qa.redesign hour:16.4"; waitlog "redesign ring shadow" 20; rd_drawn; shot redesign-far-afternoon
  note "ring: $(logline 'redesign ring ready' | sed 's/.*ring ready //') triangles; shadow $(logline 'redesign ring shadow' | sed 's/.*ring shadow //'); band shadow $(logline 'redesign ring band shadow' | sed 's/.*band shadow //')"
  logline "redesign ring ready" | grep -q "relief true" || fail "redesign: the ring's relief map did not load"
  logline "redesign ring ready" | grep -q "band true" || fail "redesign: the band of the front seam did not load"
  # the front seam (the designer's step 4, Y03): the model's south edge from the front, close and from far, at noon and
  # in a low sun; the ground must go on as one, with no flat band and no line
  local sh; for sh in "12:noon" "16.4:afternoon"; do
    mark; qa "--es qa.redesign hour:${sh%%:*}"; waitlog "redesign live hour" 10
    mark; qa "--es qa.redesign 'look:0,22,2600,@-400:7300'"; waitlog "redesign live look" 10; rd_drawn; shot "redesign-seam-near-${sh#*:}"
    mark; qa "--es qa.redesign 'look:0,14,9000,@-400:7300'"; waitlog "redesign live look" 10; rd_drawn; shot "redesign-seam-far-${sh#*:}"
  done
  # and before step 4, the same two looks at noon (the architect's condition 4: the seam before and after)
  mark; qa "--es qa.redesign hour:12"; waitlog "redesign live hour" 10
  # the north edge too, from the north, close up (the architect's condition 5), and the frames on both: a slow turn of
  # 5 s each, with the seam and before it (the extra texture read), p50 and p99 noted, not a failure
  seam_frames() { # seam_frames <label>
    seen "redesign live drawn" 8; adb shell dumpsys gfxinfo "$PKG" reset > /dev/null 2>&1
    adb shell input swipe $((W * 3 / 10)) $((H / 3)) $((W * 7 / 10)) $((H / 3)) 5000
    local g; g=$(adb shell dumpsys gfxinfo "$PKG" 2>/dev/null | tr -d '\r')
    note "seam $1 frames: 50th $(sed -n 's/^50th percentile: //p' <<<"$g" | head -1), 99th $(sed -n 's/^99th percentile: //p' <<<"$g" | head -1)"
  }
  mark; qa "--es qa.redesign 'look:180,22,2600,@-400:-7300'"; waitlog "redesign live look" 10; rd_drawn; shot "redesign-seam-north-noon"
  mark; qa "--es qa.redesign 'look:0,14,9000,@-400:7300'"; waitlog "redesign live look" 10; rd_drawn; seam_frames after
  mark; qa "--es qa.redesign seam:off"; waitlog "redesign seam off" 30 || fail "redesign: the seam's before did not build"
  mark; qa "--es qa.redesign 'look:0,14,9000,@-400:7300'"; waitlog "redesign live look" 10; rd_drawn; seam_frames before
  mark; qa "--es qa.redesign 'look:0,22,2600,@-400:7300'"; waitlog "redesign live look" 10; rd_drawn; shot "redesign-seam-near-noon-before"
  mark; qa "--es qa.redesign 'look:0,14,9000,@-400:7300'"; waitlog "redesign live look" 10; rd_drawn; shot "redesign-seam-far-noon-before"
  mark; qa "--es qa.redesign 'look:180,22,2600,@-400:-7300'"; waitlog "redesign live look" 10; rd_drawn; shot "redesign-seam-north-noon-before"
  mark; qa "--es qa.redesign seam:on"; waitlog "redesign seam on" 30
  note "seam: $(logline 'redesign shadow total' | sed 's/.*shadow total //')"
  mark; qa "--es qa.redesign far"; waitlog "redesign live far" 10; rd_drawn
  # the frames with the far ground and without it (the architect's condition 7: relative, the emulator draws in software):
  # a slow turn for 5 s on each, counted from the mountain drawn again; noted, not a failure
  for rg in on off; do
    mark; qa "--es qa.redesign ring:$rg"; waitlog "redesign ring $rg" 10; seen "redesign live drawn" 8
    adb shell dumpsys gfxinfo "$PKG" reset > /dev/null 2>&1
    adb shell input swipe $((W * 3 / 10)) $((H / 3)) $((W * 7 / 10)) $((H / 3)) 5000
    gfx=$(adb shell dumpsys gfxinfo "$PKG" 2>/dev/null | tr -d '\r')
    note "ring $rg frames: $(sed -n 's/^Total frames rendered: //p' <<<"$gfx" | head -1) rendered, 50th $(sed -n 's/^50th percentile: //p' <<<"$gfx" | head -1), 90th $(sed -n 's/^90th percentile: //p' <<<"$gfx" | head -1), 99th $(sed -n 's/^99th percentile: //p' <<<"$gfx" | head -1)"
  done
  mark; qa "--es qa.redesign ring:on"; waitlog "redesign ring on" 10
  # (two intents back to back lost the turn's end on a busy emulator: let the first one's redraw settle, and give the turn longer)
  mark; qa "--es qa.redesign hour:off"; sleep 3; qa "--es qa.redesign front"; waitlog "redesign live turned" 40
  # the air of height changes the mountain too: at the opening, at noon, the picture without it and with it
  # (the architect's condition 6: no difference to see); the mean difference over the screen noted
  mark; qa "--es qa.redesign hour:12"; waitlog "redesign live hour" 10
  mark; qa "--es qa.redesign air:off"; waitlog "redesign air off" 10; rd_drawn; shot redesign-open-air-off
  mark; qa "--es qa.redesign air:on"; waitlog "redesign air on" 10; rd_drawn; shot redesign-open-air-on
  a=$(ls "$OUT"/shots/*-redesign-open-air-off.png | tail -1); b=$(ls "$OUT"/shots/*-redesign-open-air-on.png | tail -1)
  note "air of height at the opening: $(python3 -c "
from PIL import Image, ImageChops, ImageStat
x=Image.open('$a').convert('RGB'); y=Image.open('$b').convert('RGB'); d=ImageChops.difference(x,y)
m=ImageStat.Stat(d).mean; print('mean difference %.2f of 255, %.1f%% of pixels over 8' % (sum(m)/3, 100*sum(1 for p in d.convert('L').getdata() if p>8)/(d.width*d.height)))
" 2>/dev/null || echo 'not measured')"
  mark; qa "--es qa.redesign hour:off"; waitlog "redesign live hour" 10
  # part 4b (K08): the lenses, at noon (the sun) with a fresh report (open), and easy to hard; the sun as the suite has it (no sun: the sheet says so)
  mark; qa "--es qa.status fresh --es qa.redesign lens:sun"
  if waitlog "redesign lens sun" 20; then rd_settled; shot redesign-lens-sun; else fail "redesign: the sun lens did not draw"; fi
  mark; qa "--es qa.redesign lens:open"; waitlog "redesign lens open" 20 && { rd_settled; shot redesign-lens-open; } || fail "redesign: the open lens did not draw"
  mark; qa "--es qa.redesign lens:slope"; waitlog "redesign lens slope" 20 && { rd_settled; shot redesign-lens-slope; } || fail "redesign: the slope lens did not draw"
  mark; qa "--es qa.redesign lens:snow"; waitlog "redesign lens snow" 20 && { rd_settled; shot redesign-lens-snow; } || fail "redesign: the snow lens did not answer"
  mark; qa "--es qa.redesign lens:off --es qa.status none"; sleep 1
}

redesign3() {
  # the first part's second half, in a job of its own: from the village on
  rd_live_start redesign3
  # ש2 (W04): the mountain is one item for the screen reader, with the next and the previous run as its actions
  rd_settled; uidump; if grep -q 'content-desc="ההר\. מסלולים' "$OUT/ui.xml"; then note "screen reader: the mountain item is there"
  else fail "redesign: no mountain item for the screen reader (W04)"; fi
  # part 4b (K17): the village from the bottom bar, its picture, tags, pins and sheet, and back
  # the village's sign when it is on the screen, or the command (the sign may be under a sheet on a slow emulator)
  mark; if [ -n "$(where "הכפר")" ]; then tapText "הכפר"; else qa "--es qa.redesign village"; fi
  if waitlog "redesign village open" 20; then sleep 1.5; shot redesign-village
    mark; qa "--es qa.redesign village:full"; sleep 1; shot redesign-village-full
    # the games page (the UX pass: the cabin's row is gone; the menu's "משחקים" tile, opened by the hook); back to the mountain
    # (the emulator's build: the games are a page of their own; home and the mountain again by the commands)
    if qa "--es qa.tab games"; sleep 3; shot redesign-games-page; [ -n "$(where '~משחקים|איחוד כדורי')" ] || note "redesign: no games title on the page (see redesign-games-page)"; then qa "--es qa.tab home"; sleep 2
      mark; qa "--es qa.redesign open"; sleep 1; qa "--es qa.redesign live"; seen "redesign live drawn" 30; qa "--es qa.redesign season:off"; rd_settled
    else fail "redesign: the cabin's row was not in the village"; fi
    mark; qa "--es qa.redesign village:off"; sleep 1
  else fail "redesign: the village did not open"; fi
  # P.27 and L-1 (decision 109): one movable food map on the live model: chip "All" framed on open, the mountain chip, a pan
  # above the sheet, the village chip after a pan (its places in focus, the mountain's quiet dots), the sheet to half, a place chosen
  mark; qa "--es qa.redesign food"; waitlog "redesign food open" 10 || fail "redesign: the food screen did not open"
  seen "redesign food framed" 40 || fail "redesign: the food screen did not frame the village on open"
  seen "redesign food labels" 20 || fail "redesign: the food map's labels were not counted"
  rd_settled; shot redesign-food-peek
  mark; tapText "~על ההר"; seen "redesign food framed" 40 || fail "redesign: the mountain chip did not frame its places"
  rd_settled; shot redesign-food-mountain
  mark; drag $((W / 2)) $((H * 3 / 10)) $((W / 4)) $((H * 4 / 10)) 400; sleep 2; shot redesign-food-panned
  mark; tapText "~בכפר"; seen "redesign food framed" 40 || fail "redesign: the village chip did not frame its places"
  rd_settled; drag $((W / 2)) $((H * 3 / 10)) $((W / 2)) $((H * 4 / 10)) 400; sleep 2; shot redesign-food-village-panned
  # L-6: the pins follow the pose the picture is drawn with in the same frame. A slow fixed pan (W/3 left, 1.5 s), shot before,
  # in the middle of the move and after (a pin's offset from a fixed picture feature must be the same in all three), and the
  # app's own check: each frame, where every pin was placed against the stage's pose when the frame is drawn (max in px)
  rd_settled; shot redesign-food-pan-before
  mark; drag $((W * 2 / 3)) $((H * 3 / 10)) $((W / 3)) $((H * 3 / 10)) 1500 & sleep 0.8; shot redesign-food-pan-mid; wait
  if seen "redesign food drift max" 10; then
    dl=$(logline "redesign food drift max"); dv=$(echo "$dl" | sed -E 's/.*drift max ([0-9.]+) px.*/\1/'); note "food pan: $dl"
    awk -v v="$dv" 'BEGIN { exit !(v + 0 > 1.0) }' && fail "redesign: the food pins drifted $dv px from the picture while panning (L-6)"
  else fail "redesign: no food drift reading after the pan"; fi
  sleep 1; shot redesign-food-pan-after
  mark; drag $((W / 2)) $((H - $(dp 190))) $((W / 2)) $((H - $(dp 440))) 300; sleep 1.5; shot redesign-food-half
  xy=$(where "~(מסעדה|בית קפה)"); if [ -n "$xy" ]; then mark; tap $xy; seen "redesign food framed 1" 40 || fail "redesign: a place did not frame"; rd_settled; shot redesign-food-place
  else note "food: no row to choose"; fi
  mark; qa "--es qa.redesign food:off"; sleep 1
  # the completion round, part 2 (Q01 to Q03): the lifts without a report (today), then with one (two closed, their
  # tags on the mountain), and one lift
  mark; qa "--es qa.status none --es qa.redesign lifts"; rd_settled; shot redesign-lifts-none
  mark; qa "--es qa.status fresh --es qa.redesign lifts:off"; rd_settled; shot redesign-lifts-tags
  mark; qa "--es qa.redesign lifts"; rd_settled; shot redesign-lifts-live
  mark; qa "--es qa.redesign lift:Goodaura"; waitlog "redesign lift panel Goodaura" 10 || fail "redesign: the lift's panel did not open"
  rd_settled; shot redesign-lift-panel
  mark; qa "--es qa.redesign lifts:off --es qa.status none"; sleep 1
  # the light by the clock again (the frames above held an hour), so "night" below is night
  mark; qa "--es qa.redesign hour:off"; waitlog "redesign live hour off" 10
  # part 2 (Q04, Q05): the meeting point, where (the pins and the three spots), a flag on a lift's top (its drop and the
  # sheet), cleared with its undo, and at night
  mark; qa "--es qa.redesign meet"; waitlog "redesign meet where" 10 || fail "redesign: the meeting point did not open"
  rd_settled; shot redesign-meet-where
  # a real touch on a pin, not a command (ק10 of the review of 25.11): its tappable place is 44 and reads its station's name
  # a pin above the sheet (under it the sheet takes the touch): the first one in the screen's top half
  local pin; uidump; pin=$(python3 - "$OUT/ui.xml" "$H" <<'PY'
import re, sys
import xml.etree.ElementTree as ET
h = int(sys.argv[2])
for n in ET.parse(sys.argv[1]).iter("node"):
    d = n.get("content-desc") or ""; b = re.match(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", n.get("bounds") or "")
    if not b or n.get("clickable") != "true" or not re.search(r"Goodaura|Kudebi|Sadzele|Tatra|Soliko|Pirveli", d): continue
    x0, y0, x1, y1 = map(int, b.groups())
    if x1 - x0 < 200 and 250 < (y0 + y1) // 2 < h * 0.5: print((x0 + x1) // 2, (y0 + y1) // 2); break
PY
)
  if [ -z "$pin" ]; then fail "redesign: no station pin to touch"; else
    mark; adb shell input tap $pin
    waitlog "redesign meet set" 10 || fail "redesign: a touch on the pin did not set a meeting ($pin)"
    mark; qa "--es qa.redesign meet:clear"; waitlog "redesign meet cleared" 10; sleep .5
  fi
  mark; qa "--es qa.redesign meet:lift:Goodaura"; waitlog "redesign meet set" 10 || fail "redesign: no flag on Goodaura's top"
  rd_settled; shot redesign-meet-set
  mark; qa "--es qa.redesign meet:share"; waitlog "redesign meet image file" 20 || fail "redesign: the meeting point's picture was not written"
  seen "redesign meet image file clean" 5 || fail "redesign: the meeting point's picture has a place in it"
  rd_settled; shot redesign-meet-share
  mark; qa "--es qa.redesign meet:share:off"; sleep .8
  mark; qa "--es qa.redesign meet:clear"; waitlog "redesign meet cleared" 10 || fail "redesign: the meeting point did not clear"
  rd_settled; shot redesign-meet-cleared
  mark; qa "--es qa.mode night --es qa.redesign meet:preset:end"; waitlog "redesign meet set" 10 || fail "redesign: the end of day spot did not set"
  rd_settled; shot redesign-meet-set-night
  mark; qa "--es qa.mode auto --es qa.redesign meet:off"; waitlog "redesign meet closed" 10; sleep 1
  # a meeting point's link from the site (Pini, 25.11.2026: never the old screen): the app comes forward on the mountain,
  # the meeting point open on that station
  mark; adb shell "am start -W -a android.intent.action.VIEW -d 'https://gudauri-ski-trip.vercel.app/?utm_source=app&utm_medium=share#meet/158744075b/0930/20270111' -p $PKG" > /dev/null
  waitlog "redesign link meet:station:158744075b" 15 || fail "redesign: the meeting point's link did not reach the mountain"
  if waitlog "redesign meet set 158744075b" 20; then rd_settled; shot redesign-meet-link; else fail "redesign: the meeting point's link did not open on its station"; fi
  seen "meet ready" 2 && fail "redesign: the meeting point's link opened the old screen"
  mark; qa "--es qa.redesign meet:clear"; waitlog "redesign meet cleared" 10; qa "--es qa.redesign meet:off"; waitlog "redesign meet closed" 10; sleep 1
  # a group's meetup today on the plain mountain (the flag from the phone's copy), then gone
  mark; qa "--es qa.redesign meet:flag"; waitlog "redesign meet flag" 10 || fail "redesign: no group flag"
  rd_settled; shot redesign-meet-group-flag
  mark; qa "--es qa.redesign meet:flag:off"; sleep .5
  # part 2 (Q07, Q08): "your trip" over the mountain: the empty card and its calendar, then the pass, swapped and torn
  mark; qa "--es qa.trip none"; sleep .5
  mark; qa "--es qa.redesign trip"; waitlog "redesign trip open empty" 10 || fail "redesign: the empty trip did not open"; rd_settled; shot redesign-trip-empty
  mark; qa "--es qa.redesign trip:cal"; waitlog "redesign trip calendar" 10; rd_settled; shot redesign-trip-calendar
  # the calendar after two taps (the way out and back: the range, the ski days with their dots and the summary line)
  mark; qa "--es qa.redesign cal:tap:2027-01-10"; waitlog "redesign trip calendar tap 2027-01-10" 10
  mark; qa "--es qa.redesign cal:tap:2027-01-15"; waitlog "redesign trip calendar tap 2027-01-15" 10; rd_settled; shot redesign-trip-calendar-range
  mark; qa "--es qa.redesign trip:off"; sleep .5
  mark; qa "--es qa.trip '$TRIP_HE'"; waitlog "trip set" 20
  mark; qa "--es qa.redesign trip"; waitlog "redesign trip open pass" 10 || fail "redesign: the trip pass did not open"; rd_settled; shot redesign-trip-pass
  mark; qa "--es qa.redesign trip:swap"; rd_settled; shot redesign-trip-return
  mark; qa "--es qa.redesign trip:tear"; rd_settled; shot redesign-trip-torn
  mark; qa "--es qa.mode night --es qa.redesign trip"; rd_settled; shot redesign-trip-night
  mark; qa "--es qa.mode auto --es qa.redesign trip:off"; sleep .5
  # part 5 (T09): the full form, from "edit": both cards, the number in place, ski days outside the trip, delete armed,
  # the night, and the return gone (one line, "add the return"); nothing is saved
  mark; qa "--es qa.redesign trip:form"; waitlog "redesign trip form edit" 10 || fail "redesign: the trip form did not open"; rd_settled; shot redesign-trip-form
  mark; qa "--es qa.redesign form:num"; sleep 1.5; shot redesign-trip-form-number
  adb shell input keyevent 4; sleep 1
  mark; qa "--es qa.redesign form:skiOut"; waitlog "redesign trip form ski outside" 10; sleep 1; shot redesign-trip-form-error
  mark; qa "--es qa.redesign form:arm"; waitlog "redesign trip delete armed" 10; sleep 1; shot redesign-trip-form-delete
  mark; qa "--es qa.mode night --es qa.redesign form:noRet"; rd_settled; shot redesign-trip-form-night
  mark; qa "--es qa.mode auto --es qa.redesign trip:off"; sleep .5
  # part 2 (Q09): the ski pass over the mountain, for the trip's four days, a child, and two weeks
  mark; qa "--es qa.redesign skipass"; waitlog "redesign skipass open" 10 || fail "redesign: the ski pass did not open"; rd_settled; shot redesign-skipass
  mark; qa "--es qa.redesign skipass:child"; waitlog "redesign skipass child" 10; rd_settled; shot redesign-skipass-child
  mark; qa "--es qa.redesign skipass:days:9"; waitlog "redesign skipass days 9" 10; rd_settled; shot redesign-skipass-9
  mark; qa "--es qa.mode night --es qa.redesign skipass:adult"; rd_settled; shot redesign-skipass-night
  mark; qa "--es qa.mode auto --es qa.redesign skipass:off"; sleep .5
  # part 2 (Q10): before the season, no report: the count of days, its sheet (the trip, the ski pass), and closed to the pill
  mark; qa "--es qa.status none --es qa.redesign season"; waitlog "redesign season shown" 10 || fail "redesign: the season count did not show"; rd_settled; shot redesign-season
  mark; qa "--es qa.mode night --es qa.redesign season"; rd_settled; shot redesign-season-night
  mark; qa "--es qa.mode auto --es qa.redesign season:off"; waitlog "redesign season closed" 10; rd_settled; shot redesign-season-pill
  # part 3 (R01 to R15, design/handoff/2026-11-23-redesign-people): the people over the mountain, with the pretend
  # server's group; an admin first (the account), then a guest in it, then nobody
  mark; qa "--es qa.group admin --es qa.redesign people:me"; waitlog "redesign people me account 1" 15 || fail "redesign: me (an account) did not open"; rd_settled; shot redesign-me
  mark; qa "--es qa.redesign people:settings"; waitlog "redesign people settings" 10; rd_settled; shot redesign-settings
  mark; qa "--es qa.redesign people:lang"; waitlog "redesign people lang" 10; rd_settled; shot redesign-language
  mark; qa "--es qa.redesign people:about"; waitlog "redesign people about" 10; rd_settled; shot redesign-about
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  mark; qa "--es qa.redesign people:group"; waitlog "redesign people group flights" 15 || fail "redesign: the group did not open on its flights"; rd_settled; shot redesign-group-flights
  for t in meetups scores members; do
    mark; qa "--es qa.redesign people:tab:$t"; waitlog "redesign people group $t" 10 || fail "redesign: the group's $t did not show"; sleep 1.5; shot "redesign-group-$t"
  done
  mark; qa "--es qa.mode night --es qa.redesign people:tab:meetups"; rd_settled; shot redesign-group-night
  mark; qa "--es qa.mode auto --es qa.redesign people:off"; waitlog "redesign people closed" 10
  # part 6 (U01, U03, U07 to U09, U11): the reminders' sheet before the phone's question, the notifications off, and the
  # group with no signal, a change refused, never kept and loading (the emulator's switches; its phone allows notifications)
  # the group opens on its own tab once the group is read (a moment after the sheet); only then the meetups tab
  mark; qa "--es qa.redesign people:group"; waitlog "redesign people group" 15; sleep 3
  mark; qa "--es qa.redesign people:tab:meetups"; waitlog "redesign people group meetups" 10 || fail "redesign: the meetups tab did not open"
  mark; qa "--es qa.redesign people:notifask"; waitlog "redesign edge notif ask" 10 || fail "redesign: the reminders sheet did not open"; sleep 1.5; shot redesign-edge-notif-ask
  tapText "לא עכשיו" || adb shell input keyevent 4; sleep 1
  mark; qa "--es qa.redesign people:notifoff"; waitlog "redesign edge notif off" 10 || fail "redesign: the notifications-off line did not show"; sleep 1; shot redesign-edge-notif-off
  mark; qa "--es qa.redesign people:notifon"; sleep .5
  mark; qa "--es qa.redesign people:edge:offline"; waitlog "redesign edge group offline" 10 || fail "redesign: the group's no-signal line did not show"; sleep 1; shot redesign-edge-group-offline
  mark; qa "--es qa.redesign people:edge:refused"; waitlog "redesign edge group refused" 10 || fail "redesign: the refused line did not show"; sleep 1; shot redesign-edge-group-refused
  mark; qa "--es qa.redesign people:edge:never"; waitlog "redesign edge group never saved" 10 || fail "redesign: the never-kept group did not show"; sleep 1; shot redesign-edge-group-never
  mark; qa "--es qa.redesign people:edge:loading"; sleep 1.5; shot redesign-edge-loading
  mark; qa "--es qa.redesign people:edge:off"; sleep .5
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  # U12: the consent to record the games, in the settings
  mark; qa "--es qa.redesign people:settings"; waitlog "redesign edge replay" 10 || fail "redesign: the replay consent box did not show"
  adb shell input swipe 540 1700 540 500 400; sleep 1; shot redesign-edge-replay
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  # U05: no signal on the mountain (the switch shows it without cutting the emulator's own network): in the season, with
  # no live report, the pill says "no recent information · no signal"
  mark; qa "--es qa.time 2027-01-12T10:00 --es qa.status stale --es qa.redesign net:off"; waitlog "redesign edge net off" 10 || fail "redesign: the no-signal switch did not take"; rd_settled; shot redesign-edge-offline-pill
  mark; qa "--es qa.status none --es qa.redesign net:auto"; sleep 1
  mark; qa "--es qa.redesign people:invite"; waitlog "redesign people invite" 15 || fail "redesign: the invite did not open"; rd_settled; shot redesign-invite
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  # completion part 5 (T01, T04 to T08), the admin's seed: a new group, the member's menu and the red rows, name and
  # dates, deleting the account (armed), the licences and one licence's text
  mark; qa "--es qa.redesign people:new"; waitlog "redesign people new" 10; rd_settled; shot redesign-new-group
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  mark; qa "--es qa.redesign people:group"; waitlog "redesign people group" 15; qa "--es qa.redesign people:tab:members"; waitlog "redesign people group members" 10
  mark; qa "--es qa.redesign people:menu"; waitlog "redesign people member menu" 10 || fail "redesign: the member's menu did not open"; sleep 1.5; shot redesign-member-menu
  mark; qa "--es qa.redesign people:closemenu"; sleep 1; qa "--es qa.redesign people:arm:remove"; waitlog "redesign people armed rm:" 10; sleep 1; shot redesign-member-remove
  mark; qa "--es qa.redesign people:namedates"; waitlog "redesign people name dates" 10; sleep 1.5; shot redesign-name-dates
  mark; qa "--es qa.redesign people:closemenu"; sleep 1; qa "--es qa.redesign people:arm:leave"; waitlog "redesign people armed leave" 10; sleep 1; shot redesign-leave-armed
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  mark; qa "--es qa.redesign people:delete"; waitlog "redesign people delete" 10; rd_settled; shot redesign-delete
  if tapText "מחיקת החשבון שלי"; then waitlog "redesign people delete armed" 10 && { sleep 1; shot redesign-delete-armed; }; fi
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  mark; qa "--es qa.redesign people:licenses"; waitlog "redesign people licenses" 10; rd_settled; shot redesign-licenses
  mark; qa "--es qa.redesign people:license:karantina"; waitlog "redesign people license karantina" 10 || fail "redesign: a licence's text did not show"; sleep 1; shot redesign-license-text
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  # T02, T03 with nobody signed in: "I'm already in the group" on the seeded code
  mark; qa "--es qa.group invited --es qa.redesign people:join:KZBQRM"; waitlog "redesign people join" 15; rd_settled; shot redesign-join
  mark; qa "--es qa.redesign people:reclaim"; waitlog "redesign people reclaim" 15 || fail "redesign: the reclaim list did not show"; rd_settled; shot redesign-reclaim
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  # T10: all the places near Goodaura's bottom station
  mark; qa "--es qa.redesign lift:Goodaura"; waitlog "redesign lift panel Goodaura" 15
  mark; qa "--es qa.redesign places:bottom"; waitlog "redesign places" 10 && { sleep 1.5; shot redesign-places; }
  mark; qa "--es qa.redesign lifts:off"; sleep 1
  mark; qa "--es qa.group member --es qa.redesign people:me"; waitlog "redesign people me guest" 15 || fail "redesign: me (a guest) did not open"; rd_settled; shot redesign-me-guest
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  mark; qa "--es qa.group none --es qa.redesign people:me"; waitlog "redesign people me nobody" 15 || fail "redesign: me (nobody) did not open"; rd_settled; shot redesign-me-nobody
  mark; qa "--es qa.redesign people:signin"; waitlog "redesign people signin" 10; rd_settled; shot redesign-signin
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  mark; qa "--es qa.redesign people:gate"; waitlog "redesign people gate" 10; rd_settled; shot redesign-gate
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  # row 18 of docs/QA.md section 5: the reminder opens the new design (Redesign.link), never today's home
  mark; qa "--es qa.redesign people:off"; sleep 1
  mark; qa "--es qa.remind next"; waitlog "reminder shown" 15 && { adb shell cmd statusbar expand-notifications
    for _ in 1 2 3 4 5 6; do [ -n "$(where "~בעוד רבע שעה")" ] && break; sleep 1; done; sleep 0.5; shot redesign-reminder
    mark; tapText "~בעוד רבע שעה" && { sleep 3; shot redesign-from-reminder
      { for _k in 1 2 3 4 5 6 7 8; do [ -n "$(where '~ימים למפגש|שליחה בוואטסאפ')" ] && break; sleep 2; done; [ -n "$(where '~ימים למפגש|שליחה בוואטסאפ')" ]; } || fail "redesign: the reminder did not open the new design (the meetup bar and sheet)"; } || adb shell cmd statusbar collapse; }
  # first-run hints v2 (HN00 to HN12): the emulator build has no timer, so a tap is the next hint and back closes them all
  # (the draining ring cannot be shot). The village pair first (it opens with the village sheet), then the mountain's six.
  # the mountain must be bare for the hints: the meeting sheet, the lifts and the season sheet closed first
  mark; qa "--es qa.redesign people:off"; sleep 1
  mark; qa "--es qa.redesign meet:off"; waitlog "redesign meet closed" 10; qa "--es qa.redesign lifts:off"; qa "--es qa.redesign season:off"; sleep 1
  mark; qa "--es qa.redesign village"; waitlog "redesign village open" 20; sleep 1
  mark; qa "--es qa.redesign hint:reset"; waitlog "redesign hint step trip" 15 && { sleep 1; shot redesign-hint-village-trip; }
  mark; tap $((W / 2)) $((H / 2)); waitlog "redesign hint step group" 10 && { sleep 1; shot redesign-hint-village-group; }
  mark; adb shell input keyevent 4; waitlog "redesign hint done hints_village" 10 || note "hints: the village pair did not close"
  mark; qa "--es qa.redesign village:off"; sleep 1
  # the mountain's six, one shot each
  mark; qa "--es qa.redesign hint:reset"; waitlog "redesign hint step run" 25 && { sleep 1; shot redesign-hint-1-run; }
  for id in find rec village mode me; do
    mark; tap $((W / 2)) $((H / 2)); waitlog "redesign hint step $id" 10 && { sleep 1; shot "redesign-hint-$id"; } || note "hints: no step $id"
  done
  mark; tap $((W / 2)) $((H / 2)); waitlog "redesign hint done hints_mountain" 10 || fail "redesign: the last hint did not end the sequence"
  # one in the night, one in English
  mark; qa "--es qa.mode night --es qa.redesign hint:reset"; waitlog "redesign hint step run" 25 && { sleep 1; shot redesign-hint-night; }
  mark; adb shell input keyevent 4; waitlog "redesign hint done hints_mountain" 10; qa "--es qa.mode auto"; sleep 1
  adb shell cmd locale set-app-locales "$PKG" --locales en > /dev/null 2>&1; sleep 3
  mark; qa "--es qa.redesign hint:reset"; waitlog "redesign hint step run" 25 && { sleep 1; shot redesign-hint-en; }
  mark; adb shell input keyevent 4; waitlog "redesign hint done hints_mountain" 10
  # P.25: before the season the top pill's lifts part is the wait ring; a tap opens the season sheet (the countdown tile is gone)
  mark; qa "--es qa.status none"; sleep 2; rd_settled; shot redesign-season-pill
  if [ -n "$(where '~days to opening')" ]; then
    mark; tapText "~days to opening"; waitlog "redesign season tile sheet" 10 && { rd_settled; shot redesign-season-sheet-tile; }
  else note "the top pill's wait ring was not on the screen"; fi
  mark; qa "--es qa.redesign season:off"; waitlog "redesign season closed" 10
  sleep 3; uidump && unblock || true
}


# The core (Pini, 25.11.2026: "לא צריך להגזים עם הבדיקות"): the app's main activity only, about 10 minutes, the part
# every push runs. The app starts and the mountain draws; a tap on a run opens its sheet; the village; me; and a
# recording started and stopped. Every other part stays, by hand.
core() {
  adb shell pm grant "$PKG" android.permission.POST_NOTIFICATIONS > /dev/null 2>&1 || true
  adb shell pm grant "$PKG" android.permission.ACCESS_FINE_LOCATION; adb shell pm grant "$PKG" android.permission.ACCESS_COARSE_LOCATION
  adb shell cmd location set-location-enabled true 2> /dev/null
  rd_live_start core
  adb shell pidof "$PKG" > /dev/null || fail "core: the app is not running after the start"
  rd_settled; shot core-mountain
  # a real tap on a run's line: chosen, its sheet up
  if rd_live_touch "Tatra 2"; then sleep 2; shot core-run; else fail "core: a tap on Tatra 2 did not choose it"; fi
  rd_live_back
  # the village
  mark; qa "--es qa.redesign village"; if waitlog "redesign village open" 20; then sleep 1.5; shot core-village; else fail "core: the village did not open"; fi
  mark; qa "--es qa.redesign village:off"; sleep 1
  # me (nobody signed in)
  mark; qa "--es qa.group none --es qa.redesign people:me"; if waitlog "redesign people me" 15; then rd_settled; shot core-me; else fail "core: me did not open"; fi
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  # a recording: the live screen, started, a few readings down Tatra 2, stopped (the debug build shows the day's screens
  # on the mountain only once asked: qa.redesign day)
  mark; qa "--es qa.mode day --es qa.redesign day"; sleep 1
  mark; qa "--es qa.mode day --es qa.stats off --es qa.tab day"; waitlog "redesign rec open" 20 || fail "core: the live screen did not open"
  mark; qa "--es qa.dayrec start"; waitlog "dayrec start result Started" 20 || fail "core: the recording did not start"
  geo 42.482631 44.483401; dayrec_walk 6; sleep 4; shot core-rec
  mark; qa "--es qa.dayrec stop"; waitlog "dayrec stop user" 15 || fail "core: the recording did not stop"
  sleep 2; adb shell pidof "$PKG" > /dev/null || fail "core: the app is not running at the end"
}

redesign() {
  rd_prep redesign
  adb shell am force-stop "$PKG"; sleep 1; mark
  adb shell "am start -W -n $ACT --es qa.tab home --es qa.mode auto --es qa.redesign open" > /dev/null
  # a cold start on the emulator: the map's own shadows alone took 33 s in run 292, and the painted screen waits for them
  waitlog "redesign ready" 75; sleep 3; uidump && unblock || true; shot redesign-open
  # a run away from the close-up's side, on the whole mountain: the mountain rises above the sheet
  rd_touch "Kudebi 1" && { sleep 2.5; shot redesign-chosen; }; rd_back
  # a run of the Tatra side: the close-up picture comes in
  rd_touch "Tatra 2" && { sleep 2.5; shot redesign-closeup; }
  # back from the close-up: the whole mountain, and a touch there is right again
  rd_back; sleep 0.5; shot redesign-back
  rd_touch "Sportuli 1" && sleep 2; rd_back
  # zoomed in (as a pinch leaves it), a real drag, then a touch: the run under the finger
  mark; qa "--es qa.redesign view:2.2,180,520"; waitlog "redesign view zoom" 10; sleep 1; shot redesign-zoom
  drag $((W / 2)) $((H / 2)) $((W / 2 + W / 6)) $((H / 2 + H / 10)) 400; sleep 1; shot redesign-zoom-dragged
  rd_touch "Goodaura 1" && { sleep 2.5; shot redesign-zoom-chosen; }; rd_back
  mark; qa "--es qa.redesign view:2.6,300,300"; waitlog "redesign view zoom" 10; sleep 1
  rd_touch "Kikilo 1" && sleep 2; rd_back
  # day and night (the switch: day is the morning picture, night is night)
  qa "--es qa.mode day"; sleep 3; shot redesign-day
  # a chosen run by day (the lit corridor as on the board), and one moment of the choice held at 0, 150, 300, 600, 900 ms
  rd_touch "Tatra 2" && { sleep 2.5; shot redesign-day-chosen; }; rd_back
  for ms in 0 150 300 600 900; do
    qa "--es qa.redesign 'frame:Tatra 2,$ms'"; waitlog "redesign frame Tatra 2 $ms" 10; sleep 1; shot "redesign-moment-$ms"
  done
  rd_back
  qa "--es qa.mode night"; sleep 3; shot redesign-night
  rd_touch "Tatra 1" && { sleep 2.5; shot redesign-night-chosen; }; rd_back
  # phase B: the live model under the picture (the picture fades away over it), by day and night, a drag, and back
  mark; qa "--es qa.mode day --es qa.redesign live"; waitlog "redesign live open" 15
  waitlog "redesign live textures ok" 30 || fail "redesign: the live textures did not pass the designer's checks"
  waitlog "redesign live drawn" 30 || fail "redesign: the live model drew nothing but the clear colour"
  # part 2 (Q10): before the season the mountain opens on the count of days; the designer's frames are of the mountain itself
  mark; qa "--es qa.redesign season:off"; waitlog "redesign season closed" 10
  sleep 4; shot redesign-live
  # the designer's frames (design/handoff/2026-11-20-redesign-live/ref): the opening at the seven keys of 12 January
  # (the shadows are worked out off the GL thread, a few seconds on the emulator), then three free views
  # the intent that carries a command brings the activity back, and with it a new GL surface: the textures are decoded
  # again, so the frame waits for the model's next full draw (on a phone without that, the shadows' few seconds)
  # part 2's layers: a full draw when the intent brought a new surface (the emulator's), otherwise the frame already there
  for k in dawn:9.0 morning:10.6 noon:13.0 after:15.9 sunset:17.35 blue:18.3 night:22.0; do
    mark; qa "--es qa.redesign 'hour:${k#*:}'"; waitlog "redesign live hour" 10; rd_drawn; shot "redesign-live-open-${k%%:*}"
  done
  rd_look() { mark; qa "--es qa.redesign 'hour:$1'"; waitlog "redesign live hour" 10
    mark; qa "--es qa.redesign 'look:$2'"; waitlog "redesign live look" 10; rd_drawn; shot "redesign-live-$3"; }
  rd_look 15.9 "75,16,7100" east-after
  rd_look 13.0 "180,18,7100" north-noon
  rd_look 10.6 "0,22,2600,Tatra 2" close-morning
  rd_look 22.0 "0,22,2600,Tatra 2" close-night
  rd_look 13.0 "0,30,2200,@-420:4470" village-noon
  rd_look 10.6 "0,16,6617" open-again
  # a run chosen as a tap chooses it: the light down it, the framing, its sign on the top and the sheet (K10)
  mark; qa "--es qa.redesign 'pick:Tatra 2'"; waitlog "redesign live framed Tatra 2" 20; sleep 2; rd_drawn; shot redesign-live-chosen-sheet
  mark; qa "--es qa.redesign unpick"; waitlog "redesign live unpicked" 10; rd_drawn
  # Pini's 24.11 note: a chosen run whole, in the middle above the sheet, never on the sky (Kikilo 1 and Kobi too)
  for rk in "Kikilo 1" "Kobi"; do
    mark; qa "--es qa.redesign 'pick:$rk'"; waitlog "redesign live framed $rk" 30 || fail "redesign: $rk was not framed"
    sleep 2; rd_drawn; shot "redesign-live-chosen-${rk// /-}"
    mark; qa "--es qa.redesign unpick"; waitlog "redesign live unpicked" 10; mark; qa "--es qa.redesign front"; sleep 2; rd_drawn
  done
  # the moment of the choice on the live model held at 0, 150, 300, 600 and 900 ms (as phase A's frame:), each from
  # the opening view: the ring, the shade, the light down the run, the framing, the sign, then the sheet
  for ms in 0 150 300 600 900; do
    mark; qa "--es qa.redesign unpick"; waitlog "redesign live unpicked" 10
    mark; qa "--es qa.redesign 'look:0,16,6617'"; waitlog "redesign live look" 10
    mark; qa "--es qa.redesign 'moment:Tatra 2,$ms'"; waitlog "redesign live moment Tatra 2 $ms" 20 || fail "redesign: the live moment $ms was not held"
    waitlog "redesign live held $ms" 25 || fail "redesign: the held moment $ms was not drawn"; sleep 1; shot "redesign-live-moment-$ms"
  done
  mark; qa "--es qa.redesign unpick"; waitlog "redesign live unpicked" 10
  mark; qa "--es qa.redesign 'look:0,16,6617'"; waitlog "redesign live look" 10; rd_drawn
  # section 10: Kobi chosen from the opening turns to its side (through the east, about 1 s), then frames it; the sign
  # "Kobi side" stays after letting it go, and brings the front back
  mark; qa "--es qa.redesign 'pick:Kobi'"; waitlog "redesign live side kobi" 30 || fail "redesign: Kobi did not turn the camera to its side"
  waitlog "redesign live kobi sign true" 15 || fail "redesign: no Kobi side sign"
  waitlog "redesign live framed Kobi" 20; sleep .3; shot redesign-live-kobi-turned
  rd_drawn; shot redesign-live-kobi-close
  mark; qa "--es qa.redesign unpick"; waitlog "redesign live unpicked" 10; rd_drawn; shot redesign-live-kobi-sign
  mark; qa "--es qa.redesign front"; waitlog "redesign live front" 10
  waitlog "redesign live turned" 20 || fail "redesign: the turn back to the front did not end"
  seen "redesign live kobi sign false" 5 || fail "redesign: the sign did not bring the front back"
  rd_drawn; shot redesign-live-front
  drag $((W / 2)) $((H / 2)) $((W / 2 - W / 5)) $((H / 2)) 500; sleep 1.5; shot redesign-live-dragged
  # part 4b (K07): the bottom bar opens the shelf; by lift, then easy to hard, the next card, and a pick
  mark; qa "--es qa.redesign front"; waitlog "redesign live front" 10; waitlog "redesign live turned" 20
  mark; tapText "מסלולים" || qa "--es qa.redesign shelf"
  if waitlog "redesign shelf open" 15; then
    waitlog "redesign shelf center" 10 || fail "redesign: the shelf has no middle card"; rd_settled; shot redesign-shelf-lift
    mark; qa "--es qa.redesign shelf:sort:easy"; waitlog "redesign shelf sort easy" 10 || fail "redesign: the shelf's order did not change"
    rd_settled; shot redesign-shelf-easy
    mark; qa "--es qa.redesign shelf:next"; waitlog "redesign shelf center" 10 || fail "redesign: the next card did not come to the middle"; rd_settled; shot redesign-shelf-next
    # a tap on the mountain behind the open shelf picks nothing: no run card under the shelf (1.12.2026)
    # real touches (adb input, through the stage's own tap path, not the onChoose callback): a grid over the mountain, then a double tap
    mark; for xy in "0.30 0.25" "0.50 0.30" "0.70 0.35" "0.40 0.40" "0.60 0.22"; do set -- $xy; tap "$(awk "BEGIN{print int($W*$1)}")" "$(awk "BEGIN{print int($H*$2)}")"; sleep 0.4; done
    tap "$(awk "BEGIN{print int($W*0.5)}")" "$(awk "BEGIN{print int($H*0.3)}")"; tap "$(awk "BEGIN{print int($W*0.5)}")" "$(awk "BEGIN{print int($H*0.3)}")"; sleep 1.5
    if tail -n +"$((MARK + 1))" "$OUT/logcat.txt" | grep -E "SkiQa.*(redesign picture (tap|framed)|redesign live (chosen|framed))" > /dev/null; then fail "redesign: a real tap on the mountain while the shelf is open picked or framed a run"; fi
    rd_settled; shot redesign-shelf-tap
    mark; qa "--es qa.redesign shelf:sort:long"; sleep 1; rd_settled; shot redesign-shelf-long
    # tags sit on their run (dot on the line) and draw under the cards (2.12.2026): the next card puts a low run under the shelf
    mark; qa "--es qa.redesign shelf:next"; sleep 1; rd_settled; shot redesign-shelf-long-next
    # Pini's case: Tatra 1 in the middle, the pill on its own line (not a neighbour's), by difficulty and longest, then Tatra 2
    mark; qa "--es qa.redesign shelf:sort:easy"; sleep 1; mark; qa "--es qa.redesign shelf:to:Tatra_1"; sleep 2; rd_settled; shot redesign-shelf-tatra1-easy
    mark; qa "--es qa.redesign shelf:to:Tatra_2"; sleep 2; rd_settled; shot redesign-shelf-tatra2-easy
    mark; qa "--es qa.redesign shelf:sort:long"; sleep 1; mark; qa "--es qa.redesign shelf:to:Tatra_1"; sleep 2; rd_settled; shot redesign-shelf-tatra1-long
    mark; qa "--es qa.redesign shelf:sort:lift"; sleep 1
    # back (the system's, as Pini's swipe on 0.1.867) returns to the view before the shelf, the names on their places
    from=$(logline "redesign layer from" | sed 's/.*layer from //')
    mark; adb shell input keyevent KEYCODE_BACK
    # 25 s: on the emulator the mountain is drawn again after the shelf (textures, shadow, the band), up to 9 s at load 16
    if waitlog "redesign layer back" 25; then
      back=$(logline "redesign layer back" | sed 's/.*layer back //')
      [ "${back% drift*}" = "$from" ] || fail "redesign: back from the shelf did not return to the view before it ($from, now ${back% drift*})"
      [ "${back##* drift }" = "0" ] || fail "redesign: after back from the shelf the names sit ${back##* drift } px off their places"
      rd_settled; shot redesign-shelf-back
    else fail "redesign: back from the shelf did not return the view"; fi
  else fail "redesign: the shelf did not open"; fi
  # part 4b (K06): the runs from the top of Goodaura, and a pick from its sheet
  mark; qa "--es qa.redesign station:Goodaura"
  if waitlog "redesign station " 10; then rd_settled; shot redesign-station-goodaura
    mark; adb shell input keyevent KEYCODE_BACK
    if waitlog "redesign layer back" 25; then
      back=$(logline "redesign layer back" | sed 's/.*layer back //')
      [ "${back##* drift }" = "0" ] || fail "redesign: after back from the station the names sit ${back##* drift } px off their places"
      rd_settled; shot redesign-station-back
    else fail "redesign: back from the station did not return the view"; fi
  else fail "redesign: the sheet from the station did not open"; fi
  # the farthest pinch at the opening angle (Pini, 0.1.867: the mountain's cut edge over the sky), at dawn and at noon
  mark; qa "--es qa.redesign hour:7.2"; waitlog "redesign live hour" 10
  mark; qa "--es qa.redesign far"; waitlog "redesign live far" 10 && { rd_drawn; shot redesign-far-dawn; }
  mark; qa "--es qa.redesign hour:12"; waitlog "redesign live hour" 10; rd_drawn; shot redesign-far-noon
  # the far ground in detail (the designer's ring handoff, 25.11.2026): a low sun, the ridges' shade on the far
  # mountains; the shadow is worked out off the drawing thread, its time noted (the architect: 150 ms on a middling
  # phone, otherwise the outer ring has none)
  mark; qa "--es qa.redesign hour:16.4"; waitlog "redesign ring shadow" 20; rd_drawn; shot redesign-far-afternoon
  note "ring: $(logline 'redesign ring ready' | sed 's/.*ring ready //') triangles; shadow $(logline 'redesign ring shadow' | sed 's/.*ring shadow //'); band shadow $(logline 'redesign ring band shadow' | sed 's/.*band shadow //')"
  logline "redesign ring ready" | grep -q "relief true" || fail "redesign: the ring's relief map did not load"
  logline "redesign ring ready" | grep -q "band true" || fail "redesign: the band of the front seam did not load"
  # the front seam (the designer's step 4, Y03): the model's south edge from the front, close and from far, at noon and
  # in a low sun; the ground must go on as one, with no flat band and no line
  local sh; for sh in "12:noon" "16.4:afternoon"; do
    mark; qa "--es qa.redesign hour:${sh%%:*}"; waitlog "redesign live hour" 10
    mark; qa "--es qa.redesign 'look:0,22,2600,@-400:7300'"; waitlog "redesign live look" 10; rd_drawn; shot "redesign-seam-near-${sh#*:}"
    mark; qa "--es qa.redesign 'look:0,14,9000,@-400:7300'"; waitlog "redesign live look" 10; rd_drawn; shot "redesign-seam-far-${sh#*:}"
  done
  # and before step 4, the same two looks at noon (the architect's condition 4: the seam before and after)
  mark; qa "--es qa.redesign hour:12"; waitlog "redesign live hour" 10
  # the north edge too, from the north, close up (the architect's condition 5), and the frames on both: a slow turn of
  # 5 s each, with the seam and before it (the extra texture read), p50 and p99 noted, not a failure
  seam_frames() { # seam_frames <label>
    seen "redesign live drawn" 8; adb shell dumpsys gfxinfo "$PKG" reset > /dev/null 2>&1
    adb shell input swipe $((W * 3 / 10)) $((H / 3)) $((W * 7 / 10)) $((H / 3)) 5000
    local g; g=$(adb shell dumpsys gfxinfo "$PKG" 2>/dev/null | tr -d '\r')
    note "seam $1 frames: 50th $(sed -n 's/^50th percentile: //p' <<<"$g" | head -1), 99th $(sed -n 's/^99th percentile: //p' <<<"$g" | head -1)"
  }
  mark; qa "--es qa.redesign 'look:180,22,2600,@-400:-7300'"; waitlog "redesign live look" 10; rd_drawn; shot "redesign-seam-north-noon"
  mark; qa "--es qa.redesign 'look:0,14,9000,@-400:7300'"; waitlog "redesign live look" 10; rd_drawn; seam_frames after
  mark; qa "--es qa.redesign seam:off"; waitlog "redesign seam off" 30 || fail "redesign: the seam's before did not build"
  mark; qa "--es qa.redesign 'look:0,14,9000,@-400:7300'"; waitlog "redesign live look" 10; rd_drawn; seam_frames before
  mark; qa "--es qa.redesign 'look:0,22,2600,@-400:7300'"; waitlog "redesign live look" 10; rd_drawn; shot "redesign-seam-near-noon-before"
  mark; qa "--es qa.redesign 'look:0,14,9000,@-400:7300'"; waitlog "redesign live look" 10; rd_drawn; shot "redesign-seam-far-noon-before"
  mark; qa "--es qa.redesign 'look:180,22,2600,@-400:-7300'"; waitlog "redesign live look" 10; rd_drawn; shot "redesign-seam-north-noon-before"
  mark; qa "--es qa.redesign seam:on"; waitlog "redesign seam on" 30
  note "seam: $(logline 'redesign shadow total' | sed 's/.*shadow total //')"
  mark; qa "--es qa.redesign far"; waitlog "redesign live far" 10; rd_drawn
  # the frames with the far ground and without it (the architect's condition 7: relative, the emulator draws in software):
  # a slow turn for 5 s on each, counted from the mountain drawn again; noted, not a failure
  for rg in on off; do
    mark; qa "--es qa.redesign ring:$rg"; waitlog "redesign ring $rg" 10; seen "redesign live drawn" 8
    adb shell dumpsys gfxinfo "$PKG" reset > /dev/null 2>&1
    adb shell input swipe $((W * 3 / 10)) $((H / 3)) $((W * 7 / 10)) $((H / 3)) 5000
    gfx=$(adb shell dumpsys gfxinfo "$PKG" 2>/dev/null | tr -d '\r')
    note "ring $rg frames: $(sed -n 's/^Total frames rendered: //p' <<<"$gfx" | head -1) rendered, 50th $(sed -n 's/^50th percentile: //p' <<<"$gfx" | head -1), 90th $(sed -n 's/^90th percentile: //p' <<<"$gfx" | head -1), 99th $(sed -n 's/^99th percentile: //p' <<<"$gfx" | head -1)"
  done
  mark; qa "--es qa.redesign ring:on"; waitlog "redesign ring on" 10
  # (two intents back to back lost the turn's end on a busy emulator: let the first one's redraw settle, and give the turn longer)
  mark; qa "--es qa.redesign hour:off"; sleep 3; qa "--es qa.redesign front"; waitlog "redesign live turned" 40
  # the air of height changes the mountain too: at the opening, at noon, the picture without it and with it
  # (the architect's condition 6: no difference to see); the mean difference over the screen noted
  mark; qa "--es qa.redesign hour:12"; waitlog "redesign live hour" 10
  mark; qa "--es qa.redesign air:off"; waitlog "redesign air off" 10; rd_drawn; shot redesign-open-air-off
  mark; qa "--es qa.redesign air:on"; waitlog "redesign air on" 10; rd_drawn; shot redesign-open-air-on
  a=$(ls "$OUT"/shots/*-redesign-open-air-off.png | tail -1); b=$(ls "$OUT"/shots/*-redesign-open-air-on.png | tail -1)
  note "air of height at the opening: $(python3 -c "
from PIL import Image, ImageChops, ImageStat
x=Image.open('$a').convert('RGB'); y=Image.open('$b').convert('RGB'); d=ImageChops.difference(x,y)
m=ImageStat.Stat(d).mean; print('mean difference %.2f of 255, %.1f%% of pixels over 8' % (sum(m)/3, 100*sum(1 for p in d.convert('L').getdata() if p>8)/(d.width*d.height)))
" 2>/dev/null || echo 'not measured')"
  mark; qa "--es qa.redesign hour:off"; waitlog "redesign live hour" 10
  # part 4b (K08): the lenses, at noon (the sun) with a fresh report (open), and easy to hard; the sun as the suite has it (no sun: the sheet says so)
  mark; qa "--es qa.status fresh --es qa.redesign lens:sun"
  if waitlog "redesign lens sun" 20; then rd_settled; shot redesign-lens-sun; else fail "redesign: the sun lens did not draw"; fi
  mark; qa "--es qa.redesign lens:open"; waitlog "redesign lens open" 20 && { rd_settled; shot redesign-lens-open; } || fail "redesign: the open lens did not draw"
  mark; qa "--es qa.redesign lens:slope"; waitlog "redesign lens slope" 20 && { rd_settled; shot redesign-lens-slope; } || fail "redesign: the slope lens did not draw"
  mark; qa "--es qa.redesign lens:snow"; waitlog "redesign lens snow" 20 && { rd_settled; shot redesign-lens-snow; } || fail "redesign: the snow lens did not answer"
  mark; qa "--es qa.redesign lens:off --es qa.status none"; sleep 1
}

redesign3() {
  # the first part's second half, in a job of its own: from the village on
  rd_live_start redesign3
  # ש2 (W04): the mountain is one item for the screen reader, with the next and the previous run as its actions
  rd_settled; uidump; if grep -q 'content-desc="ההר\. מסלולים' "$OUT/ui.xml"; then note "screen reader: the mountain item is there"
  else fail "redesign: no mountain item for the screen reader (W04)"; fi
  # part 4b (K17): the village from the bottom bar, its picture, tags, pins and sheet, and back
  # the village's sign when it is on the screen, or the command (the sign may be under a sheet on a slow emulator)
  mark; if [ -n "$(where "הכפר")" ]; then tapText "הכפר"; else qa "--es qa.redesign village"; fi
  if waitlog "redesign village open" 20; then sleep 1.5; shot redesign-village
    mark; qa "--es qa.redesign village:full"; sleep 1; shot redesign-village-full
    # the games page (the UX pass: the cabin's row is gone; the menu's "משחקים" tile, opened by the hook); back to the mountain
    # (the emulator's build: the games are a page of their own; home and the mountain again by the commands)
    if qa "--es qa.tab games"; sleep 3; shot redesign-games-page; [ -n "$(where '~משחקים|איחוד כדורי')" ] || note "redesign: no games title on the page (see redesign-games-page)"; then qa "--es qa.tab home"; sleep 2
      mark; qa "--es qa.redesign open"; sleep 1; qa "--es qa.redesign live"; seen "redesign live drawn" 30; qa "--es qa.redesign season:off"; rd_settled
    else fail "redesign: the cabin's row was not in the village"; fi
    mark; qa "--es qa.redesign village:off"; sleep 1
  else fail "redesign: the village did not open"; fi
  # P.27 and L-1 (decision 109): one movable food map on the live model: chip "All" framed on open, the mountain chip, a pan
  # above the sheet, the village chip after a pan (its places in focus, the mountain's quiet dots), the sheet to half, a place chosen
  mark; qa "--es qa.redesign food"; waitlog "redesign food open" 10 || fail "redesign: the food screen did not open"
  seen "redesign food framed" 40 || fail "redesign: the food screen did not frame the village on open"
  seen "redesign food labels" 20 || fail "redesign: the food map's labels were not counted"
  rd_settled; shot redesign-food-peek
  mark; tapText "~על ההר"; seen "redesign food framed" 40 || fail "redesign: the mountain chip did not frame its places"
  rd_settled; shot redesign-food-mountain
  mark; drag $((W / 2)) $((H * 3 / 10)) $((W / 4)) $((H * 4 / 10)) 400; sleep 2; shot redesign-food-panned
  mark; tapText "~בכפר"; seen "redesign food framed" 40 || fail "redesign: the village chip did not frame its places"
  rd_settled; drag $((W / 2)) $((H * 3 / 10)) $((W / 2)) $((H * 4 / 10)) 400; sleep 2; shot redesign-food-village-panned
  # L-6: the pins follow the pose the picture is drawn with in the same frame. A slow fixed pan (W/3 left, 1.5 s), shot before,
  # in the middle of the move and after (a pin's offset from a fixed picture feature must be the same in all three), and the
  # app's own check: each frame, where every pin was placed against the stage's pose when the frame is drawn (max in px)
  rd_settled; shot redesign-food-pan-before
  mark; drag $((W * 2 / 3)) $((H * 3 / 10)) $((W / 3)) $((H * 3 / 10)) 1500 & sleep 0.8; shot redesign-food-pan-mid; wait
  if seen "redesign food drift max" 10; then
    dl=$(logline "redesign food drift max"); dv=$(echo "$dl" | sed -E 's/.*drift max ([0-9.]+) px.*/\1/'); note "food pan: $dl"
    awk -v v="$dv" 'BEGIN { exit !(v + 0 > 1.0) }' && fail "redesign: the food pins drifted $dv px from the picture while panning (L-6)"
  else fail "redesign: no food drift reading after the pan"; fi
  sleep 1; shot redesign-food-pan-after
  mark; drag $((W / 2)) $((H - $(dp 190))) $((W / 2)) $((H - $(dp 440))) 300; sleep 1.5; shot redesign-food-half
  xy=$(where "~(מסעדה|בית קפה)"); if [ -n "$xy" ]; then mark; tap $xy; seen "redesign food framed 1" 40 || fail "redesign: a place did not frame"; rd_settled; shot redesign-food-place
  else note "food: no row to choose"; fi
  mark; qa "--es qa.redesign food:off"; sleep 1
  # useful places and live cameras (canvas page svc, round 3): the menu's two tiles (SC1), the places screen on the food map's
  # pattern: All (SC2), a kind (SC3), help with the 112 row (SC4), a place card (SC5); the cameras chip on the mountain (SC10) and
  # the cameras mode in its three states: no reading (today, SC11), none live and some live (QA only, SC12, SC13)
  mark; qa "--es qa.redesign menu"; sleep 1.5; shot redesign-svc-menu; qa "--es qa.redesign menu:off"; sleep 1
  mark; qa "--es qa.redesign useful"; waitlog "redesign useful open" 10 || fail "redesign: the useful places screen did not open"
  seen "redesign food framed" 40 || note "useful: no frame on open"; rd_settled; shot redesign-svc-all
  mark; qa "--es qa.redesign food:off"; sleep 1; qa "--es qa.redesign useful:wc"; seen "redesign food framed" 40; rd_settled; shot redesign-svc-wc
  mark; qa "--es qa.redesign food:off"; sleep 1; qa "--es qa.redesign useful:help"; seen "redesign food framed" 40; rd_settled; shot redesign-svc-help
  [ -n "$(where '~112')" ] || fail "redesign: the help chip has no 112 row"
  mark; qa "--es qa.redesign food:off"; sleep 1; qa "--es qa.redesign useful:card"; seen "redesign food framed 1" 40 || note "useful: the card did not frame its place"; rd_settled; shot redesign-svc-card
  mark; qa "--es qa.redesign food:off"; sleep 1; rd_settled; shot redesign-svc-chip
  mark; qa "--es qa.redesign cams"; waitlog "redesign cams open" 10 || fail "redesign: the cameras mode did not open"
  seen "redesign food framed 4" 40 || note "cams: the four cameras were not framed"; rd_settled; shot redesign-svc-cams
  mark; qa "--es qa.redesign food:off"; sleep 1; qa "--es qa.redesign cams:none"; seen "redesign food framed" 40; rd_settled; shot redesign-svc-cams-none
  mark; qa "--es qa.redesign food:off"; sleep 1; qa "--es qa.redesign cams:some"; seen "redesign food framed" 40; rd_settled; shot redesign-svc-cams-some
  mark; qa "--es qa.redesign food:off"; sleep 1
  # the completion round, part 2 (Q01 to Q03): the lifts without a report (today), then with one (two closed, their
  # tags on the mountain), and one lift
  mark; qa "--es qa.status none --es qa.redesign lifts"; rd_settled; shot redesign-lifts-none
  mark; qa "--es qa.status fresh --es qa.redesign lifts:off"; rd_settled; shot redesign-lifts-tags
  mark; qa "--es qa.redesign lifts"; rd_settled; shot redesign-lifts-live
  mark; qa "--es qa.redesign lift:Goodaura"; waitlog "redesign lift panel Goodaura" 10 || fail "redesign: the lift's panel did not open"
  rd_settled; shot redesign-lift-panel
  mark; qa "--es qa.redesign lifts:off --es qa.status none"; sleep 1
  # the light by the clock again (the frames above held an hour), so "night" below is night
  mark; qa "--es qa.redesign hour:off"; waitlog "redesign live hour off" 10
  # part 2 (Q04, Q05): the meeting point, where (the pins and the three spots), a flag on a lift's top (its drop and the
  # sheet), cleared with its undo, and at night
  mark; qa "--es qa.redesign meet"; waitlog "redesign meet where" 10 || fail "redesign: the meeting point did not open"
  rd_settled; shot redesign-meet-where
  # a real touch on a pin, not a command (ק10 of the review of 25.11): its tappable place is 44 and reads its station's name
  # a pin above the sheet (under it the sheet takes the touch): the first one in the screen's top half
  local pin; uidump; pin=$(python3 - "$OUT/ui.xml" "$H" <<'PY'
import re, sys
import xml.etree.ElementTree as ET
h = int(sys.argv[2])
for n in ET.parse(sys.argv[1]).iter("node"):
    d = n.get("content-desc") or ""; b = re.match(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", n.get("bounds") or "")
    if not b or n.get("clickable") != "true" or not re.search(r"Goodaura|Kudebi|Sadzele|Tatra|Soliko|Pirveli", d): continue
    x0, y0, x1, y1 = map(int, b.groups())
    if x1 - x0 < 200 and 250 < (y0 + y1) // 2 < h * 0.5: print((x0 + x1) // 2, (y0 + y1) // 2); break
PY
)
  if [ -z "$pin" ]; then fail "redesign: no station pin to touch"; else
    mark; adb shell input tap $pin
    waitlog "redesign meet set" 10 || fail "redesign: a touch on the pin did not set a meeting ($pin)"
    mark; qa "--es qa.redesign meet:clear"; waitlog "redesign meet cleared" 10; sleep .5
  fi
  mark; qa "--es qa.redesign meet:lift:Goodaura"; waitlog "redesign meet set" 10 || fail "redesign: no flag on Goodaura's top"
  rd_settled; shot redesign-meet-set
  mark; qa "--es qa.redesign meet:share"; waitlog "redesign meet image file" 20 || fail "redesign: the meeting point's picture was not written"
  seen "redesign meet image file clean" 5 || fail "redesign: the meeting point's picture has a place in it"
  rd_settled; shot redesign-meet-share
  mark; qa "--es qa.redesign meet:share:off"; sleep .8
  mark; qa "--es qa.redesign meet:clear"; waitlog "redesign meet cleared" 10 || fail "redesign: the meeting point did not clear"
  rd_settled; shot redesign-meet-cleared
  mark; qa "--es qa.mode night --es qa.redesign meet:preset:end"; waitlog "redesign meet set" 10 || fail "redesign: the end of day spot did not set"
  rd_settled; shot redesign-meet-set-night
  mark; qa "--es qa.mode auto --es qa.redesign meet:off"; waitlog "redesign meet closed" 10; sleep 1
  # a meeting point's link from the site (Pini, 25.11.2026: never the old screen): the app comes forward on the mountain,
  # the meeting point open on that station
  mark; adb shell "am start -W -a android.intent.action.VIEW -d 'https://gudauri-ski-trip.vercel.app/?utm_source=app&utm_medium=share#meet/158744075b/0930/20270111' -p $PKG" > /dev/null
  waitlog "redesign link meet:station:158744075b" 15 || fail "redesign: the meeting point's link did not reach the mountain"
  if waitlog "redesign meet set 158744075b" 20; then rd_settled; shot redesign-meet-link; else fail "redesign: the meeting point's link did not open on its station"; fi
  seen "meet ready" 2 && fail "redesign: the meeting point's link opened the old screen"
  mark; qa "--es qa.redesign meet:clear"; waitlog "redesign meet cleared" 10; qa "--es qa.redesign meet:off"; waitlog "redesign meet closed" 10; sleep 1
  # a group's meetup today on the plain mountain (the flag from the phone's copy), then gone
  mark; qa "--es qa.redesign meet:flag"; waitlog "redesign meet flag" 10 || fail "redesign: no group flag"
  rd_settled; shot redesign-meet-group-flag
  mark; qa "--es qa.redesign meet:flag:off"; sleep .5
  # part 2 (Q07, Q08): "your trip" over the mountain: the empty card and its calendar, then the pass, swapped and torn
  mark; qa "--es qa.trip none"; sleep .5
  mark; qa "--es qa.redesign trip"; waitlog "redesign trip open empty" 10 || fail "redesign: the empty trip did not open"; rd_settled; shot redesign-trip-empty
  mark; qa "--es qa.redesign trip:cal"; waitlog "redesign trip calendar" 10; rd_settled; shot redesign-trip-calendar
  # the calendar after two taps (the way out and back: the range, the ski days with their dots and the summary line)
  mark; qa "--es qa.redesign cal:tap:2027-01-10"; waitlog "redesign trip calendar tap 2027-01-10" 10
  mark; qa "--es qa.redesign cal:tap:2027-01-15"; waitlog "redesign trip calendar tap 2027-01-15" 10; rd_settled; shot redesign-trip-calendar-range
  mark; qa "--es qa.redesign trip:off"; sleep .5
  mark; qa "--es qa.trip '$TRIP_HE'"; waitlog "trip set" 20
  mark; qa "--es qa.redesign trip"; waitlog "redesign trip open pass" 10 || fail "redesign: the trip pass did not open"; rd_settled; shot redesign-trip-pass
  mark; qa "--es qa.redesign trip:swap"; rd_settled; shot redesign-trip-return
  mark; qa "--es qa.redesign trip:tear"; rd_settled; shot redesign-trip-torn
  mark; qa "--es qa.mode night --es qa.redesign trip"; rd_settled; shot redesign-trip-night
  mark; qa "--es qa.mode auto --es qa.redesign trip:off"; sleep .5
  # part 5 (T09): the full form, from "edit": both cards, the number in place, ski days outside the trip, delete armed,
  # the night, and the return gone (one line, "add the return"); nothing is saved
  mark; qa "--es qa.redesign trip:form"; waitlog "redesign trip form edit" 10 || fail "redesign: the trip form did not open"; rd_settled; shot redesign-trip-form
  mark; qa "--es qa.redesign form:num"; sleep 1.5; shot redesign-trip-form-number
  adb shell input keyevent 4; sleep 1
  mark; qa "--es qa.redesign form:skiOut"; waitlog "redesign trip form ski outside" 10; sleep 1; shot redesign-trip-form-error
  mark; qa "--es qa.redesign form:arm"; waitlog "redesign trip delete armed" 10; sleep 1; shot redesign-trip-form-delete
  mark; qa "--es qa.mode night --es qa.redesign form:noRet"; rd_settled; shot redesign-trip-form-night
  mark; qa "--es qa.mode auto --es qa.redesign trip:off"; sleep .5
  # part 2 (Q09): the ski pass over the mountain, for the trip's four days, a child, and two weeks
  mark; qa "--es qa.redesign skipass"; waitlog "redesign skipass open" 10 || fail "redesign: the ski pass did not open"; rd_settled; shot redesign-skipass
  mark; qa "--es qa.redesign skipass:child"; waitlog "redesign skipass child" 10; rd_settled; shot redesign-skipass-child
  mark; qa "--es qa.redesign skipass:days:9"; waitlog "redesign skipass days 9" 10; rd_settled; shot redesign-skipass-9
  mark; qa "--es qa.mode night --es qa.redesign skipass:adult"; rd_settled; shot redesign-skipass-night
  mark; qa "--es qa.mode auto --es qa.redesign skipass:off"; sleep .5
  # part 2 (Q10): before the season, no report: the count of days, its sheet (the trip, the ski pass), and closed to the pill
  mark; qa "--es qa.status none --es qa.redesign season"; waitlog "redesign season shown" 10 || fail "redesign: the season count did not show"; rd_settled; shot redesign-season
  mark; qa "--es qa.mode night --es qa.redesign season"; rd_settled; shot redesign-season-night
  mark; qa "--es qa.mode auto --es qa.redesign season:off"; waitlog "redesign season closed" 10; rd_settled; shot redesign-season-pill
  # part 3 (R01 to R15, design/handoff/2026-11-23-redesign-people): the people over the mountain, with the pretend
  # server's group; an admin first (the account), then a guest in it, then nobody
  mark; qa "--es qa.group admin --es qa.redesign people:me"; waitlog "redesign people me account 1" 15 || fail "redesign: me (an account) did not open"; rd_settled; shot redesign-me
  mark; qa "--es qa.redesign people:settings"; waitlog "redesign people settings" 10; rd_settled; shot redesign-settings
  mark; qa "--es qa.redesign people:lang"; waitlog "redesign people lang" 10; rd_settled; shot redesign-language
  mark; qa "--es qa.redesign people:about"; waitlog "redesign people about" 10; rd_settled; shot redesign-about
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  mark; qa "--es qa.redesign people:group"; waitlog "redesign people group flights" 15 || fail "redesign: the group did not open on its flights"; rd_settled; shot redesign-group-flights
  for t in meetups scores members; do
    mark; qa "--es qa.redesign people:tab:$t"; waitlog "redesign people group $t" 10 || fail "redesign: the group's $t did not show"; sleep 1.5; shot "redesign-group-$t"
  done
  mark; qa "--es qa.mode night --es qa.redesign people:tab:meetups"; rd_settled; shot redesign-group-night
  mark; qa "--es qa.mode auto --es qa.redesign people:off"; waitlog "redesign people closed" 10
  # part 6 (U01, U03, U07 to U09, U11): the reminders' sheet before the phone's question, the notifications off, and the
  # group with no signal, a change refused, never kept and loading (the emulator's switches; its phone allows notifications)
  # the group opens on its own tab once the group is read (a moment after the sheet); only then the meetups tab
  mark; qa "--es qa.redesign people:group"; waitlog "redesign people group" 15; sleep 3
  mark; qa "--es qa.redesign people:tab:meetups"; waitlog "redesign people group meetups" 10 || fail "redesign: the meetups tab did not open"
  mark; qa "--es qa.redesign people:notifask"; waitlog "redesign edge notif ask" 10 || fail "redesign: the reminders sheet did not open"; sleep 1.5; shot redesign-edge-notif-ask
  tapText "לא עכשיו" || adb shell input keyevent 4; sleep 1
  mark; qa "--es qa.redesign people:notifoff"; waitlog "redesign edge notif off" 10 || fail "redesign: the notifications-off line did not show"; sleep 1; shot redesign-edge-notif-off
  mark; qa "--es qa.redesign people:notifon"; sleep .5
  mark; qa "--es qa.redesign people:edge:offline"; waitlog "redesign edge group offline" 10 || fail "redesign: the group's no-signal line did not show"; sleep 1; shot redesign-edge-group-offline
  mark; qa "--es qa.redesign people:edge:refused"; waitlog "redesign edge group refused" 10 || fail "redesign: the refused line did not show"; sleep 1; shot redesign-edge-group-refused
  mark; qa "--es qa.redesign people:edge:never"; waitlog "redesign edge group never saved" 10 || fail "redesign: the never-kept group did not show"; sleep 1; shot redesign-edge-group-never
  mark; qa "--es qa.redesign people:edge:loading"; sleep 1.5; shot redesign-edge-loading
  mark; qa "--es qa.redesign people:edge:off"; sleep .5
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  # U12: the consent to record the games, in the settings
  mark; qa "--es qa.redesign people:settings"; waitlog "redesign edge replay" 10 || fail "redesign: the replay consent box did not show"
  adb shell input swipe 540 1700 540 500 400; sleep 1; shot redesign-edge-replay
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  # U05: no signal on the mountain (the switch shows it without cutting the emulator's own network): in the season, with
  # no live report, the pill says "no recent information · no signal"
  mark; qa "--es qa.time 2027-01-12T10:00 --es qa.status stale --es qa.redesign net:off"; waitlog "redesign edge net off" 10 || fail "redesign: the no-signal switch did not take"; rd_settled; shot redesign-edge-offline-pill
  mark; qa "--es qa.status none --es qa.redesign net:auto"; sleep 1
  mark; qa "--es qa.redesign people:invite"; waitlog "redesign people invite" 15 || fail "redesign: the invite did not open"; rd_settled; shot redesign-invite
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  # completion part 5 (T01, T04 to T08), the admin's seed: a new group, the member's menu and the red rows, name and
  # dates, deleting the account (armed), the licences and one licence's text
  mark; qa "--es qa.redesign people:new"; waitlog "redesign people new" 10; rd_settled; shot redesign-new-group
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  mark; qa "--es qa.redesign people:group"; waitlog "redesign people group" 15; qa "--es qa.redesign people:tab:members"; waitlog "redesign people group members" 10
  mark; qa "--es qa.redesign people:menu"; waitlog "redesign people member menu" 10 || fail "redesign: the member's menu did not open"; sleep 1.5; shot redesign-member-menu
  mark; qa "--es qa.redesign people:closemenu"; sleep 1; qa "--es qa.redesign people:arm:remove"; waitlog "redesign people armed rm:" 10; sleep 1; shot redesign-member-remove
  mark; qa "--es qa.redesign people:namedates"; waitlog "redesign people name dates" 10; sleep 1.5; shot redesign-name-dates
  mark; qa "--es qa.redesign people:closemenu"; sleep 1; qa "--es qa.redesign people:arm:leave"; waitlog "redesign people armed leave" 10; sleep 1; shot redesign-leave-armed
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  mark; qa "--es qa.redesign people:delete"; waitlog "redesign people delete" 10; rd_settled; shot redesign-delete
  if tapText "מחיקת החשבון שלי"; then waitlog "redesign people delete armed" 10 && { sleep 1; shot redesign-delete-armed; }; fi
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  mark; qa "--es qa.redesign people:licenses"; waitlog "redesign people licenses" 10; rd_settled; shot redesign-licenses
  mark; qa "--es qa.redesign people:license:karantina"; waitlog "redesign people license karantina" 10 || fail "redesign: a licence's text did not show"; sleep 1; shot redesign-license-text
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  # T02, T03 with nobody signed in: "I'm already in the group" on the seeded code
  mark; qa "--es qa.group invited --es qa.redesign people:join:KZBQRM"; waitlog "redesign people join" 15; rd_settled; shot redesign-join
  mark; qa "--es qa.redesign people:reclaim"; waitlog "redesign people reclaim" 15 || fail "redesign: the reclaim list did not show"; rd_settled; shot redesign-reclaim
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  # T10: all the places near Goodaura's bottom station
  mark; qa "--es qa.redesign lift:Goodaura"; waitlog "redesign lift panel Goodaura" 15
  mark; qa "--es qa.redesign places:bottom"; waitlog "redesign places" 10 && { sleep 1.5; shot redesign-places; }
  mark; qa "--es qa.redesign lifts:off"; sleep 1
  mark; qa "--es qa.group member --es qa.redesign people:me"; waitlog "redesign people me guest" 15 || fail "redesign: me (a guest) did not open"; rd_settled; shot redesign-me-guest
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  # the menu as a group member: the group tile with its "+ מפגש" pill (P.28)
  mark; qa "--es qa.redesign menu"; waitlog "redesign menu open" 15 || fail "redesign: the menu did not open"; sleep 4; shot redesign-menu-member
  mark; qa "--es qa.redesign menu:off"; sleep 1
  mark; qa "--es qa.group none --es qa.redesign people:me"; waitlog "redesign people me nobody" 15 || fail "redesign: me (nobody) did not open"; rd_settled; shot redesign-me-nobody
  mark; qa "--es qa.redesign people:signin"; waitlog "redesign people signin" 10; rd_settled; shot redesign-signin
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  mark; qa "--es qa.redesign people:gate"; waitlog "redesign people gate" 10; rd_settled; shot redesign-gate
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  # row 18 of docs/QA.md section 5: the reminder opens the new design (Redesign.link), never today's home
  mark; qa "--es qa.redesign people:off"; sleep 1
  mark; qa "--es qa.remind next"; waitlog "reminder shown" 15 && { adb shell cmd statusbar expand-notifications
    for _ in 1 2 3 4 5 6; do [ -n "$(where "~בעוד רבע שעה")" ] && break; sleep 1; done; sleep 0.5; shot redesign-reminder
    mark; tapText "~בעוד רבע שעה" && { sleep 3; shot redesign-from-reminder
      { for _k in 1 2 3 4 5 6 7 8; do [ -n "$(where '~ימים למפגש|שליחה בוואטסאפ')" ] && break; sleep 2; done; [ -n "$(where '~ימים למפגש|שליחה בוואטסאפ')" ]; } || fail "redesign: the reminder did not open the new design (the meetup bar and sheet)"; } || adb shell cmd statusbar collapse; }
  # first-run hints v2 (HN00 to HN12): the emulator build has no timer, so a tap is the next hint and back closes them all
  # (the draining ring cannot be shot). The village pair first (it opens with the village sheet), then the mountain's six.
  # the mountain must be bare for the hints: the meeting sheet, the lifts and the season sheet closed first
  mark; qa "--es qa.redesign people:off"; sleep 1
  mark; qa "--es qa.redesign meet:off"; waitlog "redesign meet closed" 10; qa "--es qa.redesign lifts:off"; qa "--es qa.redesign season:off"; sleep 1
  mark; qa "--es qa.redesign village"; waitlog "redesign village open" 20; sleep 1
  mark; qa "--es qa.redesign hint:reset"; waitlog "redesign hint step trip" 15 && { sleep 1; shot redesign-hint-village-trip; }
  mark; tap $((W / 2)) $((H / 2)); waitlog "redesign hint step group" 10 && { sleep 1; shot redesign-hint-village-group; }
  mark; adb shell input keyevent 4; waitlog "redesign hint done hints_village" 10 || note "hints: the village pair did not close"
  mark; qa "--es qa.redesign village:off"; sleep 1
  # the mountain's six, one shot each
  mark; qa "--es qa.redesign hint:reset"; waitlog "redesign hint step run" 25 && { sleep 1; shot redesign-hint-1-run; }
  for id in find rec village mode me; do
    mark; tap $((W / 2)) $((H / 2)); waitlog "redesign hint step $id" 10 && { sleep 1; shot "redesign-hint-$id"; } || note "hints: no step $id"
  done
  mark; tap $((W / 2)) $((H / 2)); waitlog "redesign hint done hints_mountain" 10 || fail "redesign: the last hint did not end the sequence"
  # one in the night, one in English
  mark; qa "--es qa.mode night --es qa.redesign hint:reset"; waitlog "redesign hint step run" 25 && { sleep 1; shot redesign-hint-night; }
  mark; adb shell input keyevent 4; waitlog "redesign hint done hints_mountain" 10; qa "--es qa.mode auto"; sleep 1
  adb shell cmd locale set-app-locales "$PKG" --locales en > /dev/null 2>&1; sleep 3
  mark; qa "--es qa.redesign hint:reset"; waitlog "redesign hint step run" 25 && { sleep 1; shot redesign-hint-en; }
  mark; adb shell input keyevent 4; waitlog "redesign hint done hints_mountain" 10
  # the countdown tile (B8): closed, a tap opens its words, a tap on the open tile opens the season sheet (no big number)
  mark; qa "--es qa.status none"; sleep 2; rd_settled; shot redesign-season-tile
  if [ -n "$(where '~planned opening')" ]; then
    mark; tapText "~planned opening"; sleep 1; shot redesign-season-tile-open
    mark; tapText "~planned opening"; waitlog "redesign season tile sheet" 10 && { rd_settled; shot redesign-season-sheet-tile; }
  else note "the countdown tile was not on the screen"; fi
  mark; qa "--es qa.redesign season:off"; waitlog "redesign season closed" 10
  # B10: a long press on a button without words shows its name (held down while the shot is taken)
  adb shell cmd locale set-app-locales "$PKG" --locales he > /dev/null 2>&1; sleep 3
  xy=$(where "שכבות"); [ -n "$xy" ] && { hold $xy 2600 & hp=$!; sleep 1.3; shot redesign-name-pill; wait $hp; } || note "name pill: no layers button on the screen"
}
# the redesign's second half (parts 4 to 8), its own emulator job: a run of its own from a cold start, as the first half
redesign2() {
  rd_live_start redesign2
  # before the season the mountain is asleep under the countdown: a tap in the middle of it closes the card and
  # chooses no run under it (Pini, 25.11.2026: a tap there chose a run he had hardly seen)
  mark; qa "--es qa.redesign season"; waitlog "redesign season shown" 10
  sleep 2; shot redesign-season-asleep
  mark; tap $((W / 2)) $((H * 48 / 100))
  waitlog "redesign season closed wake" 10 || fail "redesign: a tap on the mountain before the season did not just close the countdown"
  sleep 2; tail -n +"$((MARK + 1))" "$OUT/logcat.txt" | grep -q "SkiQa.*redesign live chosen" && fail "redesign: a tap before the season chose a run"
  mark; qa "--es qa.redesign unpick"; sleep 1
  # completion part 4 (S02 to S04, S08): the first-time sheet, "where am I" on a run, out of the area, the compass
  mark; qa "--es qa.redesign where:ask"; waitlog "redesign where ask" 10 || fail "redesign: the where-am-I sheet did not open"; rd_settled; shot redesign-where-ask
  mark; qa "--es qa.redesign where:off"; sleep 1
  adb shell pm grant "$PKG" android.permission.ACCESS_FINE_LOCATION; adb shell pm grant "$PKG" android.permission.ACCESS_COARSE_LOCATION
  adb shell cmd location set-location-enabled true 2> /dev/null
  geo 42.482631 44.483401; sleep 1
  mark; qa "--es qa.redesign where"
  seen "redesign where run Tatra 2" 25 || { mark; geo 42.482631 44.483401; waitlog "redesign where run Tatra 2" 25; } || fail "redesign: where am I did not find Tatra 2"
  rd_settled; shot redesign-where-run
  mark; geo 41.7151 44.8271; waitlog "redesign where outside" 25 && { rd_settled; shot redesign-where-outside; }
  # since UX part 7 an outside reading turns the button off by itself after the far card (Far.kt), so "off" may already be logged
  # and a second "off" is no state change (no log): both are fine
  mark; qa "--es qa.redesign where:off"; seen "redesign where off" 10 || note "where: already off (the far card turned it off)"
  # S07: the run's full sheet (the conditions with a fresh forecast, the videos); then the compass once the view moved
  mark; qa "--es qa.weather fresh --es qa.redesign 'pick:Tatra 2'"; waitlog "redesign live framed Tatra 2" 20
  mark; qa "--es qa.redesign run:full"; waitlog "redesign run full Tatra 2" 15 || fail "redesign: the run's full sheet did not open"; sleep 2; rd_settled; shot redesign-run-full
  # K12: the film down Tatra 2 from the full sheet: it starts by itself, a stop, half way by the rail, the speed, the end
  mark; qa "--es qa.redesign ride"; waitlog "redesign ride open Tatra 2" 15 || fail "redesign: the film did not open"
  waitlog "redesign ride play" 10 || fail "redesign: the film did not start by itself"; sleep 3; seen "redesign live drawn" 8; shot redesign-ride-playing
  mark; qa "--es qa.redesign ride:stop"; sleep 1; qa "--es qa.redesign ride:1200"; waitlog "redesign ride at 1200" 10 || fail "redesign: the film did not move to 1,200 m"
  sleep 2; seen "redesign live drawn" 8; shot redesign-ride-standing
  mark; qa "--es qa.redesign ride:speed"; waitlog "redesign ride speed 2" 10 || fail "redesign: the film's speed did not change"
  mark; qa "--es qa.redesign ride:99999"; waitlog "redesign frame done" 30; sleep 1; seen "redesign live drawn" 8; shot redesign-ride-end
  mark; qa "--es qa.mode night"; sleep 2; seen "redesign live drawn" 8; shot redesign-ride-night; qa "--es qa.mode day"; sleep 1
  mark; qa "--es qa.redesign ride:close"; waitlog "redesign ride closed" 10 || fail "redesign: the film did not close"
  # the film on two more runs (Pini, 24.11.2026): the dot on the line and the camera on it, playing and stopped half way
  for rk in "Tatra 2" "Kikilo 1" "Kobi"; do
    mark; qa "--es qa.redesign unpick"; sleep .5
    mark; qa "--es qa.redesign 'pick:$rk'"; waitlog "redesign live framed $rk" 20 || { fail "redesign: $rk was not framed"; continue; }
    # the frames while the film plays, at night (where the beads froze the main thread, GUDI-ANDROID-B): no frame
    # over 2 s at the 99th percentile and no ANR
    qa "--es qa.mode night"; sleep 1
    mark; qa "--es qa.redesign ride"; waitlog "redesign ride open $rk" 15 || { fail "redesign: the film did not open on $rk"; continue; }
    waitlog "redesign ride play" 10 || fail "redesign: the film on $rk did not start by itself"
    # every QA intent pauses the app and its picture is drawn again (about a second, the textures): the frames are
    # counted only from the mountain drawn again, so they are the film's and not the test's
    seen "redesign live drawn" 8
    adb shell dumpsys gfxinfo "$PKG" reset > /dev/null 2>&1
    sleep 6; shot "redesign-ride-night-${rk// /-}"
    gfx=$(adb shell dumpsys gfxinfo "$PKG" 2>/dev/null | tr -d '\r')
    tot=$(sed -n 's/^Total frames rendered: //p' <<<"$gfx" | head -1); jank=$(sed -n 's/^Janky frames: //p' <<<"$gfx" | head -1)
    p99=$(sed -n 's/^99th percentile: \([0-9]*\)ms/\1/p' <<<"$gfx" | head -1)
    note "film frames $rk: ${tot:-?} rendered, janky ${jank:-?}, 99th ${p99:-?} ms"
    [ -n "$p99" ] && [ "$p99" -gt 2000 ] && fail "redesign: the film on $rk froze (99th percentile ${p99} ms)"
    adb shell dumpsys activity processes 2>/dev/null | grep -q "notResponding=true" && fail "redesign: an ANR during the film on $rk"
    mark; qa "--es qa.mode day"; sleep 1; seen "redesign live drawn" 8
    shot "redesign-ride-playing-${rk// /-}"
    mark; qa "--es qa.redesign ride:stop"; sleep 1; qa "--es qa.redesign ride:600"; waitlog "redesign ride at 600" 10
    sleep 2; seen "redesign live drawn" 8; shot "redesign-ride-standing-${rk// /-}"
    mark; qa "--es qa.redesign ride:close"; waitlog "redesign ride closed" 10 || fail "redesign: the film on $rk did not close"
  done
  # the film on every run (Pini, 25.11.2026: on Kikilo 1 it ended half way down the line, the camera in the snow):
  # a quarter, half and three quarters down the camera is over the snow and sees the dot; at the end the dot is on
  # an end of the drawn line (5 m), never half way down it, and the whole run is framed
  # every run in the app at once (the camera's sums, no frames: one by one they overran the part's time), then
  # Kikilo 1 on the screen: three quarters down, and at the end the whole run framed with the dot on the line's end
  rk="Kikilo 1"
  mark; qa "--es qa.redesign unpick"; sleep .5
  mark; qa "--es qa.redesign 'pick:$rk'"; waitlog "redesign live framed $rk" 20 || fail "redesign: $rk was not framed"
  mark; qa "--es qa.redesign ride"; waitlog "redesign ride open $rk" 15 || fail "redesign: the film did not open on $rk"
  len=$(logline "redesign ride open $rk" | sed 's/.* //')
  qa "--es qa.redesign ride:stop"; sleep .5
  # (the check lives in the film's screen, so it runs once a film is open)
  mark; qa "--es qa.redesign ride:all"
  if waitlog "redesign ride all [0-9]* bad" 60; then
    c=$(logline "redesign ride all [0-9]* bad"); note "film on every run: ${c##*ride all }"
    grep -q " bad 0" <<<"$c" || fail "redesign: the film fails on some runs: $(grep -o 'redesign ride all [^0-9].*' "$OUT/logcat.txt" | tr -d '\r' | tr '\n' ';')"
  fi
  at=$(( ${len:-0} * 75 / 100 ))
  mark; qa "--es qa.redesign ride:$at"; waitlog "redesign ride at $at" 10; sleep 1.2
  mark; qa "--es qa.redesign ride:check"; waitlog "redesign ride check $rk" 10
  c=$(logline "redesign ride check $rk"); grep -q "clear true" <<<"$c" || fail "redesign: the film's camera on $rk at 75% is in the snow: ${c##*SkiQa}"
  seen "redesign live drawn" 8; shot redesign-ride-kikilo-75
  mark; qa "--es qa.redesign ride:99999"; waitlog "redesign ride framed end" 10 || fail "redesign: the film's end on $rk did not frame the run"
  waitlog "redesign frame done" 30; sleep 1; seen "redesign live drawn" 8; shot redesign-ride-kikilo-end
  mark; qa "--es qa.redesign ride:check"; waitlog "redesign ride check $rk" 10
  c=$(logline "redesign ride check $rk"); e=$(sed -n 's/.* end \(-\{0,1\}[0-9]*\) .*/\1/p' <<<"$c")
  { [ -n "$e" ] && [ "${e#-}" -le 5 ]; } || fail "redesign: the film on $rk ends ${e:-?} m from an end of the line: ${c##*SkiQa}"
  # the whole run framed: the camera far back (the framing's 1,400 m and up), not left behind the dot at 760
  d=$(sed -n 's/.* cam \([0-9]*\) .*/\1/p' <<<"$c"); [ "${d:-0}" -ge 1400 ] || fail "redesign: the film's end on $rk is not framed (camera ${d:-?} m)"
  mark; qa "--es qa.redesign ride:close"; waitlog "redesign ride closed" 10
  # the sheets follow the finger (Pini, 24.11.2026): a pull up on the low run sheet opens the full one, a pull down
  # goes back to the low one, a slow short pull goes back into place, a flick down closes
  mark; qa "--es qa.redesign unpick"; sleep .5
  mark; qa "--es qa.redesign 'pick:Tatra 2'"; waitlog "redesign live framed Tatra 2" 20
  # the low sheet shows 900 ms after the framing (K10); wait for it
  sleep 3; mark; drag 540 1900 540 1350 350; waitlog "redesign pull up" 10 || fail "redesign: a pull up on the run sheet did not take"
  waitlog "redesign run full Tatra 2" 10 || fail "redesign: a pull up did not open the full sheet"; sleep 1; rd_settled; shot redesign-pull-full
  mark; drag 540 1250 540 2200 450; waitlog "redesign pull down" 10 || fail "redesign: a pull down on the full sheet did not take"
  waitlog "redesign run low" 10 || fail "redesign: a pull down did not go back to the low sheet"
  sleep 1; mark; drag 540 1900 540 1980 900; waitlog "redesign pull back" 10 || fail "redesign: a short pull did not go back into place"
  sleep 1; shot redesign-pull-back
  mark; drag 540 1700 540 2350 150; waitlog "redesign pull down" 10 || fail "redesign: a flick down did not close the run sheet"
  # S08: no compass on the opening view (a run framed or let go is no turn), then after a real turn of 40 degrees
  # (a slow emulator: the way home may still be turning; wait until the compass has gone, when it was shown at all)
  mark; qa "--es qa.redesign unpick"; sleep .5; qa "--es qa.redesign home"; sleep 2; seen "redesign compass gone" 20 || true
  mark; qa "--es qa.redesign turn:40"; waitlog "redesign compass shown" 15 && { rd_settled; shot redesign-compass; }
  mark; qa "--es qa.redesign home"; waitlog "redesign compass gone" 15 || fail "redesign: the compass did not go after home"
  # S01 at night (the review of 24.11): the opening view, nothing chosen, the night picture
  mark; qa "--es qa.mode night"; sleep 3; rd_settled; shot redesign-live-night; qa "--es qa.mode auto"; sleep 1.5
  # S09: the first hint, a ring on a blue run near the middle (the debug build shows it only when asked)
  # (version 2: a guided sequence; a tap anywhere is the next hint, back closes it all)
  mark; qa "--es qa.redesign hint:reset"; waitlog "redesign hint step run" 15 && { sleep 1; shot redesign-hint-run; }
  mark; tap $((W / 2)) $((H / 2)); waitlog "redesign hint step find" 10 || fail "redesign: a tap did not move the hint on"
  mark; adb shell input keyevent 4; waitlog "redesign hint done hints_mountain" 10 || fail "redesign: back did not close the hints"
  mark; qa "--es qa.redesign unpick"; sleep 1; qa "--es qa.redesign home"; sleep 1
  # S05, S06: "the mountain now" on the weather tab, with a fresh forecast and with none
  mark; qa "--es qa.weather fresh --es qa.redesign weather"; waitlog "redesign weather fresh" 15 || fail "redesign: the weather tab did not open"; rd_settled; shot redesign-now-weather
  qa "--es qa.redesign unpick"; sleep .5
  mark; qa "--es qa.weather none --es qa.redesign weather"; waitlog "redesign weather none" 15; rd_settled; shot redesign-now-weather-none
  # part 6 (U06): an old forecast, the last values and a line saying how old
  mark; qa "--es qa.weather stale --es qa.redesign weather"; waitlog "redesign weather stale" 15; rd_settled; shot redesign-edge-weather-stale
  mark; qa "--es qa.redesign lifts"; sleep 1; rd_settled; shot redesign-now-lifts
  mark; qa "--es qa.redesign lifts:off"; sleep 1
  mark; qa "--es qa.mode auto --es qa.redesign painted"; waitlog "redesign live closed" 10; sleep 1.5; shot redesign-live-back
  qa "--es qa.mode auto --es qa.redesign close"; sleep 1.5; shot redesign-closed
  # round 4 (board L06): the sample day on the mountain, its lines of light by speed and the dotted rides, by day and
  # at night (the debug build shows it only once asked: qa.redesign day)
  mark; qa "--es qa.mode day --es qa.redesign day"; sleep 1
  mark; qa "--es qa.tab days/sample"; waitlog "redesign day open" 20 || fail "redesign: the day on the mountain did not open"
  waitlog "redesign live day drawn .* day" 60 || fail "redesign: the day was not drawn on the mountain"
  sleep 3; shot redesign-day
  # board L08, the day in a minute: three held moments of the film (its clock in seconds), the light of their hour
  for sec in 8 25 60; do
    mark; qa "--es qa.redesign 'film:$sec'"; waitlog "redesign day film held $sec" 15 || fail "redesign: the film did not hold $sec"
    sleep 4; seen "redesign live drawn" 8; shot "redesign-day-film-$sec"
  done
  mark; qa "--es qa.redesign film:off"; waitlog "redesign day film off" 10; sleep 2
  # the ridge of the day and its timeline (board L07)
  mark; qa "--es qa.redesign ridge"; waitlog "redesign day ridge" 15 || fail "redesign: the ridge did not open"
  sleep 2; shot redesign-day-ridge
  # one descent as a film (board L09): the longest, at its end
  mark; qa "--es qa.redesign runfilm"; waitlog "redesign run film end" 20 || fail "redesign: the descent's film did not end"
  sleep 1; shot redesign-run-film
  mark; qa "--es qa.redesign runfilm:off"; sleep 1
  # the story of the day (board L10)
  mark; qa "--es qa.redesign story"; waitlog "redesign day story" 15 || fail "redesign: the story did not open"
  sleep 2; shot redesign-day-story
  # board L11: what leaves the phone; the one-minute video made here (MediaCodec) and saved, never a place in it
  mark; qa "--es qa.redesign share"; waitlog "redesign share open" 15 || fail "redesign: the share sheet did not open"
  sleep 2; shot redesign-share
  mark; qa "--es qa.redesign share:off"; sleep 1
  mark; qa "--es qa.redesign story:off"; sleep 1
  mark; qa "--es qa.redesign ridge:off"; sleep 2
}

# the one-minute video of board L11 (MediaCodec, about 16 MB), in a part of its own: after it, three runs of redesign2
# lost the emulator, and the part's end checks with it (25.11.2026). The sample day on the mountain, its story, the share
# sheet, and the video made and saved, never a place in it.
rd_picture() { # the opening on the picture (Stage, 25.11.2026): the picture, a tap on it, night, English, and back to live
  mark; qa "--es qa.redesign show:photo"; waitlog "redesign stage picture" 20 || fail "redesign: the picture did not come in"
  waitlog "redesign picture drawn" 30 || fail "redesign: the picture was not drawn"; sleep 2; shot redesign-picture-day
  rd_live_touch "Tatra 2" && { waitlog "redesign picture framed Tatra 2" 10; sleep 2; shot redesign-picture-chosen; } || fail "redesign: a tap on the picture did not choose Tatra 2"
  rd_live_back
  qa "--es qa.mode night"; sleep 3; shot redesign-picture-night; qa "--es qa.mode day"; sleep 1
  # the new locale draws the screen again at once: the mark before it; ask for the picture again in case the process restarted
  # the new locale draws the screen again at once (qa() marks too, so wait before asking); if the process restarted
  # and the emulator's flag for the picture went with it, ask for the picture again
  mark; adb shell cmd locale set-app-locales "$PKG" --locales en > /dev/null 2>&1
  seen "redesign picture drawn" 20 || { qa "--es qa.redesign live"; sleep 1; qa "--es qa.redesign show:photo"
    waitlog "redesign picture drawn" 40 || fail "redesign: the picture was not drawn in English"; }
  qa "--es qa.redesign season:off"; sleep 3; shot redesign-picture-en
  qa "--es qa.mode night"; sleep 3; shot redesign-picture-en-night; qa "--es qa.mode day"; sleep 1
  mark; adb shell cmd locale set-app-locales "$PKG" --locales he > /dev/null 2>&1
  seen "redesign picture drawn" 20 || { qa "--es qa.redesign live"; sleep 1; qa "--es qa.redesign show:photo"; waitlog "redesign picture drawn" 40; }
  qa "--es qa.redesign season:off"; sleep 2
  # back to live: the picture lets its images go before the live model draws (never both, the architect's condition 3)
  mark; qa "--es qa.redesign show:live"; waitlog "redesign live drawn" 60 || fail "redesign: the live model did not come back"
  local log; log=$(tail -n +"$((MARK + 1))" "$OUT/logcat.txt")
  local pc ld; pc=$(grep -n "redesign picture closed" <<< "$log" | head -1 | cut -d: -f1); ld=$(grep -n "redesign live drawn" <<< "$log" | head -1 | cut -d: -f1)
  [ -n "$pc" ] && [ -n "$ld" ] && [ "$pc" -lt "$ld" ] || fail "redesign: the picture was still held when the live model drew"
  mark; qa "--es qa.redesign season:off"; sleep 2
}
# the Kobi side of the picture (30.11.2026, Pini sees no sharp picture on the phone): the picture, wait for the seven
# side images, tap the tag, shoot the turned face by day, night and in English. By hand only (scenario kobi).
kobi() {
  rd_live_start kobi
  mark; qa "--es qa.redesign show:photo"; waitlog "redesign stage picture" 20 || fail "kobi: the picture did not come in"
  waitlog "redesign picture drawn" 30 || fail "kobi: the picture was not drawn"; sleep 2; shot kobi-front-day
  waitlog "redesign kobi set arrived .* 7/7" 120 || fail "kobi: the seven side pictures did not arrive"
  tapText "צד Kobi"; waitlog "redesign picture turned kobi" 20 || fail "kobi: the picture did not turn"
  sleep 2; shot kobi-turned-day
  qa "--es qa.mode night"; sleep 4; shot kobi-turned-night; qa "--es qa.mode day"; sleep 3
  mark; adb shell cmd locale set-app-locales "$PKG" --locales en > /dev/null 2>&1
  seen "redesign picture drawn" 20 || { qa "--es qa.redesign live"; sleep 1; qa "--es qa.redesign show:photo"; waitlog "redesign picture drawn" 40; }
  qa "--es qa.redesign season:off"; sleep 3; shot kobi-front-en
  tapText "Kobi side" && { waitlog "redesign picture turned kobi" 20; sleep 2; shot kobi-turned-en
    qa "--es qa.mode night"; sleep 4; shot kobi-turned-en-night; qa "--es qa.mode day"; sleep 2
    # the card closed: the compass at the designed place
    mark; qa "--es qa.redesign unpick"; waitlog "redesign live unpicked" 10; sleep 2; shot kobi-closed-en
    qa "--es qa.mode night"; sleep 4; shot kobi-closed-en-night; qa "--es qa.mode day"; sleep 2; }
  mark; adb shell cmd locale set-app-locales "$PKG" --locales he > /dev/null 2>&1
  sleep 2
  grep -h "redesign kobi\|redesign picture\|SkiQa.*kobi" "$OUT/logcat.txt" | tail -60 > "$OUT/kobi-log.txt" || true
}

# memory of the app, the guest and (redesign5) the host, for the diagnosis of the emulator that goes away at the end
memlog() { { echo "== $1 $(date +%T)"; adb shell dumpsys meminfo "$PKG" 2>&1 | grep -E "TOTAL PSS|TOTAL  |Native Heap|Java Heap|Graphics|Private Other" | head -8; adb shell head -6 /proc/meminfo 2>&1; adb shell pidof "$PKG" 2>&1 | sed 's/^/pid /'; } >> "$OUT/mem.txt" 2>&1; }

redesign5() {
  ( while :; do echo "== $(date +%T)"; free -m; sleep 30; done >> "$OUT/host-free.txt" 2>&1 ) & HOSTFREE=$!
  rd_live_start redesign5
  rd_picture
  mark; qa "--es qa.mode day --es qa.redesign day"; sleep 1
  mark; qa "--es qa.tab days/sample"; waitlog "redesign day open" 20 || fail "redesign: the day on the mountain did not open"
  waitlog "redesign live day drawn .* day" 90 || fail "redesign: the day was not drawn on the mountain"
  mark; qa "--es qa.redesign story"; waitlog "redesign day story" 15 || fail "redesign: the story did not open"
  mark; qa "--es qa.redesign share"; waitlog "redesign share open" 15 || fail "redesign: the share sheet did not open"
  sleep 2
  memlog "before the share video"
  if [ -f "$(dirname "$0")/redesign5-noshare" ]; then note "redesign5: the share video step is skipped (diagnosis, file redesign5-noshare)"
  else
  mark; qa "--es qa.redesign share:video"
  if waitlog "redesign share video made" 1200; then waitlog "redesign share saved video true" 30 || fail "redesign: the video was not saved"; sleep 1; shot redesign-share-video; memlog "after share saved video"
  else fail "redesign: the one-minute video was not made"; fi
  fi
  mark; qa "--es qa.redesign share:off"; sleep 1; memlog "after share:off"
  mark; qa "--es qa.redesign story:off"; sleep 1; memlog "after story:off"
  sleep 5; memlog "5 s later"
  kill "$HOSTFREE" 2> /dev/null || true
}

redesign4() {
  # the second part's second half, in a job of its own: recording (it starts the app itself)
  rd_prep redesign4
  # board L01: the first time, the sheet before the system's location question (revoking restarts the app)
  adb shell pm revoke "$PKG" android.permission.ACCESS_FINE_LOCATION; adb shell pm revoke "$PKG" android.permission.ACCESS_COARSE_LOCATION; sleep 1; mark
  adb shell "am start -W -n $ACT --es qa.mode day --es qa.redesign day --es qa.dayrec ask" > /dev/null
  if waitlog "redesign rec first" 90; then sleep 2; shot redesign-rec-first; else fail "redesign: the first-time sheet did not open"; fi
  adb shell input keyevent KEYCODE_BACK; sleep 1
  # X01, X02 (handoff 2026-11-24-redesign-day-dialogs): "the day was cut" (back does not close it) and "before recording"
  # for each reason, by day and at night
  for md in day night; do
    mark; qa "--es qa.mode $md --es qa.redesign day --es qa.dayrec cut"; waitlog "redesign day cut" 15 || fail "redesign: the cut day window did not open"
    sleep 2; shot "redesign-day-cut-$md"
    adb shell input keyevent KEYCODE_BACK; sleep 1; seen "redesign day cut close" 2 && fail "redesign: back closed the cut day"
    qa "--es qa.dayrec uncut"; sleep 1
    for why in perm precise off; do
      [ "$md" = night ] && [ "$why" != perm ] && continue
      mark; qa "--es qa.mode $md --es qa.dayrec blocked:$why"; waitlog "redesign day blocked $why" 15 || fail "redesign: the blocked window ($why) did not open"
      sleep 2; shot "redesign-day-blocked-$why-$md"
      qa "--es qa.dayrec blocked:"; sleep 1
    done
  done
  qa "--es qa.mode day"; sleep 1
  # boards L02, L03: recording on the mountain. Before the first reading the search, then a walk down Tatra 2 drawn
  # behind the dot; "hold to finish" held for 1.5 s ends the day and opens it on the mountain
  adb shell pm grant "$PKG" android.permission.POST_NOTIFICATIONS > /dev/null 2>&1 || true
  adb shell pm grant "$PKG" android.permission.ACCESS_FINE_LOCATION; adb shell pm grant "$PKG" android.permission.ACCESS_COARSE_LOCATION
  adb shell cmd location set-location-enabled true 2> /dev/null
  # the live screen opened first and the mountain drawn, then the recording started: the search shows on the drawn
  # mountain before the emulator's first fix (about 4 s after the tap); the test build's meter bar off (qa.stats off)
  mark; qa "--es qa.mode day --es qa.stats off --es qa.tab day"; waitlog "redesign rec open" 20 || fail "redesign: the live screen on the mountain did not open"
  waitlog "redesign live drawn" 60 || fail "redesign: the mountain was not drawn under the live screen"
  # the emulator's own place is in California: a first reading there is "far from the mountain" (UX part 7) and the far sheet
  # covers the live screen, so the emulator is put on the mountain before the recording starts
  geo 42.482631 44.483401
  mark; qa "--es qa.dayrec start"; waitlog "dayrec start result Started" 20 || fail "redesign: the recording did not start"
  # each command (an intent) pauses the activity and the GL context goes: the mountain is back once it is drawn again
  # (ש5 of the review of 24.11 was this gap: the shot came before it); before the emulator's first fix (~3.6 s)
  seen "redesign live drawn" 4 || true; shot redesign-rec-search
  geo 42.482631 44.483401; dayrec_walk 10; sleep 7; shot redesign-rec-live
  # completion part 1 (P01 to P03): standing, next to a lift and a break, held (the emulator cannot stand for minutes)
  mark; qa "--es qa.redesign stage:standing"; waitlog "redesign rec stage standing" 10 || fail "redesign: no standing sheet"; rd_settled; shot redesign-rec-standing
  # part 6 (U04): recording with the notifications off, the line above the buttons (the emulator's switch)
  mark; qa "--es qa.redesign rec:nonotif"; waitlog "redesign edge rec no notif" 10 || fail "redesign: the no-notifications line did not show"; sleep 1; shot redesign-edge-rec-nonotif; qa "--es qa.redesign rec:notif"; sleep .5
  mark; qa "--es qa.redesign stage:near"; waitlog "redesign rec stage near_lift" 10 || fail "redesign: no sheet next to a lift"; rd_settled; shot redesign-rec-near-lift
  mark; qa "--es qa.redesign stage:break"; waitlog "redesign rec stage break" 10 || fail "redesign: no break screen"; rd_settled; shot redesign-rec-break
  mark; qa "--es qa.redesign stage:standing"; waitlog "redesign rec stage standing" 10
  # "see the day": the day so far over the live screen, the recording going on; back returns to it
  if tapText "לראות את היום"; then
    waitlog "redesign day open" 30 || fail "redesign: see the day did not open the day so far"; sleep 5; shot redesign-rec-see-day
    mark; adb shell input keyevent 4; waitlog "redesign day closed" 15 || fail "redesign: back from the day so far did not return"; sleep 1
  else fail "redesign: no see the day on the standing sheet"; fi
  # board L05: the permanent notification while recording (the run, no live speed)
  adb shell cmd statusbar expand-notifications; sleep 2; shot redesign-rec-notice; adb shell cmd statusbar collapse; sleep 1
  # on the standing sheet finish is held as well (completion part 1, section 2)
  xy=$(where "סיום")
  if [ -n "$xy" ]; then
    mark; adb shell input swipe $xy $xy 1600; waitlog "redesign rec sheet hold done" 10 || fail "redesign: hold to finish did not end the day"
    waitlog "redesign day open" 30 || fail "redesign: the ended day did not open on the mountain"; sleep 5; shot redesign-rec-ended
  else fail "redesign: no hold to finish on the live screen"; qa "--es qa.dayrec stop"; qa "--es qa.tab days/sample"; waitlog "redesign day open" 20; fi
  # the same day, still open on the mountain, at night
  mark; qa "--es qa.mode night"; waitlog "redesign live day drawn .* night" 40 || fail "redesign: the day was not drawn at night"
  sleep 3; shot redesign-day-night
  qa "--es qa.mode auto --es qa.tab home"; waitlog "redesign day closed" 15; sleep 1
  # completion part 1 (P04): one descent, its pill, and its card once it ends (stopped here by hand: no reason line)
  mark; qa "--es qa.mode day --es qa.stats off --es qa.tab day"; waitlog "redesign rec open" 20 || fail "redesign: the live screen did not open for one descent"
  waitlog "redesign live drawn" 60
  mark; qa "--es qa.dayrec startrun"; waitlog "dayrec start result Started" 20 || fail "redesign: one descent did not start"
  geo 42.482631 44.483401; dayrec_walk 8; sleep 3; shot redesign-rec-one
  mark; qa "--es qa.dayrec stop"
  if waitlog "redesign run done card" 60; then sleep 4; shot redesign-run-done; else fail "redesign: the card of one descent did not show"; fi
  mark; adb shell input keyevent 4; sleep 2
  qa "--es qa.mode auto --es qa.tab home"; sleep 1
  # board L12: my days, with the sample day (the reference tool's whole day, 11.1.2027) recorded as a day and the trip
  # around it, so the trip's card shows its lines (the day just ended is outside it, a row of its own)
  local fxd; fxd="$(cd "$(dirname "$0")/../../.." && pwd)/tools/fixtures"
  adb push "$fxd/dayrec-logs/full_day.jsonl" "/sdcard/Android/data/$PKG/files/replay.jsonl" > /dev/null
  mark; qa "--es qa.dayrec replay"; waitlog "dayrec replay analysis=" 180 || fail "redesign: the sample day was not recorded for my days"
  d=2027-01-11
  mark; qa "--es qa.mode day --es qa.trip '{\"v\":1,\"out\":{\"date\":\"$d\",\"flight\":\"\",\"from\":\"TLV\",\"to\":\"TBS\"},\"ski\":{\"from\":\"$d\",\"to\":\"$d\"}}' --es qa.tab days"
  if waitlog "redesign days [1-9][0-9]* mountain" 30; then sleep 2; shot redesign-days; else fail "redesign: my days did not show the trip"; fi
  # completion part 1 (P05): your records, from the card at the top of my days (the replayed day counts; the example day does not)
  mark; qa "--es qa.redesign records"; if waitlog "redesign records [1-6] mountain" 40; then sleep 2; shot redesign-records; else fail "redesign: the records did not show on the mountain"; fi
  qa "--es qa.redesign records:off"; sleep 1
  # S10 (the review of 24.11): "me" with my days as its first row, now that a day is recorded
  adb shell am force-stop "$PKG"; sleep 1; mark
  adb shell "am start -W -n $ACT --es qa.tab home --es qa.mode auto --es qa.redesign open" > /dev/null; waitlog "redesign ready" 75; sleep 2
  # the restart forgets the run's switches: the day on the mountain (round 4) and the live model
  qa "--es qa.redesign day"; sleep 1
  mark; qa "--es qa.redesign live"; waitlog "redesign live open" 15; seen "redesign live drawn" 60 || true
  mark; qa "--es qa.group member --es qa.redesign people:me"; waitlog "redesign people me days [1-9]" 20 && { rd_settled; shot redesign-me-days; } || fail "redesign: me did not show my days"
  mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
  # completion part 1 (P04) with a descent: the sample day replayed as one descent, its card (the film, the four
  # numbers, why it stopped, the three buttons, "here you flew")
  mark; qa "--es qa.dayrec replayrun"; waitlog "dayrec replay analysis=" 180 || fail "redesign: the descent was not replayed"
  local rid; rid=$(tail -n +"$((MARK + 1))" "$OUT/logcat.txt" | grep -m1 "SkiQa.*dayrec replay id " | sed 's/.*dayrec replay id //' | tr -d '\r ')
  mark; qa "--es qa.tab days/$rid"
  if waitlog "redesign run done card descent" 60; then sleep 4; shot redesign-run-done-descent; else fail "redesign: the card of one descent with a descent did not show"; fi
  adb shell input keyevent 4; sleep 1
  qa "--es qa.mode auto --es qa.trip none --es qa.tab home"; sleep 1
  # part 7 (V02 to V10): the three screens of the boards in Russian, Georgian and English: standing in the ski day, the
  # ski pass and the group's meetups, with the new font chain (no letter falls to another font in a word)
  for lc in ru ka en; do
    adb shell cmd locale set-app-locales "$PKG" --locales "$lc" > /dev/null 2>&1; sleep 3
    adb shell am force-stop "$PKG"; sleep 1; mark
    adb shell "am start -W -n $ACT --es qa.tab home --es qa.mode day --es qa.redesign open" > /dev/null
    waitlog "redesign ready" 75 || { fail "redesign: the mountain did not open in $lc"; continue; }
    mark; qa "--es qa.redesign live"; waitlog "redesign live open" 15; waitlog "redesign live drawn" 60
    mark; qa "--es qa.redesign skipass"
    if waitlog "redesign skipass open" 10; then rd_settled; shot "redesign-$lc-skipass"; else fail "redesign: the ski pass did not open in $lc"; fi
    qa "--es qa.redesign skipass:off"; sleep .5
    mark; qa "--es qa.group admin --es qa.redesign people:group"; waitlog "redesign people group" 15
    mark; qa "--es qa.redesign people:tab:meetups"
    if waitlog "redesign people group meetups" 10; then sleep 1.5; shot "redesign-$lc-meetups"; else fail "redesign: the meetups did not show in $lc"; fi
    mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
    mark; qa "--es qa.redesign day --es qa.stats off --es qa.tab day"; waitlog "redesign rec open" 20; waitlog "redesign live drawn" 60
    mark; qa "--es qa.dayrec start"; waitlog "dayrec start result Started" 20
    geo 42.482631 44.483401; dayrec_walk 4; sleep 3
    mark; qa "--es qa.redesign stage:standing"
    if waitlog "redesign rec stage standing" 10; then sleep 1.5; shot "redesign-$lc-standing"; else fail "redesign: no standing sheet in $lc"; fi
    qa "--es qa.dayrec stop"; sleep 3; qa "--es qa.tab home"; sleep 1
  done
  adb shell cmd locale set-app-locales "$PKG" --locales he > /dev/null 2>&1; sleep 3
  # part 8 (W01 to W03): the largest text (200 percent): the mountain, standing in the ski day and the meetups
  adb shell settings put system font_scale 2.0; adb shell am force-stop "$PKG"; sleep 1; mark
  adb shell "am start -W -n $ACT --es qa.tab home --es qa.mode day --es qa.redesign open" > /dev/null
  if waitlog "redesign ready" 75; then
    mark; qa "--es qa.redesign live"; waitlog "redesign live open" 15; waitlog "redesign live drawn" 60; rd_settled; shot redesign-big-mountain
    mark; qa "--es qa.group admin --es qa.redesign people:group"; waitlog "redesign people group" 15
    mark; qa "--es qa.redesign people:tab:meetups"; waitlog "redesign people group meetups" 10 && { sleep 1.5; shot redesign-big-meetups; }
    mark; qa "--es qa.redesign people:off"; waitlog "redesign people closed" 10
    # the reviewer's pass (24.11.2026): every area once in the largest text
    rd_areas big
    mark; qa "--es qa.redesign day --es qa.stats off --es qa.tab day"; waitlog "redesign rec open" 20; waitlog "redesign live drawn" 60
    mark; qa "--es qa.dayrec start"; waitlog "dayrec start result Started" 20; geo 42.482631 44.483401; dayrec_walk 4; sleep 3
    mark; qa "--es qa.redesign stage:standing"; waitlog "redesign rec stage standing" 10 && { sleep 1.5; shot redesign-big-standing; }
    qa "--es qa.dayrec stop"; sleep 3; qa "--es qa.tab home"; sleep 1
  else fail "redesign: the mountain did not open in large text"; fi
  adb shell settings put system font_scale 1.0; sleep 2
  # and every area once at night, in the usual text
  adb shell am force-stop "$PKG"; sleep 1; mark
  adb shell "am start -W -n $ACT --es qa.tab home --es qa.mode night --es qa.redesign open" > /dev/null
  if waitlog "redesign ready" 75; then
    mark; qa "--es qa.redesign live"; waitlog "redesign live drawn" 60; rd_settled
    rd_areas night
  else fail "redesign: the mountain did not open for the night pass"; fi
  qa "--es qa.mode day"; sleep 1
}

# ---- the store screenshots (Google Play: portrait 9:16) ----
# a 1080x1920 screen, a clean status bar (demo mode), no measuring bar; the files go to $OUT/store
store() {
  mkdir -p "$OUT/store"
  local k=0
  # the sample day and its story are shot first (the app slows down after many scenes), the names keep the list order
  sshot() { case "$1" in mountain) k=1;; run) k=2;; sunset) k=3;; night) k=4;; morning) k=5;; lifts) k=6;; trip) k=7;; day) k=8;; story) k=9;; *) k=0;; esac
    adb exec-out screencap -p > "$(printf "%s/store/store-%d-%s.png" "$OUT" "$k" "$1")" || fail "store shot $1"; }
  adb shell wm size 1080x1920
  local W=1080 H=1920
  adb shell settings put global sysui_demo_allowed 1
  adb shell am broadcast -a com.android.systemui.demo -e command enter > /dev/null
  adb shell am broadcast -a com.android.systemui.demo -e command clock -e hhmm 0930 > /dev/null
  adb shell am broadcast -a com.android.systemui.demo -e command battery -e level 100 -e plugged false > /dev/null
  adb shell am broadcast -a com.android.systemui.demo -e command network -e wifi show -e level 4 -e mobile hide > /dev/null
  adb shell am broadcast -a com.android.systemui.demo -e command notifications -e visible false > /dev/null
  rd_prep store
  # the store's shots are of the new design (it is the only one the app shows): the mountain at the hours of a day, a
  # chosen run, the lifts, the sample day drawn on the mountain and its story, and the trip's pass
  adb shell am force-stop "$PKG"; sleep 1
  mark; adb shell "am start -W -n $ACT --es qa.tab home --es qa.mode day --es qa.stats off --es qa.redesign open" > /dev/null
  waitlog "redesign ready" 75 || fail "store: the mountain did not open"
  mark; qa "--es qa.mode day --es qa.redesign live"; waitlog "redesign live open" 15
  waitlog "redesign live drawn" 60 || fail "store: the live model drew nothing"
  mark; qa "--es qa.redesign season:off"; waitlog "redesign season closed" 10
  mark; qa "--es qa.mode day --es qa.redesign day"; sleep 1
  mark; qa "--es qa.tab days/sample"; waitlog "redesign day open" 20 || fail "store: the day on the mountain did not open"
  waitlog "redesign live day drawn .* day" 90 || fail "store: the day was not drawn on the mountain"
  sleep 3; sshot day
  mark; qa "--es qa.redesign story"; waitlog "redesign day story" 15 || fail "store: the story did not open"
  sleep 4; sshot story
  [ "$(md5sum < "$OUT/store/store-8-day.png")" != "$(md5sum < "$OUT/store/store-9-story.png")" ] || fail "store: the story shot equals the day shot (the story screen is not up)"
  mark; qa "--es qa.redesign story:off"; sleep 1
  mark; qa "--es qa.tab home"; sleep 2
  rd_hour() { mark; qa "--es qa.redesign 'hour:$1'"; waitlog "redesign live hour" 10; rd_drawn; sleep 1.5; sshot "$2"; }
  rd_hour 13.0 mountain
  mark; qa "--es qa.redesign 'pick:Tatra 2'"; waitlog "redesign live framed Tatra 2" 20; sleep 2; rd_drawn; sshot run
  mark; qa "--es qa.redesign unpick"; sleep 1
  rd_hour 17.35 sunset
  rd_hour 22.0 night
  rd_hour 10.6 morning
  mark; qa "--es qa.redesign lifts"; rd_settled; rd_drawn; sshot lifts
  mark; qa "--es qa.redesign lifts:off"; sleep 1
  mark; qa "--es qa.trip '$TRIP_HE'"; waitlog "trip set" 20
  mark; qa "--es qa.redesign trip"; waitlog "redesign trip open pass" 10 || fail "store: the trip pass did not open"; rd_settled; rd_drawn; sshot trip
  mark; qa "--es qa.redesign trip:off"; sleep 1
  adb shell am broadcast -a com.android.systemui.demo -e command exit > /dev/null
  adb shell wm size reset
}

# ---- the store build, clean install (manual part; not in ALL_SCENARIOS, main runs only core) ----
# The STORE flavor (release, R8, no "qa." hooks and no SkiQa log lines), so everything is driven and read through the screen:
# the permission prompts (notifications, location), the record button of the bottom bar, a few readings, "hold to finish",
# and the saved day on the end screen. Screenshots only of the screens that change.
storesmoke() {
  [ -f "$STORE_APK" ] || { fail "storesmoke: no store APK ($STORE_APK)"; return 1; }
  local act="$STORE_PKG/io.github.pini236.skiapp.MainActivity" i xy seen_end="" asked=0 started=""
  adb uninstall "$STORE_PKG" > /dev/null 2>&1
  adb install -r "$STORE_APK" > /dev/null || { fail "storesmoke: install of the store build"; return 1; }
  adb shell cmd locale set-app-locales "$STORE_PKG" --locales he > /dev/null 2>&1 || note "storesmoke: could not set the app's language"
  adb shell cmd location set-location-enabled true 2> /dev/null
  geo 42.482631 44.483401
  rd_prep storesmoke
  mark; adb shell am start -W -n "$act" > /dev/null
  # the mountain: the record button is on the bottom bar from the start; the live model on the emulator takes a while
  # before the season (until 20 Dec) the opening board covers the bar: a touch on the mountain closes it, as a person does
  local woke=0
  for i in $(seq 1 60); do
    uidump; xy=$(where "~^הקלטת גלישה"); [ -n "$xy" ] && break
    if [ "$woke" -lt 2 ] && [ -n "$(where '~פתיחה מתוכננת|ימים לפתיחה')" ]; then
      [ "$woke" -eq 0 ] && shot storesmoke-season
      woke=$((woke + 1)); tap $((W / 2)) $((H / 4)); sleep 2
    fi
    sleep 2
  done
  [ -n "$xy" ] || { fail "storesmoke: no record button on the store build's mountain"; seen_texts; shot storesmoke-no-button; return 1; }
  sleep 3; shot storesmoke-open
  # a clean install opens the first-run hints over the mountain: a tap anywhere is the next hint (six on the mountain), so the
  # record button would only advance them (run 45945339159). Tap through them as a person does, then find the button again.
  for i in $(seq 1 8); do
    uidump; [ -n "$(where '~רמז [0-9]+ מתוך')" ] || break
    tap $((W / 2)) $((H / 2)); sleep 1.5
  done
  uidump; xy=$(where "~^הקלטת גלישה") || true
  [ -n "$xy" ] || { fail "storesmoke: the record button is gone after the hints"; shot storesmoke-no-button; return 1; }
  tap $xy
  # the prompts, in the order the app asks them: notifications, then the sheet before the location prompt, then location
  for i in $(seq 1 25); do
    uidump
    xy=$(where "~^(While using the app|Allow|בזמן השימוש באפליקציה|אפשר)$")
    if [ -n "$xy" ] && adb shell dumpsys window 2> /dev/null | grep -q "permissioncontroller"; then
      [ "$asked" -eq 0 ] && shot storesmoke-permission; asked=$((asked + 1)); tap $xy; sleep 2; continue
    fi
    xy=$(where "מתחילים"); [ -n "$xy" ] && { shot storesmoke-first; tap $xy; sleep 2; continue; }
    # the live screen keeps animating, so the screen dump often fails there: the recorder service is the sign it runs
    adb shell dumpsys activity services "$STORE_PKG" 2> /dev/null | grep -q DayRecService && { started=1; break; }
    sleep 2
  done
  [ "$asked" -gt 0 ] || note "storesmoke: no system permission prompt appeared"
  [ -n "$started" ] || { fail "storesmoke: the recording did not start (no recorder service after the prompts)"; seen_texts; shot storesmoke-not-started; return 1; }
  # a few readings down Tatra 2, then the live screen
  dayrec_walk 8; sleep 2; shot storesmoke-recording
  # finish: the live screen has "סיום" at the bottom start (a tap; it may ask first, then "להחזיק לסיום" is a one second hold).
  # The screen dump does not work while the live screen animates, so without it the finish button is touched where the design
  # puts it (bottom, start side). The recorder service going away is the sign it stopped.
  local tapped=0
  for i in $(seq 1 12); do
    adb shell dumpsys activity services "$STORE_PKG" 2> /dev/null | grep -q DayRecService || break
    uidump; xy=$(where "להחזיק לסיום")
    if [ -n "$xy" ]; then set -- $xy; hold "$1" "$2" 1800; sleep 3; continue; fi
    xy=$(where "~^סיום$"); [ -n "$xy" ] || xy="$((W * 14 / 100)) $((H * 927 / 1000))"
    set -- $xy
    if [ "$tapped" -eq 0 ]; then tapped=1; tap "$1" "$2"; else hold "$1" "$2" 1800; fi
    sleep 3
  done
  adb shell dumpsys activity services "$STORE_PKG" 2> /dev/null | grep -q DayRecService && fail "storesmoke: the recording did not stop"
  # the saved day: the end screen of this recording ("your day", or "a recording with no descents" for readings that make none)
  for i in $(seq 1 20); do
    uidump
    [ -n "$(where '~^(היום של[יך]|הקלטה בלי ירידות)$')" ] && { seen_end=1; break; }
    sleep 2
  done
  # the mountain behind the end screen keeps animating and often defeats the screen dump (run 478: the screen was there, the dump
  # empty), so a missing text is a note and the shot is the evidence; a recording that did not stop is the failure above
  if [ -n "$seen_end" ]; then sleep 2; shot storesmoke-day; else note "storesmoke: end screen text not readable by the dump: look at the shot"; shot storesmoke-after-stop; fi
  tail -n +"$((MARK + 1))" "$OUT/logcat.txt" | grep -A4 "FATAL EXCEPTION" | grep -q "Process: $STORE_PKG," && fail "storesmoke: the store build crashed"
  adb shell pidof "$STORE_PKG" > /dev/null || fail "storesmoke: the store build is not running at the end"
  adb shell am force-stop "$STORE_PKG"; adb uninstall "$STORE_PKG" > /dev/null 2>&1
  # the shared closing checks read the test build: start it again
  adb shell am start -W -n "$ACT" > /dev/null; sleep 3
}

# ---- the biggest text size (13.7): the system font at 2.0, the main screens must still show their words and work ----
# Appearance is not judged here (the shots are for looking at); what is checked is that the words are there, the taps still land
# and nothing crashes, and the a11y findings of each shot are in the report
bigtext() {
  adb shell settings put system font_scale 2.0; sleep 2
  qa "--es qa.group none --es qa.tab home --es qa.trip none --es qa.mode auto --es qa.time 2026-12-01T13:35"; waitlog "trip none" 20
  waitlog "shadow ready" 90; sleep 2; shot big-home-guest
  [ -n "$(where "מתי טסים?")" ] && note "big text: the pass is on the screen" || fail "big text: no 'when do you fly' on the home page"
  mark; tapText "מתי טסים?" && sleep 1.2 && shot big-trip-calendar
  adb shell input keyevent KEYCODE_BACK; sleep 1
  drag $((W / 2)) $((H * 3 / 4)) $((W / 2)) $((H / 4)) 400; sleep 1; shot big-home-signs
  drag $((W / 2)) $((H / 4)) $((W / 2)) $((H * 3 / 4)) 300; sleep 0.5
  # the page about the app and its settings: the toggles and their words
  qa "--es qa.tab about"; sleep 2; shot big-about
  drag $((W / 2)) $((H * 3 / 4)) $((W / 2)) $((H / 4)) 400; sleep 1; shot big-about-down
  # a run's panel and the list of runs
  qa "--es qa.tab map"; sleep 6; shot big-map
  # joining a group by code
  qa "--es qa.group invited --es qa.tab join"; sleep 2; shot big-group-code
  qa "--es qa.mode night --es qa.tab home"; sleep 2; shot big-home-night
  adb shell settings put system font_scale 1.0; sleep 2
  # part 8 (W05): a tablet, by the emulator's window (800 dp wide): the mountain, a sheet as the side panel, turned
  # with the sheet open (its state kept), and a phone that turns and stays upright. The architect's condition 5 asks
  # for a tablet image as well (a DevOps change to the workflow); this is the window rule on the same build meanwhile.
  adb shell wm size 1600x2560; adb shell wm density 320; adb shell settings put system accelerometer_rotation 0
  adb shell settings put system user_rotation 0; adb shell am force-stop "$PKG"; sleep 2; mark
  adb shell "am start -W -n $ACT --es qa.tab home --es qa.mode day --es qa.redesign open" > /dev/null
  if waitlog "redesign ready" 90; then
    mark; qa "--es qa.redesign live"; waitlog "redesign live open" 15; waitlog "redesign live drawn" 60; rd_settled; shot redesign-tablet-mountain
    mark; qa "--es qa.redesign skipass"; waitlog "redesign skipass open" 10 && { rd_settled; shot redesign-tablet-skipass; }; qa "--es qa.redesign skipass:off"; sleep .5
    mark; qa "--es qa.redesign shelf"; sleep 2; shot redesign-tablet-shelf; qa "--es qa.redesign shelf:off"; sleep .5
    rd_live_touch "Tatra 2" && { sleep 2.5; shot redesign-tablet-panel
      adb shell settings put system user_rotation 1; sleep 4; shot redesign-tablet-panel-turned
      seen "redesign live open" 3 && fail "redesign: the tablet's turn rebuilt the screen" || true; }
    adb shell settings put system user_rotation 0; sleep 2; rd_live_back
  else fail "redesign: the mountain did not open on the tablet"; fi
  adb shell wm size reset; adb shell wm density reset; sleep 2
  # a phone that turns stays upright (the lock by the window, at run time)
  adb shell settings put system user_rotation 1; sleep 4; shot redesign-phone-turned
  adb shell settings put system user_rotation 0; adb shell settings put system accelerometer_rotation 1; sleep 2
}

# ---- the short video for Google Play's foreground-service declaration (docs/PLAY.md, section 5, "the video script"):
# about 30 seconds of the phone's screen, no sound. Not in ALL_SCENARIOS (the main run does not pay for it): started by hand,
# scenario dayrecvideo. The emulator's GPS walks down Tatra 2 (made-up readings, no real person or place); the file goes to
# $OUT/video/ and the workflow keeps it for 30 days as a run artifact, nowhere else ----
dayrecvideo() {
  mkdir -p "$OUT/video"
  local perm="android.permission.ACCESS_FINE_LOCATION" coarse="android.permission.ACCESS_COARSE_LOCATION"
  adb shell pm grant "$PKG" android.permission.POST_NOTIFICATIONS > /dev/null 2>&1 || true
  adb shell pm grant "$PKG" "$perm"; adb shell pm grant "$PKG" "$coarse"
  adb shell cmd location set-location-enabled true 2> /dev/null
  # English, the reviewers' language (7.11.2026): the app's own language, so the permanent notification, the live screen and
  # both entries read in English (the texts tapped below are the English ones in i18n/strings.json)
  adb shell cmd locale set-app-locales "$PKG" --locales en-US > /dev/null 2>&1; sleep 3
  adb shell am force-stop "$PKG"; sleep 1; geo 42.482631 44.483401
  # a clean picture (7.11.2026, after run 226 showed the launcher's "isn't responding" box and the test build's meter bar):
  # wait for the emulator's load to settle before recording, hide the meter bar (qa.stats off, a debug-build hook only,
  # the store build is untouched), and look at the screen between the steps (vguard) so a system box is closed at once
  local load="" i; for i in $(seq 1 40); do load=$(adb shell cat /proc/loadavg 2> /dev/null | cut -d' ' -f1 | tr -d '\r')
    awk -v l="${load:-99}" 'BEGIN { exit !(l < 12) }' && break; sleep 3; done; note "video: load $load before recording"
  vguard() { uidump; if grep -q "responding" "$OUT/ui.xml" 2> /dev/null; then VIDEO_DIALOG=1; note "video: a system box was on screen"; fi; }
  VIDEO_DIALOG=""
  mark; adb shell "am start -W -n $ACT --es qa.tab home --es qa.trip none --es qa.time 2027-01-12T11:00 --es qa.dayrec wipe --es qa.stats off" > /dev/null
  waitlog "scene ready" 120 || sleep 6
  vguard
  # taps drawn on the screen (8.11.2026, Pini: the taps were invisible in run 228); switched off again at the end
  adb shell settings put system show_touches 1
  note "video: show_touches is $(adb shell settings get system show_touches | tr -d '\r')"
  # a held tap (300 ms) so the touch circle stays on screen long enough to be seen (13.11.2026, Pini: no taps were visible)
  # the emulator's own "show touches" does not reach the recording (run 242), so each tap is logged (time, place) and the
  # circle is drawn on the video afterwards by qa/touches.py
  tap() { echo "$(awk -v n="$(date +%s.%N)" -v s="$REC_T" 'BEGIN { printf "%.2f", n - s }') $1 $2" >> "$OUT/video/taps-$REC_NAME.txt"
    adb shell input swipe "$1" "$2" "$1" "$2" 300; sleep 0.7; }
  # one continuous walk down Tatra 2 for the whole video (13.11.2026): every call used to start again from the first
  # point, so each call began with a jump back up the slope, which drew the cutting trail on the map
  # the phone's GPS for the whole video is a real-shaped descent with speed and altitude (13.11.2026, the manager: the
  # live screen showed 0 km/h and "Standing"): qa/gpsreplay.py feeds NMEA once a second in the background, so the walk
  # no longer stops while the script reads the screen
  python3 -I "$(dirname "$0")/gpsreplay.py" "$(cd "$(dirname "$0")/../../.." && pwd)/tools/fixtures/dayrec-logs/full_day.jsonl" &
  GPSR=$!
  dayrec_walk() { sleep "$1"; }
  # a timeline per recording: seconds since the recording started (about, +-1 s) with what the script did and what the
  # counter on screen read, to be read against the frames and against the app's log (13.11.2026, note 3)
  REC_T=0; REC_NAME=x
  vt() { mkdir -p "$OUT/video"; echo "+$(awk -v n="$(date +%s.%N)" -v s="$REC_T" 'BEGIN { printf "%.1f", n - s }')s $*" >> "$OUT/video/timeline-$REC_NAME.txt"; }
  ctr() { uidump; vt "counter on screen: $(grep -o -E 'text="[0-9]+:[0-9]{2}(:[0-9]{2})?"' "$OUT/ui.xml" | tr '\n' ' ')"; }
  # a wait for a real answer of the screen (a word showing), not a fixed sleep
  waitwhere() { local w=$1 t=${2:-15} k; for k in $(seq 1 "$t"); do [ -n "$(where "$w")" ] && return 0; sleep 1; done; note "video: '$w' never showed"; return 1; }
  # two clean recordings (8.11.2026): the whole day from start to stop, then one descent from its start; the mode is never
  # switched in the middle of a recording (that showed the counter going back to 0:00 and the map flickering)
  recstart() { adb shell rm -f "/sdcard/$1.mp4"; adb shell "screenrecord --time-limit 120 --bit-rate 4000000 --size 720x1560 /sdcard/$1.mp4" > /dev/null 2>&1 &
    REC=$!; REC_NAME=$1; rm -f "$OUT/video/timeline-$1.txt" "$OUT/video/taps-$1.txt"
    # the clock starts when the file shows on the device (the recording's first frame is at most a moment later)
    for k in 1 2 3 4 5 6 7 8 9 10; do adb shell "[ -e /sdcard/$1.mp4 ]" 2> /dev/null && break; sleep 0.3; done
    REC_T=$(date +%s.%N); sleep 2; }
  recstop() { adb shell pkill -2 screenrecord 2> /dev/null; sleep 3; kill "$REC" 2> /dev/null
    adb pull "/sdcard/$1.mp4" "$OUT/video/$2.mp4" > /dev/null 2>&1 || fail "the video $2 was not recorded"
    [ -s "$OUT/video/$2.mp4" ] && note "video: $2 $(stat -c %s "$OUT/video/$2.mp4") bytes"
    # the touch circles (13.11.2026): the original is kept as <name>-original.mp4, the one with circles is the main one
    if [ -s "$OUT/video/taps-$1.txt" ] && command -v ffmpeg > /dev/null 2>&1; then
      local wh; wh=$(adb shell wm size | tr -d '\r' | grep -o -E '[0-9]+x[0-9]+' | tail -1)
      mv "$OUT/video/$2.mp4" "$OUT/video/$2-original.mp4"
      if python3 -I "$(dirname "$0")/touches.py" "$OUT/video/$2-original.mp4" "$OUT/video/taps-$1.txt" "${wh%x*}" "${wh#*x}" "$OUT/video/$2.mp4" "$OUT/video/touches-$2.txt" > "$OUT/video/touches-$2.log" 2>&1
      then note "video: touch circles on $2: all seen ($(wc -l < "$OUT/video/touches-$2.txt") taps)"
      else cat "$OUT/video/touches-$2.log" | head -8 | while read -r l; do note "video: touches: $l"; done; fail "the touch circles were not all seen in $2"; fi
    fi
    # frames for whoever watches: a contact sheet (a frame every half second, left to right, top to bottom) and the frames
    if command -v ffmpeg > /dev/null 2>&1; then
      ffmpeg -loglevel error -y -i "$OUT/video/$2.mp4" -vf "fps=2,scale=216:-1,tile=10x8" -frames:v 1 "$OUT/video/$2-contact.jpg" 2>&1 | head -2
      mkdir -p "$OUT/video/frames-$2"; ffmpeg -loglevel error -y -i "$OUT/video/$2.mp4" -vf "fps=2,scale=360:-1" -q:v 4 "$OUT/video/frames-$2/f%03d.jpg" 2>&1 | head -2
    fi
    adb logcat -d -v epoch 2> /dev/null | grep -i -E "dayrec|SkiQa" | grep -v -i "latitude\|longitude" > "$OUT/video/logcat-$2.txt"; }
  # the notification shade before recording: clear what can be cleared, and say what is left that is not ours
  shade_check() {
    # the emulator's own notifications (keyboard, serial console, performance): snoozed for an hour by their keys, which Clear all does not remove (run 234)
    for k in $(adb shell dumpsys notification --noredact 2> /dev/null | tr -d '\r' | grep -o -E 'key=[^ ]*\|android\|[^ ]*' | sed 's/^key=//' | sort -u); do
      note "video: snoozing system notification $k: $(adb shell "cmd notification snooze --for 3600000 '$k'" 2>&1 | head -1)"; done
    adb shell cmd statusbar expand-notifications; sleep 2; uidump
    [ -n "$(where 'Clear all')" ] && tapText "Clear all"
    uidump
    if grep -q -i -E "keyboard configured|Serial console|Performance is impacted" "$OUT/ui.xml" 2> /dev/null; then VIDEO_DIALOG=1; note "video: emulator noise in the notification shade: $(grep -o -i -E '(text|content-desc)="[^"]*(keyboard configured|Serial console|Performance is impacted)[^"]*"' "$OUT/ui.xml" | head -3 | tr '\n' ' ')"; fi
    adb shell cmd statusbar collapse; sleep 1; }
  shade_check
  # ---- recording 1: the whole day ----
  recstart dayrec-video-1
  vt "recording starts on the home screen"
  vguard
  # the start is a real tap on the entry "Record" (13.11.2026, Pini: the script started it by an extra and nothing on screen showed it)
  waitwhere "Record" 15 || fail "the entry 'Record' never showed"
  vt "tap Record"; tapText "Record"; sleep 1
  [ -n "$(where 'Continue')" ] && { vt "tap Continue"; tapText "Continue"; }
  waitwhere "One descent" 15 || fail "the live screen never showed after the tap on Record"
  vt "the live screen is up"
  sleep 8; note "video: the phone's last GPS fix: $(adb shell dumpsys location 2> /dev/null | grep -i -m2 'last location' | tr -d '\r' | cut -c1-260)"
  for k in 1 2 3 4; do dayrec_walk 3; ctr; done; vguard                      # about 15 s on the live screen: the counter runs and rises
  vt "press Home"; adb shell input keyevent KEYCODE_HOME; sleep 1; dayrec_walk 4   # the phone's home: the recording goes on
  vt "open the notification shade"; adb shell cmd statusbar expand-notifications; sleep 2; dayrec_walk 3   # the permanent notification
  uidump; grep -q -P "[\x{0590}-\x{05FF}]" "$OUT/ui.xml" 2> /dev/null && note "video: Hebrew text in the notification shade: $(grep -o -P 'text="[^"]*[\x{0590}-\x{05FF}][^"]*"' "$OUT/ui.xml" | head -4 | tr '\n' ' ')"
  vt "tap Stop in the notification"
  tapText "Stop" || fail "no 'Stop' button in the notification"
  waitlog "dayrec stop user" 15 || fail "Stop in the notification: the app never logged a user stop"
  sleep 3
  # real proof of the stop (13.11.2026): the service is gone from the running services, and no notification is left
  dayrec_service_gone || fail "Stop in the notification: DayRecService still runs"
  adb shell dumpsys notification --noredact 2> /dev/null | grep -q "pkg=$PKG.*DayRec" && fail "Stop in the notification: the recording notification is still there"
  note "video: DayRecService is not running after Stop (verified by dumpsys)"
  adb shell cmd statusbar collapse; sleep 1
  # back to the app, to show it did not crash
  vt "back to the app"; adb shell "am start -W -n $ACT" > /dev/null; sleep 4; ctr; vguard; sleep 2
  note "video: the app process after Stop: $(adb shell pidof "$PKG" | tr -d '\r')"
  recstop dayrec-video-1 dayrec-service-declaration-1-day
  # ---- recording 2: one descent, from the start ----
  mark; adb shell "am start -W -n $ACT --es qa.tab home --es qa.trip none --es qa.time 2027-01-12T11:00 --es qa.stats off" > /dev/null
  sleep 4                                                                    # the process is alive: no "scene ready" comes again
  vguard
  recstart dayrec-video-2
  vt "recording starts on the home screen"
  if waitwhere "Record" 15; then
    vt "tap Record"; tapText "Record"; sleep 1
    [ -n "$(where 'Continue')" ] && { vt "tap Continue"; tapText "Continue"; }
    waitwhere "One descent" 10 && {
      dayrec_walk 3; ctr; dayrec_walk 3; ctr
      vt "tap One descent"; tapText "One descent"; waitlog "dayrec mode run" 15 || fail "video: the switch to one descent did not reach the recorder"
      vt "the switch reached the recorder"
      ctr; for k in 1 2 3; do dayrec_walk 2; ctr; done; vguard
      vt "tap Finish"; waitwhere "Finish" 10 && tapText "Finish"; sleep 2; }
  else fail "the entry 'Record' never showed"; fi
  # Finish opens the recorded day itself (the day of this recording, not the example day: the manager saw "Example" when the script
  # opened days/sample here), so the video ends on the real summary
  vt "open the day's timeline"; sleep 6
  drag 540 1900 540 600 400; sleep 3
  vguard
  recstop dayrec-video-2 dayrec-service-declaration-2-descent
  kill "$GPSR" 2> /dev/null
  adb shell settings put system show_touches 0
  if command -v ffmpeg > /dev/null 2>&1; then
    bash "$(dirname "$0")/cut30.sh" "$OUT/video" 2>&1 | while read -r l; do note "video: $l"; done
    [ -s "$OUT/video/dayrec-service-30s.mp4" ] || fail "the 30 s cut was not made"
  fi
  printf 'The touch circles were drawn on the video after recording (qa/touches.py), at the place and time of each tap the script made;\nthe app and the emulator are untouched. The recordings without circles are the *-original.mp4 files. touches-*.txt says, per tap,\nwhether the circle was found in the frame (pixel check). timeline-*.txt: what the script did and what the counter on screen read.\n' > "$OUT/video/README.txt"
  if [ -n "$VIDEO_DIALOG" ]; then fail "the video has a system box or emulator noise in it (see the notes above); run it again"; fi
}

# one scenario, several with commas (home,group), or all
for sc in "${SCENARIOS[@]}"; do
  case "$sc" in
    run) timed "$sc" runview ;;
    *) timed "$sc" "$sc" ;;
  esac
done

# the run in parallel parts (android-qa.yml): the checks below that need doing once run with one part only (FINAL=1);
# a run on its own (no FINAL) does them all
FINAL=${FINAL-1}

# ---- usage and crash reporting: with the keys, a check message to Sentry and everything queued sent now ----
if [ -n "$FINAL" ]; then
FINAL_STARTED=$SECONDS
FINAL_FAILURES=$FAILS
qa "--es qa.sentry run-$(date +%s)"; waitlog "flushed" 20 && grep "SkiQa.*flushed" "$OUT/logcat.txt" | tail -1 | sed 's/.*SkiQa[^:]*: //' | tee -a "$OUT/summary.txt"; sleep 5
printf 'sentry-flush\t%s\t%s\t%s\n' "$((SECONDS - FINAL_STARTED))" "$((FAILS > FINAL_FAILURES))" "$((FAILS - FINAL_FAILURES))" >> "$OUT/timings.tsv"
fi

# ---- what the run measured ----
adb shell dumpsys gfxinfo "$PKG" > "$OUT/gfxinfo.txt"
grep "SkiQa" "$OUT/logcat.txt" > "$OUT/qa-log.txt"
# crashes anywhere, and every error line the app itself wrote
grep -E "FATAL EXCEPTION|ANR in $PKG" -A 30 "$OUT/logcat.txt" > "$OUT/errors.txt"
PID=$(adb shell pidof "$PKG" | tr -d '\r')
# known noise, the framework's own lines in the app's process, not app errors: the map's surface changing size (the
# bars appear), a slow emulator missing a window sync, the keyboard's closing animation timing out, and the runtime's
# debugger link losing adbd (the emulator's adb restarting; main run for 7b14748, the phone part)
if [ -n "$PID" ]; then adb logcat -d --pid="$PID" '*:E' | grep -v -E "^-+ beginning of|BLASTBufferQueue.*rejecting buffer|SurfaceSyncGroup: Failed to receive transaction|FrameTracker: force finish cuj|failed to send app info to adbd|IPCThreadState.*Binder transaction failure|MPEG4Writer: Stop\(\) called but track is not started or stopped" >> "$OUT/errors.txt"; else fail "the app is not running at the end"; adb shell dumpsys activity exit-info "$PKG" > "$OUT/exit-info.txt" 2>&1; head -40 "$OUT/exit-info.txt" | sed "s/^/EXITINFO /"; fi
[ -s "$OUT/errors.txt" ] && { fail "errors in the log (errors.txt)"; head -60 "$OUT/errors.txt" | sed "s/^/ERRLOG /"; } # the lines in the job log too: the artifacts are not always reachable

# ---- the release build (R8): only that it starts and draws ----
if [ -n "$FINAL" ] && [ -f "$RELEASE_APK" ]; then
  FINAL_STARTED=$SECONDS
  FINAL_FAILURES=$FAILS
  adb uninstall "$PKG" > /dev/null
  if adb install -r "$RELEASE_APK" > /dev/null; then
    mark; adb shell am start -W -n "$ACT" > /dev/null; sleep 12; shot release-start
    adb shell pidof "$PKG" > /dev/null && note "release build: running" || fail "release build crashed"
    tail -n +"$((MARK + 1))" "$OUT/logcat.txt" | grep -E "FATAL EXCEPTION|AndroidRuntime: " >> "$OUT/errors.txt" && fail "release build errors"
  else
    fail "release install"
  fi
  printf 'release-start\t%s\t%s\t%s\n' "$((SECONDS - FINAL_STARTED))" "$((FAILS > FINAL_FAILURES))" "$((FAILS - FINAL_FAILURES))" >> "$OUT/timings.tsv"
fi

kill "$LOGCAT" 2> /dev/null
note "screenshots: $n · failures: $FAILS"
# a failure turns the run red (2.10.2026, after clean runs in a row); the results are published either way
[ "$FAILS" -eq 0 ]
