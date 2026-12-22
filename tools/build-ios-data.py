#!/usr/bin/env python3
"""Copy the site's data into the iPhone app (read-only: never writes into site/).

Usage: python3 tools/build-ios-data.py [out-dir]
Default out-dir: app/ios/Gudi/Resources/Data (git-ignored, made at build time, like Android's).
The iPhone's own copy of tools/build-app-data.py (docs/ARCHITECTURE.md, review of 21.10.2026: Android's tool stays
as it is). trip.json (the group's flight and names) is never copied: see docs/USERS.md.
"""
import hashlib
import json
import shutil
import zlib
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SITE = ROOT / "site"
FILES = ("terrain.json", "runs-and-lifts.json", "videos-seed.json", "resorts.json", "places.json", "prices.json", "services.json")
# the ski day's analysis reads its thresholds from the reference tool's file, as it is (decision 76, m-8 condition 4)
FIXTURES = ("dayrec-params.json",)


def descent_profiles():
    """The descent's five runs (the site's PROFILES in site/games/descent, its page or its own script), as Android's
    tools/build-app-data.py exports them, so the iPhone plays the exact same runs as the site."""
    d = SITE / "games/descent"
    marker = "const PROFILES = "
    for f in [d / "index.html", *sorted(d.glob("*.js"))]:
        if f.exists() and marker in (text := f.read_text(encoding="utf-8")):
            data, _ = json.JSONDecoder().raw_decode(text[text.index(marker) + len(marker):])
            return [{**{k: p[k] for k in ("key", "color", "len", "top", "bot", "step", "h")}, "lift": p.get("lift", "")} for p in data]
    raise SystemExit("no PROFILES in site/games/descent")


# The painted mountain (iPhone redesign, part I1a; architect, docs/ARCHITECTURE.md, Gate 0 (b)): the contract
# `site/data/peak.json` (schema 1, never peak-poc.json) and the packaged picture set and live textures, the very files
# Android packs (its assets/redesign, the one copy of the painter's output; the front view's sha256 in peak.json says
# they are the right ones). WebP is decoded by ImageIO. Sizes are gated so the app does not grow past the architect's number.
ANDROID_PEAK = ROOT / "app/android/app/src/main/assets/redesign"
PICTURES_MAX = int(1.2 * 1024 * 1024)   # the seven hero pictures packed
ENAMEL_MAX = 450 * 1024                 # the design's pins
ADDITION_MAX = 4 * 1024 * 1024          # the whole addition (peak.json, pictures, near set, live textures)


def village_frame(out):
    # the painted village's frame (Android's village.json `proj`): which places the food screen calls "in the village"
    v = json.loads((ANDROID_PEAK / "village/village.json").read_text(encoding="utf-8"))["village"]
    frame = dict(v["proj"]); frame["W"] = v["W"]; frame["H"] = v["H"]
    (out / "village-frame.json").write_text(json.dumps(frame, separators=(",", ":")), encoding="utf-8")
    # the village's vector layer (roads, buildings, runs, lift wires) the food screen draws over the picture, in the picture's points
    keep = {"details": v["details"], "pistes": [{"color": x["color"], "l": x["l"]} for x in v["pistes"]],
            "lifts": [x["wire"] for x in v["lifts"]]}
    (out / "village-layer.json").write_text(json.dumps(keep, separators=(",", ":")), encoding="utf-8")
    # the seven painted village pictures (the food screen's village tab), the very files Android packs
    (out / "village").mkdir(exist_ok=True)
    for name in v["images"].values():
        shutil.copyfile(ANDROID_PEAK / "village" / name, out / "village" / Path(name).name)


