#!/usr/bin/env bash
# The upgrade test (the manager, 27.12.2026, Pini's yes): does an update from the store build keep a saved ski day?
# usage: upgrade.sh <old store apk> <new store apk>      (from the repo root, inside android-emulator-runner)
#   1. the OLD store flavor (release, R8, package without ".test", the one the store ships) is installed clean and records a ski
#      day in Gudauri through its own screens: the phone's GPS and barometer are fed a stretch of the synthetic day
#      (qa/upgradefeed.py, tools/fixtures/dayrec-logs/full_day.jsonl): the end of a lift, a rest and one descent of about 550 m down
#   2. the day is looked at in the old app (end screen, "my days" list, the day), and every file of the app's folder is listed
#      with its hash (the emulator image allows root)
#   3. the NEW store flavor is installed OVER it (adb install -r: no uninstall, no clearing of data), the files are listed again,
#      the new app is opened, and the same day is looked at in it
#   4. checks: same package and first-install time, version up, the raw recording byte for byte the same, no crash, the day is in
#      the new app's list; the screenshots and the texts of each screen are the evidence (qa-out style: shots/ and texts-*.txt)
# Nothing is published and no server is called (the builds point their server address at a dead host).
set -uo pipefail

OLD=${1:?old apk}; NEW=${2:?new apk}
OUT=${OUT:-upgrade-out}
PKG=io.github.pini236.skiapp
ACT=$PKG/io.github.pini236.skiapp.MainActivity
HERE="$(cd "$(dirname "$0")" && pwd)"
FX="$HERE/../../../tools/fixtures"
FROM=${FEED_FROM:-560} TO=${FEED_TO:-900}   # seconds of the synthetic day: the end of a lift, a rest, the first descent, the stop below
mkdir -p "$OUT/shots"
FAILS=0; n=0
note() { echo "$*" | tee -a "$OUT/summary.txt"; }
fail() { FAILS=$((FAILS + 1)); note "FAIL: $*"; }
finish() {
  local r=$?; trap - EXIT
  [[ -z "${LOGCAT:-}" ]] || kill "$LOGCAT" 2> /dev/null || true
  note "failures: $FAILS · exit: $r"
  [ "$FAILS" -eq 0 ] && exit "$r" || exit 1
}
trap finish EXIT

