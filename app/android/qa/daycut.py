#!/usr/bin/env python3
"""A day's file after the app's process was killed (24.12.2026, dayrec_kill in run.sh). Prints counts, never a place.
  daycut.py cut <file> <phone's clock at the kill, ms> descent|between
      the file reads to its last whole line, has no closing line, its last reading is from the seconds before the kill, and the
      readings say the kill was in the middle of a descent (fast to the end) or after one (fast, then standing)
  daycut.py kept <file at the kill> <file now> [same]
      every whole line of the first is in the second, in order and first; "same": the two are the same to the byte
Exits 1 with the reason."""
import json, math, sys


def load(path):
    data = open(path, "rb").read()
    whole = [l for l in data.split(b"\n")[:-1] if l.strip()]  # what ends with a newline
    tail = data.rsplit(b"\n", 1)[-1]                          # a line the kill cut, if any
    return data, whole, tail


def stop(why):
    print("BAD: " + why); sys.exit(1)


if sys.argv[1] == "kept":
    (a, old, tail), (b, new, _) = load(sys.argv[2]), load(sys.argv[3])
    if len(sys.argv) > 4 and a != b: stop("the file changed: %d bytes at the kill, %d now" % (len(a), len(b)))
    if new[:len(old)] != old: stop("a line written before the kill is gone (%d lines at the kill, %d now)" % (len(old), len(new)))
    print("kept lines=%d now=%d" % (len(old), len(new))); sys.exit(0)

data, whole, tail = load(sys.argv[2])
at, kind = int(sys.argv[3]), sys.argv[4]
try: rows = [json.loads(l) for l in whole]
except ValueError as e: stop("a whole line does not parse: %s" % e)
if not rows or "v" not in rows[0]: stop("no header")
if any(r.get("ev") in ("stop", "full") for r in rows): stop("a closing line: this was a clean stop, not a kill")
pts = [r for r in rows if "la" in r]
if len(pts) < 20: stop("only %d readings" % len(pts))
late = (at - pts[-1]["t"]) / 1000
if not -5 <= late <= 8: stop("the last reading is %.0f s before the kill" % late)

def speed(p, q):  # by the places, over five readings: an emulator may give no speed of its own
    dy = (q["la"] - p["la"]) * 111320; dx = (q["lo"] - p["lo"]) * 111320 * math.cos(math.radians(p["la"]))
    return math.hypot(dx, dy) / max(1, (q["t"] - p["t"]) / 1000)


# the first readings can still be the emulator's place before the feed: a jump, not a speed
v = [x for x in (speed(p, q) for p, q in zip(pts, pts[5:])) if x < 40]
if not v: stop("no speed between the readings")
end, peak = speed(pts[-6], pts[-1]), max(v)
if kind == "descent" and end < 4: stop("not in a descent at the kill: %.1f m/s in the last 5 readings" % end)
if kind == "between" and not (peak > 6 and end < 2): stop("not after a descent at the kill: peak %.1f m/s, %.1f at the end" % (peak, end))
print("points=%d last=%.1fs before the kill torn=%d bytes=%d peak=%.1f end=%.1f m/s" % (len(pts), late, len(tail), len(data), peak, end))
