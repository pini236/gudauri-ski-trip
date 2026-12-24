#!/usr/bin/env python3
"""Feeds the emulator's GPS and barometer with a stretch of the reference tool's synthetic day (24.12.2026, dayrec_kill in run.sh):
tools/fixtures/dayrec-logs/full_day.jsonl, made from the real run lines with made-up times, one reading a second. Which part of the
day is a descent is what tools/fixtures/dayrec-cases.json says. Usage: dayrecfeed.py <fixtures folder> descent|between
  descent: from the first seconds of the first descent, down to its end (about 4 minutes)
  between: the last 35 s of that descent, then the stop at the bottom before the next lift (about a minute)
Runs until killed; at the end of the stretch it stays on its last place."""
import json, os, subprocess, sys, time

fx, kind = sys.argv[1], sys.argv[2]
cases = json.load(open(os.path.join(fx, "dayrec-cases.json"), encoding="utf-8"))["cases"]
segs = next(c for c in cases if c["name"] == "full_day")["expected"]["final"]["segments"]
i = next(k for k, s in enumerate(segs) if s["type"] == "descent" and segs[k + 1]["type"] == "stop")
a, b = (segs[i]["t0"] + 5000, segs[i]["t1"]) if kind == "descent" else (segs[i]["t1"] - 35000, segs[i + 1]["t1"])
rows = [r for r in map(json.loads, open(os.path.join(fx, "dayrec-logs/full_day.jsonl"), encoding="utf-8")) if "la" in r and a <= r["t"] <= b]


def emu(*args):
    subprocess.run(["adb", "emu", *args], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


start = time.time()
while True:
    r = rows[min(int(time.time() - start), len(rows) - 1)]
    # geo fix <lon> <lat> <altitude> <satellites> <velocity in knots> (as gpsreplay.py)
    emu("geo", "fix", "%.7f" % r["lo"], "%.7f" % r["la"], "%.1f" % r["a"], "10", "%.2f" % ((r.get("s") or 0) * 1.943844))
    emu("sensor", "set", "pressure", "%.3f" % r["p"])
    time.sleep(max(0.05, 1 - (time.time() - start) % 1))