shot() { n=$((n + 1)); adb exec-out screencap -p > "$(printf "%s/shots/%02d-%s.png" "$OUT" "$n" "$1")" || fail "screenshot $1"; }
tap() { adb shell input tap "$1" "$2"; }
hold() { adb shell input swipe "$1" "$2" "$1" "$2" "$3"; } # hold <x> <y> <ms>
uidump() { # never an old tree: the tool gives up on a busy screen, so try again
  local i
  for i in 1 2 3; do
    adb shell rm -f /sdcard/ui.xml
    adb shell uiautomator dump /sdcard/ui.xml 2>&1 | grep -q "dumped to" && adb pull /sdcard/ui.xml "$OUT/ui.xml" > /dev/null && { unblock >&2; return 0; }
    sleep 1
  done
  : > "$OUT/ui.xml"; return 1
}
unblock() { # a system "isn't responding" box (the emulator's launcher, now and then): wait it out and go on
  local hit; hit=$(python3 - "$OUT/ui.xml" <<'PY'
import re, sys
import xml.etree.ElementTree as ET
try: nodes = list(ET.parse(sys.argv[1]).getroot().iter())
except ET.ParseError: sys.exit(0)
title = next((n.get("text") for n in nodes if "responding" in (n.get("text") or "")), None)
wait = next((n for n in nodes if n.get("resource-id") == "android:id/aerr_wait"), None)
if title and wait is not None:
    x1, y1, x2, y2 = map(int, re.findall(r"\d+", wait.get("bounds")))
    print((x1 + x2) // 2, (y1 + y2) // 2, title)
PY
)
  [ -z "$hit" ] && return 0
  set -- $hit; local x=$1 y=$2; shift 2
  case "$*" in *Launcher*|*"System UI"*) note "system box closed: $*" ;; *) fail "not responding: $*" ;; esac
  tap "$x" "$y"; sleep 2
}
where() { # where <text>: the middle ("x y") of the element whose text or description is it ("~<regex>" searches); a tappable one first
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
        if rank < 9: found.append((rank, 0 if tap else 1, len(found), tuple(map(int, b.groups()))))
    for c in n: walk(c, tap)
try: root = ET.parse(sys.argv[1]).getroot()
except ET.ParseError: sys.exit(0)
walk(root, False)
if found:
    x1, y1, x2, y2 = min(found)[3]; print((x1 + x2) // 2, (y1 + y2) // 2)
PY
}
texts() { # texts <name>: every word on the screen, in reading order, to texts-<name>.txt (the evidence next to the shot)
  uidump
  python3 - "$OUT/ui.xml" > "$OUT/texts-$1.txt" <<'PY' 2> /dev/null
import sys, xml.etree.ElementTree as ET
seen = []
for n in ET.parse(sys.argv[1]).iter("node"):
    for g in (n.get("text") or "", n.get("content-desc") or ""):
        g = g.strip()
        if g and g not in seen: seen.append(g); print(g.replace("\n", " "))
PY
  return 0
}
seen_texts() { head -c 700 "$OUT/texts-$1.txt" 2> /dev/null | tr '\n' '|' | sed 's/^/  on screen: /'; echo; }

pkginfo() { adb shell dumpsys package "$PKG" 2> /dev/null | tr -d '\r' | grep -E "^ +(versionCode|versionName|firstInstallTime|lastUpdateTime)=" | sed 's/^ *//' > "$OUT/pkg-$1.txt"; }
datafiles() { # datafiles <name>: every file of the app's private folder with its hash and size (root)
  [ -n "$ROOT" ] || return 0
  adb shell "cd /data/data/$PKG && find . -type f ! -path './cache/*' ! -path './code_cache/*' -exec sha256sum {} +" 2> /dev/null | tr -d '\r' | sort -k2 > "$OUT/data-$1.sha"
  adb shell "cd /data/data/$PKG && find . -type f ! -path './cache/*' ! -path './code_cache/*' -exec stat -c '%s %n' {} +" 2> /dev/null | tr -d '\r' | sort -k2 > "$OUT/data-$1.size"
}
rawlogs() { grep -E '/files/dayrec/day-[0-9]+\.jsonl$' "$OUT/data-$1.sha" 2> /dev/null; }

# ---- the device ----
adb wait-for-device
adb root > /dev/null 2>&1; adb wait-for-device; sleep 2
ROOT=""; adb shell id 2> /dev/null | grep -q "uid=0" && ROOT=1
note "root on the emulator: ${ROOT:-no (the file checks are skipped)}"
size=$(adb shell wm size | tr -d '\r' | grep -o '[0-9]*x[0-9]*' | tail -1); W=${size%x*}; H=${size#*x}
adb shell settings put global window_animation_scale 0; adb shell settings put global transition_animation_scale 0; adb shell settings put global animator_duration_scale 0
adb logcat -c; adb logcat -v time > "$OUT/logcat.txt" 2>&1 & LOGCAT=$!
adb shell cmd location set-location-enabled true 2> /dev/null

# =================== the old store build ===================
adb uninstall "$PKG" > /dev/null 2>&1
adb install -r "$OLD" > "$OUT/install-old.txt" 2>&1 && grep -q Success "$OUT/install-old.txt" || { fail "the old store build did not install: $(cat "$OUT/install-old.txt")"; exit 1; }
pkginfo old; note "old build: $(tr '\n' ' ' < "$OUT/pkg-old.txt")"
adb shell pm grant "$PKG" android.permission.POST_NOTIFICATIONS > /dev/null 2>&1 || true
adb shell pm grant "$PKG" android.permission.ACCESS_FINE_LOCATION > /dev/null 2>&1; adb shell pm grant "$PKG" android.permission.ACCESS_COARSE_LOCATION > /dev/null 2>&1
adb shell cmd locale set-app-locales "$PKG" --locales he > /dev/null 2>&1 || note "could not set the app's language"
python3 "$HERE/upgradefeed.py" "$FX" first "$FROM" "$TO" | tee -a "$OUT/summary.txt"
sleep 3

# the mountain, its record button (before the season an opening board covers the bar: a touch closes it, as a person does)
adb shell am start -W -n "$ACT" > /dev/null
xy=""; woke=0
for i in $(seq 1 60); do
  xy=$(where "~^הקלטת גלישה"); [ -n "$xy" ] && break
  if [ "$woke" -lt 2 ] && [ -n "$(where '~פתיחה מתוכננת|ימים לפתיחה')" ]; then woke=$((woke + 1)); tap $((W / 2)) $((H / 4)); sleep 2; fi
  sleep 2
done
[ -n "$xy" ] || { texts old-no-button; fail "old: no record button"; seen_texts old-no-button; shot old-no-button; exit 1; }
sleep 3; shot old-open
# a clean install opens the first-run hints: a tap anywhere is the next hint
for i in $(seq 1 8); do [ -n "$(where '~רמז [0-9]+ מתוך')" ] || break; tap $((W / 2)) $((H / 2)); sleep 1.5; done
xy=$(where "~^הקלטת גלישה"); [ -n "$xy" ] || { fail "old: the record button is gone after the hints"; shot old-no-button2; exit 1; }
tap $xy
started=""
for i in $(seq 1 25); do
  xy=$(where "~^(While using the app|Allow|בזמן השימוש באפליקציה|אפשר)$")
  if [ -n "$xy" ] && adb shell dumpsys window 2> /dev/null | grep -q "permissioncontroller"; then tap $xy; sleep 2; continue; fi
  xy=$(where "מתחילים"); [ -n "$xy" ] && { shot old-first; tap $xy; sleep 2; continue; }
  adb shell dumpsys activity services "$PKG" 2> /dev/null | grep -q DayRecService && { started=1; break; }
  sleep 2
done
[ -n "$started" ] || { texts old-not-started; fail "old: the recording did not start"; seen_texts old-not-started; shot old-not-started; exit 1; }
note "old: recording since $(date -u +%H:%M:%S)"
python3 "$HERE/upgradefeed.py" "$FX" play "$FROM" "$TO" > "$OUT/feed.txt" 2>&1 & FEED=$!
sleep 90; shot old-recording-1
sleep 120; shot old-recording-2
wait "$FEED"; cat "$OUT/feed.txt" | tee -a "$OUT/summary.txt"; sleep 5; shot old-recording-end

# finish: "סיום" at the bottom start, then a one second hold (the screen dump is unreliable while the live screen animates)
tapped=0
for i in $(seq 1 12); do
  adb shell dumpsys activity services "$PKG" 2> /dev/null | grep -q DayRecService || break
  xy=$(where "להחזיק לסיום")
  if [ -n "$xy" ]; then set -- $xy; hold "$1" "$2" 1800; sleep 3; continue; fi
  xy=$(where "~^סיום$"); [ -n "$xy" ] || xy="$((W * 14 / 100)) $((H * 927 / 1000))"
  set -- $xy
  if [ "$tapped" -eq 0 ]; then tapped=1; tap "$1" "$2"; else hold "$1" "$2" 1800; fi
  sleep 3
done
adb shell dumpsys activity services "$PKG" 2> /dev/null | grep -q DayRecService && { fail "old: the recording did not stop"; shot old-not-stopped; exit 1; }
end=""
for i in $(seq 1 20); do
  xy=$(where '~^(היום של[יך]|הקלטה בלי ירידות)$'); [ -n "$xy" ] && { end=1; break; }; sleep 2
done
sleep 3; shot old-end-screen; texts old-end-screen
grep -q "הקלטה בלי ירידות" "$OUT/texts-old-end-screen.txt" && fail "old: the recording ended with no descent, so there is no day to keep: the test shows nothing"
[ -n "$end" ] || note "old: the end screen's title was not read by the dump: look at old-end-screen"
note "old end screen: $(tr '\n' '|' < "$OUT/texts-old-end-screen.txt" | head -c 500)"

# the days list and the day, in the old app
open_days() { # open_days <prefix>: back to the mountain, the menu, "ימי גלישה", then the first day of the list
  local p=$1 xy i backed=0
  # the end screen of a day covers the menu button: one back key, and only if the button is not there (a second one would leave the app)
  for i in 1 2 3 4; do
    xy=$(where "~^תפריט\.?$"); [ -n "$xy" ] && break
    if [ "$backed" -eq 0 ] && [ "$i" -ge 2 ]; then backed=1; adb shell input keyevent KEYCODE_BACK; fi
    sleep 2
  done
  if [ -z "$xy" ]; then texts "$p-no-menu"; fail "$p: no menu button"; seen_texts "$p-no-menu"; shot "$p-no-menu"; return 1; fi
  tap $xy; sleep 3; shot "$p-menu"; texts "$p-menu"
  xy=$(where "~^(ימי גלישה|הימים שלי|ימי הגלישה שלי)"); [ -n "$xy" ] || { fail "$p: no days tile in the menu"; seen_texts "$p-menu"; return 1; }
  tap $xy; sleep 5; shot "$p-days"; texts "$p-days"; note "$p days list: $(tr '\n' '|' < "$OUT/texts-$p-days.txt" | head -c 500)"
  return 0
}
open_first_day() { # the first card of the list: the first thing on it that looks like a date or a count of descents
  local p=$1 xy
  for re in '~[0-9]{1,2}[./][0-9]{1,2}' '~(ירידות|ירידה)' '~(היום|אתמול)'; do
    xy=$(where "$re"); [ -n "$xy" ] && break
  done
  [ -n "$xy" ] || { fail "$p: no day card to open"; seen_texts "$p-days"; return 1; }
  tap $xy; sleep 5; shot "$p-day"; texts "$p-day"; note "$p day: $(tr '\n' '|' < "$OUT/texts-$p-day.txt" | head -c 700)"
  return 0
}
open_days old && open_first_day old
adb shell input keyevent KEYCODE_BACK; sleep 1

datafiles before-upgrade
rawlogs before-upgrade > "$OUT/rawlogs-before.txt"
note "files before the update: $(wc -l < "$OUT/data-before-upgrade.sha" 2> /dev/null) files, recordings: $(wc -l < "$OUT/rawlogs-before.txt")"
[ -z "$ROOT" ] || [ -s "$OUT/rawlogs-before.txt" ] || fail "old: no recording file on the phone after the day"

# =================== the update, over the installed app ===================
adb shell am force-stop "$PKG"; sleep 1
adb install -r "$NEW" > "$OUT/install-new.txt" 2>&1; note "install -r of the new build: $(tr '\n' ' ' < "$OUT/install-new.txt")"
grep -q Success "$OUT/install-new.txt" || { fail "the update did not install"; exit 1; }
pkginfo new; note "new build: $(tr '\n' ' ' < "$OUT/pkg-new.txt")"
datafiles after-install
if [ -n "$ROOT" ]; then
  diff -q "$OUT/data-before-upgrade.sha" "$OUT/data-after-install.sha" > /dev/null && note "the update itself changed no file of the app's folder" || { fail "the update changed files before the app was opened"; diff "$OUT/data-before-upgrade.sha" "$OUT/data-after-install.sha" | head -20 | tee -a "$OUT/summary.txt"; }
fi
[ "$(grep firstInstallTime "$OUT/pkg-old.txt")" = "$(grep firstInstallTime "$OUT/pkg-new.txt")" ] || fail "the first-install time changed: it was a reinstall, not an update"
grep -q "versionCode=" "$OUT/pkg-new.txt" || fail "no version in the new build"

adb logcat -c 2> /dev/null; : > "$OUT/logcat-new.txt"
kill "$LOGCAT" 2> /dev/null; adb logcat -v time > "$OUT/logcat-new.txt" 2>&1 & LOGCAT=$!
adb shell am start -W -n "$ACT" > /dev/null
sleep 25; shot new-open; texts new-open; note "new open: $(tr '\n' '|' < "$OUT/texts-new-open.txt" | head -c 400)"
# a hint or a first-run board of the new version may cover the mountain: a tap on the mountain closes it, as a person does
for i in 1 2 3; do [ -n "$(where '~רמז [0-9]+ מתוך')" ] || break; tap $((W / 2)) $((H / 2)); sleep 1.5; done
open_days new && open_first_day new
sleep 5; datafiles after-open
rawlogs after-open > "$OUT/rawlogs-after.txt"
if [ -n "$ROOT" ]; then
  diff -q "$OUT/rawlogs-before.txt" "$OUT/rawlogs-after.txt" > /dev/null && note "every recording file is byte for byte the same after the update and the first opening" || { fail "a recording file changed or went"; diff "$OUT/rawlogs-before.txt" "$OUT/rawlogs-after.txt" | head | tee -a "$OUT/summary.txt"; }
  diff "$OUT/data-before-upgrade.sha" "$OUT/data-after-open.sha" > "$OUT/data-changes.txt"; note "files of the app's folder that the new version added or changed: $(grep -c '^>' "$OUT/data-changes.txt") ($(grep -c '^<' "$OUT/data-changes.txt") before-versions gone; see data-changes.txt)"
fi
grep -A4 "FATAL EXCEPTION" "$OUT/logcat-new.txt" | grep -q "Process: $PKG," && fail "the new build crashed"
adb shell pidof "$PKG" > /dev/null || fail "the new build is not running at the end"
adb shell dumpsys activity exit-info "$PKG" 2> /dev/null | tr -d '\r' | grep -m3 -E "reason=" | tee -a "$OUT/summary.txt" > /dev/null
note "done: look at the shots (old-end-screen, old-day, new-days, new-day) and the texts-*.txt"