def peak_data(out):
    peak = json.loads((SITE / "data/peak.json").read_text(encoding="utf-8"))
    if peak.get("schema") != 1:
        raise SystemExit(f"peak.json: schema {peak.get('schema')}, this build reads 1")
    shutil.copyfile(SITE / "data/peak.json", out / "peak.json")
    # new this season (WN, 14.12.2026; architect: on both refresh lists): the list and the approximate routes
    for name in ("whats-new.json", "new-routes.json"):
        shutil.copyfile(SITE / "data" / name, out / name)
    total = (SITE / "data/peak.json").stat().st_size
    base = out / "peak"
    for sub in ("img", "live"):
        (base / sub).mkdir(parents=True, exist_ok=True)
        for f in sorted((ANDROID_PEAK / sub).glob("*")):
            shutil.copyfile(f, base / sub / f.name)
            total += f.stat().st_size
    # the runs button's seven thumbs, two ends each (tools/build-runs-thumbs.py; architect approved 27.11.2026, ~20 KB)
    (base / "runs").mkdir(parents=True, exist_ok=True)
    for f in sorted((ROOT / "tools/assets/runs-thumbs").glob("*.webp")):
        shutil.copyfile(f, base / "runs" / f.name)
        total += f.stat().st_size
    front = next(v for v in peak["views"] if v["id"] == "front")
    pics = 0
    for im in front["images"]:
        f = base / "img" / im["file"]
        if not f.exists():
            raise SystemExit(f"peak: {im['file']} is in peak.json but not packaged")
        if f.stat().st_size != im["bytes"] or hashlib.sha256(f.read_bytes()).hexdigest() != im["sha256"]:
            raise SystemExit(f"peak: {im['file']} differs from peak.json (bytes or sha256): run tools/build-peak.py")
        pics += im["bytes"]
    if pics > PICTURES_MAX:
        raise SystemExit(f"peak: the pictures are {pics} bytes, over {PICTURES_MAX}")
    if total > ADDITION_MAX:
        raise SystemExit(f"peak: the addition is {total} bytes, over {ADDITION_MAX}")
    print(f"peak: pictures {pics // 1024} KB, addition {total // 1024} KB")


def main():
    out = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else ROOT / "app/ios/Gudi/Resources/Data"
    out.mkdir(parents=True, exist_ok=True)
    for name in FILES:
        shutil.copyfile(SITE / "data" / name, out / name)
    for name in FIXTURES:
        shutil.copyfile(ROOT / "tools/fixtures" / name, out / name)
    (out / "profiles.json").write_text(json.dumps(descent_profiles(), separators=(",", ":")), encoding="utf-8")
    # the example day of My days (round 29, "דוגמה"), only in the ski-day build (project-dayrec.yml adds this folder;
    # the plain 1.0 build does not carry it). Raw DEFLATE, which NSData's .zlib unpacks on the phone.
    dayrec = out.parent / "DayRec"
    dayrec.mkdir(parents=True, exist_ok=True)
    c = zlib.compressobj(9, zlib.DEFLATED, -15)
    log = (ROOT / "tools/fixtures/dayrec-logs/full_day.jsonl").read_bytes()
    (dayrec / "sample-day.bin").write_bytes(c.compress(log) + c.flush())
    # the real view from the village through the day, for the home page (site/img/pano; design/round3/panorama.py)
    (out / "pano").mkdir(exist_ok=True)
    panos = sorted((SITE / "img/pano").glob("*.webp"))
    for img in panos:
        shutil.copyfile(img, out / "pano" / img.name)
    # the pass's recorded sounds (site/audio; the tear is CC BY, credited in about)
    (out / "audio").mkdir(exist_ok=True)
    for snd in sorted((SITE / "audio").glob("*.wav")):
        shutil.copyfile(snd, out / "audio" / snd.name)
    # the enamel pins of the design (design/enamel, drawn in code; 384 px, transparent)
    (out / "enamel").mkdir(exist_ok=True)
    pins = sorted((ROOT / "design/enamel/out").glob("*.webp"))
    if sum(f.stat().st_size for f in pins) > ENAMEL_MAX:
        raise SystemExit(f"enamel: the pins are over {ENAMEL_MAX} bytes")
    for f in pins:
        shutil.copyfile(f, out / "enamel" / f.name)
    # the games page's pictures (site/games/thumbs), as Android's assets/thumbs
    (out / "thumbs").mkdir(exist_ok=True)
    for img in sorted((SITE / "games/thumbs").glob("*.webp")):
        shutil.copyfile(img, out / "thumbs" / img.name)
    # the explaining game's word packs: the one source content/games/explain/packs.he.json, copied as it is
    # (tools/build-games-data.py --check is the match check; never fetched at run time)
    (out / "games/explain").mkdir(parents=True, exist_ok=True)
    shutil.copyfile(ROOT / "content/games/explain/packs.he.json", out / "games/explain/packs.he.json")
    peak_data(out)
    village_frame(out)
    print(f"copied {len(FILES)} files and {len(panos)} views to {out}")


if __name__ == "__main__":
    main()
