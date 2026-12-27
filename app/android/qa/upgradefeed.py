#!/usr/bin/env python3
"""Feeds the emulator's GPS and barometer with a stretch of the reference tool's synthetic day (the upgrade test, 27.12.2026).
Source: tools/fixtures/dayrec-logs/full_day.jsonl, made from real run lines with made-up times, one reading a second; which part
of it is a lift, a stop or a descent is what tools/fixtures/dayrec-cases.json says ("full_day").
Usage: upgradefeed.py <fixtures folder> first|play <from s> <to s>
  The seconds are counted from the day's first reading.
  first: puts the phone on the first reading of the stretch (so the recording does not start with a jump) and exits.
  play:  plays the stretch in real time, once, and exits at its end (the phone stays on the last place)."""
import json, os, subprocess, sys, time

fx, mode, a, b = sys.argv[1], sys.argv[2], float(sys.argv[3]), float(sys.argv[4])
rows = [r for r in map(json.loads, open(os.path.join(fx, "dayrec-logs/full_day.jsonl"), encoding="utf-8")) if "la" in r]
t0 = rows[0]["t"]
rows = [r for r in rows if a * 1000 <= r["t"] - t0 <= b * 1000]
if not rows:
    sys.exit("no readings between %s s and %s s" % (a, b))


def emu(*args):
    subprocess.run(["adb", "emu", *args], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def put(r):
    # geo fix <lon> <lat> <altitude> <satellites> <velocity in knots> (as dayrecfeed.py and gpsreplay.py)
    emu("geo", "fix", "%.7f" % r["lo"], "%.7f" % r["la"], "%.1f" % r["a"], "10", "%.2f" % ((r.get("s") or 0) * 1.943844))
    emu("sensor", "set", "pressure", "%.3f" % r["p"])


if mode == "first":
    put(rows[0])
    print("first reading: %.5f %.5f %.0f m" % (rows[0]["la"], rows[0]["lo"], rows[0]["a"]))
    sys.exit(0)
start = time.time()
for i, r in enumerate(rows):
    wait = start + i - time.time()
    if wait > 0:
        time.sleep(wait)
    put(r)
print("played %d readings" % len(rows))
