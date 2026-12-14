#!/usr/bin/env python3
"""Copy the site's data into the native apps (read-only: never writes into site/).

Usage: python3 tools/build-app-data.py <out-dir>
Writes <out-dir>/data/{terrain,runs-and-lifts,videos-seed,resorts,places,prices,peak,whats-new,new-routes,profiles,dayrec-params}.json and sample-day.bin, <out-dir>/audio/*.wav and
<out-dir>/pano/*.webp (the real view from the village through the day, for the home page) and <out-dir>/thumbs/*.webp
(the games page's pictures).
profiles.json is the elevation profile of each run in the descent game, taken from
the site's game (site/games/descent, its page or its script) so the app plays the exact same runs as the site.
trip.json (the group's flight and names) is never copied: see docs/USERS.md.
"""
import gzip
import json
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SITE = ROOT / "site"


def descent_source():
    """The descent's code on the site: in its page, or in a script of its own next to it (since the site's content
    security policy moved inline scripts out). The first file that holds the runs."""
    d = SITE / "games/descent"
    for f in [d / "index.html", *sorted(d.glob("*.js"))]:
        if f.exists():
            text = f.read_text(encoding="utf-8")
            if "const PROFILES = " in text:
                return text
    raise SystemExit("no PROFILES in site/games/descent")


def profiles():
    html = descent_source()
    marker = "const PROFILES = "
    start = html.index(marker) + len(marker)
    data, _ = json.JSONDecoder().raw_decode(html[start:])
    return [{**{k: p[k] for k in ("key", "color", "len", "top", "bot", "step", "h")}, "lift": p.get("lift", "")} for p in data]


def main():
    out = Path(sys.argv[1]).resolve()
    (out / "data").mkdir(parents=True, exist_ok=True)
    (out / "audio").mkdir(parents=True, exist_ok=True)
    for name in ("terrain.json", "runs-and-lifts.json", "videos-seed.json", "resorts.json", "places.json", "prices.json", "peak.json", "whats-new.json", "new-routes.json", "services.json"):
        shutil.copyfile(SITE / "data" / name, out / "data" / name)
    # the ski day's analysis numbers, the same file the reference tool and the iPhone read (decision 76, m-8 condition 4)
    shutil.copyfile(ROOT / "tools/fixtures/dayrec-params.json", out / "data/dayrec-params.json")
    # the example day of My days (round 29, "example"): a synthetic day from the real lines, packed (the apps read it gzipped)
    with open(ROOT / "tools/fixtures/dayrec-logs/full_day.jsonl", "rb") as src, gzip.GzipFile(out / "data/sample-day.bin", "wb", 9, mtime=0) as dst:
        shutil.copyfileobj(src, dst)
    (out / "data/profiles.json").write_text(json.dumps(profiles(), separators=(",", ":")), encoding="utf-8")
    for wav in sorted((SITE / "audio").glob("*.wav")):
        shutil.copyfile(wav, out / "audio" / wav.name)
    (out / "pano").mkdir(parents=True, exist_ok=True)
    for img in sorted((SITE / "img/pano").glob("*.webp")):
        shutil.copyfile(img, out / "pano" / img.name)
    # the games page's pictures, the site's (round 8, GP2)
    (out / "thumbs").mkdir(parents=True, exist_ok=True)
    for img in sorted((SITE / "games/thumbs").glob("*.webp")):
        shutil.copyfile(img, out / "thumbs" / img.name)


if __name__ == "__main__":
    main()
