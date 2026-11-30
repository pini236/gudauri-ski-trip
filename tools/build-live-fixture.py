#!/usr/bin/env python3
"""Writes tools/fixtures/live-rules.json: the live stage's pure rules (light by sun altitude, camera limits, Kobi side,
side choice, the swap plan, the texture budget). The light cases are computed here by an independent port of the designer's
rule (live handoff section 4) over the packed keys; Android's LiveRulesFixtureTest and iOS's LiveRulesTests read the file."""
import json, math, pathlib
ROOT = pathlib.Path(__file__).resolve().parent.parent
keys = {k["name"]: k for k in json.loads((ROOT / "app/android/app/src/main/assets/redesign/live/peak-live.json").read_text())["lights"]}
NIGHT_BELOW, SUN_UNTIL = -12.0, -5.5
SUN_DIR, NIGHT_DIR = [0.3, 0.2, -0.9], [0.1, 0.9, 0.4]

def smooth(e0, e1, x):
    t = min(max((x - e0) / (e1 - e0), 0), 1); return t * t * (3 - 2 * t)

def light(alt, am, moon):
    seq = ["night", "blue", "dawn", "morning", "noon"] if am else ["night", "blue", "sunset", "after", "noon"]
    alts = [NIGHT_BELOW if n == "night" else keys[n]["alt"] for n in seq]
    a = b = keys[seq[-1]]; t = 0.0
    if alt >= alts[-1]: pass
    elif alt <= alts[0]: a = b = keys["night"]
    else:
        i = 0
        while alt > alts[i + 1]: i += 1
        a, b = keys[seq[i]], keys[seq[i + 1]]; t = (alt - alts[i]) / (alts[i + 1] - alts[i])
    m = lambda f: [a[f][j] + (b[f][j] - a[f][j]) * t for j in range(3)]
    band_on = (1 - t if a.get("band") else 0) + (t if b.get("band") else 0)
    direct = a["direct"] + (b["direct"] - a["direct"]) * t
    stars = a["stars"] + (b["stars"] - a["stars"]) * t
    sun = alt > SUN_UNTIL
    if sun:
        h = max(math.hypot(SUN_DIR[0], SUN_DIR[2]), 1e-6)
        al = max(math.atan2(SUN_DIR[1], h), math.radians(1.2))
        d = [SUN_DIR[0] / h * math.cos(al), math.sin(al), SUN_DIR[2] / h * math.cos(al)]
    else:
        d = list(NIGHT_DIR)
        if not moon: direct *= .6
    glow = direct * (1 - smooth(4, 7, alt)) if sun else 0.0
    sun_up = 1.0 if (alt > 0 and direct > 0 and stars < 1) else 0.0
    return {"alt": alt, "am": am, "moon": moon, "lit": m("lit"), "shade": m("shade"), "zen": m("zen"), "hor": m("hor"),
            "band_on": band_on, "direct": direct, "stars": stars, "dir": d, "glow": glow, "sun_up": sun_up}

alts = [-30, -12, -9, -5.6, -5.4, -1, 0, 1.5, 3.7, 7, 12, 20, 25.7, 40]
cases = [light(a, am, True) for a in alts for am in (True, False)] + [light(-20, True, False), light(-8, False, False)]
out = {
  "note": "Live stage pure rules. light: designer's seven keys by sun altitude (peak-live.json), sun_dir "
          f"{SUN_DIR}, night_dir {NIGHT_DIR}; written by tools/build-live-fixture.py, do not edit by hand. Others are hand-set, from LiveView.kt.",
  "tol": 1e-4,
  "sun_dir": SUN_DIR, "night_dir": NIGHT_DIR, "light": cases,
  "camera": {"open_yaw": 0, "open_dist_k": 0.82, "open_pitch_deg": 30, "kobi": {"tx": -60, "tz": -2596.1, "dist": 5690.4, "pitch_deg": 17},
             "min_dist": 600, "max_dist": 10000, "chosen_free": 0.6, "frame_pitch": 0.5, "turn_s": 1.0, "turn_pitch_lift_deg": 3.5, "kobi_sign_deg": 60,
             "seen_enough": 0.5},
  "step": {"from": {"tx": 600, "ty": 2300, "tz": -500, "dist": 3000, "yaw": 0.3, "pitch": 0.5},
           "cases": [{"to": {"dist": 32000}, "dist": 10000, "centre_kept": False},
                     {"to": {"dist": 250}, "dist": 600, "centre_kept": False},
                     {"to": {"dist": 5000}, "dist": 5000, "centre_kept": False},
                     {"to": {"tx": 9600, "dist": 2000, "yaw": 0.4}, "dist": 2000, "centre_kept": True, "yaw": 0.4},
                     {"to": {"tx": 1000, "tz": -800}, "dist": 3000, "centre_kept": False}]},
  "kobi_side": [{"yaw_deg": d, "on": o} for d, o in [(0, False), (90, False), (119.5, False), (120.5, True), (150, True), (180, True), (-180, True), (-121, True), (-119, False), (240, True), (359, False)]],
  "side": [{"here": 0.5, "front": 0.1, "kobi": 0.9, "side": "keep"}, {"here": 0.49, "front": 0.2, "kobi": 0.7, "side": "kobi"},
           {"here": 0.1, "front": 0.7, "kobi": 0.7, "side": "front"}, {"here": 0.0, "front": 0.3, "kobi": 0.2, "side": "front"}],
  "turn_end_yaw_deg": [{"to_kobi": True, "from_deg": 10, "end": 180}, {"to_kobi": True, "from_deg": -10, "end": -180}, {"to_kobi": False, "from_deg": 170, "end": 0}],
  "swap": {"shows": [{"chosen": c, "temp": t, "metal": m, "shows": ("live" if (m and (c or t)) else "picture")} for c in (False, True) for t in (False, True) for m in (False, True)],
           "fade_ms": 450, "fade_reduced_ms": 1, "live_wait_ms": 3000, "picture_wait_ms": 1500},
  "budget": {"cap_bytes": 33554432, "textures": [{"name": "relief", "w": 1024, "h": 1024, "mips": True}, {"name": "cover", "w": 1024, "h": 1024, "mips": True},
             {"name": "tile", "w": 512, "h": 512, "mips": True}, {"name": "horizon", "w": 4096, "h": 512, "mips": False}, {"name": "cirrus", "w": 2048, "h": 256, "mips": False}]},
}
(ROOT / "tools/fixtures/live-rules.json").write_text(json.dumps(out, indent=1) + "\n")
print("live-rules.json", len(cases), "light cases")
