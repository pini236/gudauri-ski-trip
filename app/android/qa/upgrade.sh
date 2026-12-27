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
#   4b. a week (Pini, 27.12.2026 20:57): before the update eight more recordings (seven dates in all, two days with two recordings) are put into the old app's folder
#      (qa/upgradeweek.py; four are opened in the old app's list, two never are, one of them cut in the middle of a line), so the phone
#      holds nine; after the update and after TWO openings of the new app the recording files must be the same in count, names and hash
#   5. one more thing the update is for: in the NEW app a short recording far from Gudauri (Tel Aviv) is kept, as the plain phone
#      test at home could not show (the old store code deleted it); the recording card is answered with "record on the phone only"
# The mountain animates, so the screen dump often fails there: the screens that matter are read from the screenshots, and the
# dump is only used to find a button when it works (with a place by ratio as the fallback).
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
sameraw() { # sameraw <before list> <after list>: the recording files are the same, the cut day apart (it is looked at by cutcheck)
  diff -q <(grep -v "${CUT:-NO-SUCH-FILE}" "$1") <(grep -v "${CUT:-NO-SUCH-FILE}" "$2") > /dev/null
}
cutcheck() { # cutcheck <label>: the cut day (torn last line): every whole line it had is still the start of the file
  [ -n "$ROOT" ] && [ -n "$CUT" ] || return 0
  adb pull "/data/data/$PKG/files/dayrec/$CUT" "$OUT/cut-$1.jsonl" > /dev/null 2>&1
  python3 - "$OUT/week/late/$CUT" "$OUT/cut-$1.jsonl" <<'PY' | tee -a "$OUT/summary.txt"
import sys
a = open(sys.argv[1], "rb").read()
try:
    b = open(sys.argv[2], "rb").read()
except OSError:
    print("cut day: the file is gone"); sys.exit(1)
whole = a[: a.rfind(b"\n") + 1]
ok = b.startswith(whole)
print("cut day (%s): %d bytes before, %d after; every whole line it had is still the start of the file: %s; torn tail of %d bytes %s; %d bytes added after the whole lines" % (
    sys.argv[2].rsplit("-", 1)[-1].replace(".jsonl", ""), len(a), len(b), ok, len(a) - len(whole),
    "kept" if b.startswith(a) else "not kept", len(b) - len(whole) if ok else -1))
sys.exit(0 if ok else 1)
PY
  [ "${PIPESTATUS[0]}" -eq 0 ] || fail "the cut day lost a whole line"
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
# the emulator has just booted: wait for a quiet system (run 52159768439: the launcher kept answering "not responding" on a busy start)
for i in $(seq 1 60); do
  load=$(adb shell cat /proc/loadavg 2> /dev/null | cut -d' ' -f1 | tr -d '\r')
  [ "$(adb shell getprop sys.boot_completed | tr -d '\r')" = 1 ] && awk -v l="${load:-99}" 'BEGIN { exit !(l < 6) }' && break
  sleep 3
done
note "settled: load $load"
adb shell input keyevent KEYCODE_HOME; sleep 10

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
for i in $(seq 1 30); do
  xy=$(where "~^הקלטת גלישה"); [ -n "$xy" ] && break
  if [ "$woke" -lt 2 ] && [ -n "$(where '~פתיחה מתוכננת|ימים לפתיחה')" ]; then woke=$((woke + 1)); tap $((W / 2)) $((H / 4)); sleep 2; fi
  sleep 2
done
[ -n "$xy" ] || note "old: the screen dump did not find the record button; its place is pressed (bottom bar, start side)"
sleep 3; shot old-open
# a clean install opens the first-run hints: a tap anywhere is the next hint
for i in $(seq 1 8); do [ -n "$(where '~רמז [0-9]+ מתוך')" ] || break; tap $((W / 2)) $((H / 2)); sleep 1.5; done
xy=$(where "~^הקלטת גלישה"); [ -n "$xy" ] || xy="$((W * 102 / 1000)) $((H * 925 / 1000))"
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
sleep 8; shot old-end-screen
note "old: the end screen is in old-end-screen (the title, the numbers: descents, metres down, km, the time of the day)"

tapbtn() { # tapbtn <regex> [fallback x ratio y ratio, per thousand]: a button by its words, else by its place
  local xy; xy=$(where "$1")
  if [ -n "$xy" ]; then tap $xy; return 0; fi
  if [ -n "${2:-}" ]; then tap $((W * $2 / 1000)) $((H * $3 / 1000)); return 0; fi
  return 1
}
open_menu_days() { # open_menu_days <prefix>: the menu pill, the tile "הימים שלי" (again if the menu is still there), a shot of the list
  local p=$1 xy i
  for i in 1 2 3; do xy=$(where "~^תפריט\.?$"); [ -n "$xy" ] && break; sleep 2; done
  [ -n "$xy" ] || xy="$((W * 838 / 1000)) $((H * 925 / 1000))"   # the pill "תפריט" at the bottom end of the bar
  tap $xy; sleep 5; shot "$p-menu"
  for i in 1 2 3; do
    tapbtn "~^הימים שלי$" 738 725; sleep 6
    # the menu is still and its dump works, the list's background animates and its dump fails: the menu is gone when "מצלמות חיות" is not in the dump
    uidump; grep -q "מצלמות חיות" "$OUT/ui.xml" 2> /dev/null || break
  done
  shot "$p-days"
}

# the days list of the OLD app, through the menu (the end screen is left with one back key; the shot of the list is the "before")
adb shell input keyevent KEYCODE_BACK; sleep 4
open_menu_days old
analysis_summary() { # analysis_summary <name>: what the app worked out of the recording (version, points, descents, metres, km)
  [ -n "$ROOT" ] || return 0
  rm -f "$OUT/analysis-$1.json"; local f="${2:-}"
  [ -n "$f" ] || f=$(adb shell "ls /data/data/$PKG/files/dayrec/ 2>/dev/null" | tr -d '\r' | grep -E '^day-[0-9]+\.analysis\.json$' | head -1)
  [ -n "$f" ] || { note "analysis $1: no analysis file"; return 0; }
  adb pull "/data/data/$PKG/files/dayrec/$f" "$OUT/analysis-$1.json" > /dev/null 2>&1
  DESC=$(python3 -c "import json,sys; print(sum(1 for s in json.load(open(sys.argv[1])).get('segments',[]) if s.get('type')=='descent'))" "$OUT/analysis-$1.json" 2> /dev/null)
  python3 - "$OUT/analysis-$1.json" "$1" <<'PY' | tee -a "$OUT/summary.txt"
import json, sys
d = json.load(open(sys.argv[1]))
segs = d.get("segments", [])
desc = [s for s in segs if s.get("type") == "descent"]
print("analysis %s: version %s (analysis %s), %s points, %d descents, %d m down, %.2f km, %d segments" % (
    sys.argv[2], d.get("v"), d.get("analysis"), d.get("points"), len(desc), round(sum(s.get("drop_m", 0) for s in desc)),
    sum(s.get("dist_m", 0) for s in desc) / 1000, len(segs)))
PY
}
DESC=0; analysis_summary old
[ -z "$ROOT" ] || [ "${DESC:-0}" -ge 1 ] || fail "old: the recording has no descent in its analysis: the test would show nothing"

# =================== a week of days (Pini, 27.12.2026 20:57: someone who skied a whole week must not lose any recording) ===================
# the day just recorded stays the real one; six more days with other dates are put into the old app's recording folder the way the
# recorder writes them (qa/upgradeweek.py): four are opened in the old app's list (it works them out), two are never opened in it
LIVE=""; WEEK=0; CUT=""
if [ -n "$ROOT" ]; then
  LIVE=$(adb shell "ls /data/data/$PKG/files/dayrec/" 2> /dev/null | tr -d '\r' | grep -E '^day-[0-9]+\.jsonl$' | head -1)
fi
if [ -n "$LIVE" ]; then
  adb shell am force-stop "$PKG"; sleep 1
  mkdir -p "$OUT/week"
  adb pull "/data/data/$PKG/files/dayrec/$LIVE" "$OUT/week/live.jsonl" > /dev/null 2>&1
  python3 "$HERE/upgradeweek.py" "$OUT/week/live.jsonl" "$LIVE" "$FX/dayrec-logs/full_day.jsonl" "$OUT/week" | tee -a "$OUT/summary.txt"
  CUT=$(cat "$OUT/week/cut.txt" 2> /dev/null)
  OWNER=$(adb shell stat -c %u:%g "/data/data/$PKG/files/dayrec/$LIVE" | tr -d '\r'); MODE=$(adb shell stat -c %a "/data/data/$PKG/files/dayrec/$LIVE" | tr -d '\r')
  putweek() { # putweek <folder>: every recording file of it into the app's folder, owned and labelled as the app's own
    local f b
    for f in "$OUT/week/$1"/day-*.jsonl; do
      b=$(basename "$f")
      adb push "$f" "/data/local/tmp/$b" > /dev/null 2>&1
      adb shell "cp /data/local/tmp/$b /data/data/$PKG/files/dayrec/$b && chown $OWNER /data/data/$PKG/files/dayrec/$b && chmod $MODE /data/data/$PKG/files/dayrec/$b && restorecon /data/data/$PKG/files/dayrec/$b && rm /data/local/tmp/$b" > /dev/null 2>&1
    done
  }
  putweek early
  adb shell am start -W -n "$ACT" > /dev/null; sleep 20
  open_menu_days old-week
  texts old-week-days; seen_texts old-week-days
  adb shell input swipe $((W / 2)) $((H * 75 / 100)) $((W / 2)) $((H * 35 / 100)) 700; sleep 3; shot old-week-days-2
  note "old: analysis files after its list was opened: $(adb shell "ls /data/data/$PKG/files/dayrec/" 2> /dev/null | tr -d '\r' | grep -cE '^day-[0-9]+\.analysis\.json$') (six recordings were put there, one was recorded)"
  adb shell am force-stop "$PKG"; sleep 2
  putweek late
  WEEK=1
fi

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

adb logcat -c 2> /dev/null
kill "$LOGCAT" 2> /dev/null; adb logcat -v time > "$OUT/logcat-new.txt" 2>&1 & LOGCAT=$!
adb shell am start -W -n "$ACT" > /dev/null
sleep 25; shot new-open; texts new-open; note "new open: $(tr '\n' '|' < "$OUT/texts-new-open.txt" | head -c 400)"
# the new version asks once for the recording card on the first opening: "not now" (nothing is accepted, nothing is sent)
for i in 1 2 3; do
  xy=$(where "~^לסגור את היום$"); [ -n "$xy" ] && { shot new-cut-sheet; tap $xy; note "new: the 'day was cut' sheet is answered with 'close the day', as a person can"; sleep 4; continue; }
  xy=$(where "~^לא עכשיו$"); [ -n "$xy" ] && { tap $xy; sleep 3; continue; }
  break
done
sleep 2; shot new-mountain

# the days list of the NEW app: the menu, "הימים שלי", the first card, its day
open_menu_days new
texts new-days; seen_texts new-days
adb shell input swipe $((W / 2)) $((H * 75 / 100)) $((W / 2)) $((H * 35 / 100)) 700; sleep 3; shot new-days-2
adb shell input swipe $((W / 2)) $((H * 35 / 100)) $((W / 2)) $((H * 90 / 100)) 700; sleep 3
tap $((W / 2)) $((H * 512 / 1000)); sleep 9; shot new-day
adb shell input swipe $((W / 2)) $((H * 75 / 100)) $((W / 2)) $((H * 30 / 100)) 700; sleep 3; shot new-day-2
adb shell input swipe $((W / 2)) $((H * 75 / 100)) $((W / 2)) $((H * 30 / 100)) 700; sleep 3; shot new-day-3
analysis_summary new "${LIVE%.jsonl}.analysis.json"
for f in dayrec_disclosure dayrec_upload; do
  [ -z "$ROOT" ] || { echo "== $f.xml"; adb shell "cat /data/data/$PKG/shared_prefs/$f.xml" 2> /dev/null | tr -d '\r' | sed 's/^/  /'; } >> "$OUT/prefs-new.txt"
done
sleep 3; datafiles after-open
rawlogs after-open > "$OUT/rawlogs-after.txt"
if [ -n "$ROOT" ]; then
  sameraw "$OUT/rawlogs-before.txt" "$OUT/rawlogs-after.txt" && note "every recording file but the cut one is byte for byte the same after the update and the first opening" || { fail "a recording file changed or went"; diff "$OUT/rawlogs-before.txt" "$OUT/rawlogs-after.txt" | head | tee -a "$OUT/summary.txt"; }
  cutcheck first-open
  diff "$OUT/data-before-upgrade.sha" "$OUT/data-after-open.sha" > "$OUT/data-changes.txt"; note "files of the app's folder that the new version added or changed: $(grep -c '^>' "$OUT/data-changes.txt") ($(grep -c '^<' "$OUT/data-changes.txt") before-versions gone; see data-changes.txt)"
fi

# =================== the second opening of the new app (nothing may change on the way) ===================
adb shell am force-stop "$PKG"; sleep 2
adb shell am start -W -n "$ACT" > /dev/null; sleep 20; shot second-open
open_menu_days second
texts second-days; seen_texts second-days
sleep 3; datafiles after-second-open
rawlogs after-second-open > "$OUT/rawlogs-second.txt"
if [ -n "$ROOT" ]; then
  note "recording files: before the update $(wc -l < "$OUT/rawlogs-before.txt"), after the first opening $(wc -l < "$OUT/rawlogs-after.txt"), after the second $(wc -l < "$OUT/rawlogs-second.txt"); names: $(awk '{print $2}' "$OUT/rawlogs-second.txt" | sed 's#.*/##' | tr '\n' ' ')"
  sameraw "$OUT/rawlogs-before.txt" "$OUT/rawlogs-second.txt" && note "every recording file but the cut one, count, name and hash, is the same after the second opening" || { fail "a recording file changed or went by the second opening"; diff "$OUT/rawlogs-before.txt" "$OUT/rawlogs-second.txt" | head | tee -a "$OUT/summary.txt"; }
  [ "$(wc -l < "$OUT/rawlogs-before.txt")" = "$(wc -l < "$OUT/rawlogs-second.txt")" ] || fail "the number of recording files changed"
  cutcheck second-open
  [ "$WEEK" -eq 1 ] && [ "$(wc -l < "$OUT/rawlogs-before.txt")" -ge 9 ] || fail "the week was not put on the phone: $(wc -l < "$OUT/rawlogs-before.txt") recording files before the update"
  adb shell "cd /data/data/$PKG/files/dayrec && for f in day-*.analysis.json; do echo \"\$f \$(grep -o '\"analysis\":[0-9]*' \$f | head -1)\"; done" 2> /dev/null | tr -d '\r' | tee "$OUT/analysis-versions-second.txt" | sed 's/^/  /' | tee -a "$OUT/summary.txt"
fi

# =================== a recording far from Gudauri, in the new app (the thing the plain test at home could not show) ===================
adb shell am force-stop "$PKG"; sleep 2
adb emu geo fix 34.7818 32.0853 20 10 0 > /dev/null 2>&1; adb emu sensor set pressure 1013.2 > /dev/null 2>&1; sleep 2
adb shell am start -W -n "$ACT" > /dev/null; sleep 20
for i in 1 2; do xy=$(where "~^לא עכשיו$"); [ -n "$xy" ] && { tap $xy; sleep 2; }; done
xy=$(where "~^הקלטת גלישה"); [ -n "$xy" ] || xy="$((W * 102 / 1000)) $((H * 925 / 1000))"
shot home-before-record; tap $xy
started=""
for i in $(seq 1 25); do
  xy=$(where "~^(While using the app|Allow|בזמן השימוש באפליקציה|אפשר)$")
  if [ -n "$xy" ] && adb shell dumpsys window 2> /dev/null | grep -q "permissioncontroller"; then tap $xy; sleep 2; continue; fi
  xy=$(where "~^להקליט רק בטלפון$"); [ -n "$xy" ] && { shot home-card; tap $xy; sleep 2; continue; }
  xy=$(where "מתחילים"); [ -n "$xy" ] && { shot home-first; tap $xy; sleep 2; continue; }
  adb shell dumpsys activity services "$PKG" 2> /dev/null | grep -q DayRecService && { started=1; break; }
  sleep 2
done
if [ -n "$started" ]; then
  # far from the mountain the app asks if to record anyway (the plain test at home met this sheet): answer it, as a person does
  sleep 3; shot home-far-sheet
  tapbtn "להקליט בכל זאת" 500 930; sleep 3; shot home-recording-live
  for i in $(seq 1 45); do
    adb emu geo fix "$(awk -v i=$i 'BEGIN { printf "%.6f", 34.7818 + i * 0.00003 }')" "$(awk -v i=$i 'BEGIN { printf "%.6f", 32.0853 - i * 0.00002 }')" 20 10 1 > /dev/null 2>&1; sleep 1
  done
  shot home-recording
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
  adb shell dumpsys activity services "$PKG" 2> /dev/null | grep -q DayRecService && fail "home: the recording did not stop"
  sleep 8; shot home-end-screen
  datafiles after-home
  rawlogs after-home > "$OUT/rawlogs-home.txt"
  [ -z "$ROOT" ] || { [ "$(wc -l < "$OUT/rawlogs-home.txt")" -ge $(( $(wc -l < "$OUT/rawlogs-before.txt") + 1 )) ] && note "the recording made in Tel Aviv is kept: $(wc -l < "$OUT/rawlogs-home.txt") recording files on the phone" || fail "the recording made in Tel Aviv is not on the phone (files: $(wc -l < "$OUT/rawlogs-home.txt"))"; }
  adb shell input keyevent KEYCODE_BACK; sleep 4
  open_menu_days home
else
  texts home-not-started; fail "home: the recording did not start in the new app"; shot home-not-started
fi
grep -A4 "FATAL EXCEPTION" "$OUT/logcat-new.txt" | grep -q "Process: $PKG," && fail "the new build crashed"
adb shell pidof "$PKG" > /dev/null || note "the new build is not running at the end (the last screens were left)"
adb shell dumpsys activity exit-info "$PKG" 2> /dev/null | tr -d '\r' | grep -m3 -E "reason=" | tee -a "$OUT/summary.txt" > /dev/null
note "done: look at the shots (old-end-screen, old-days, new-days, new-day, home-end-screen, home-days-2) and the texts-*.txt"
