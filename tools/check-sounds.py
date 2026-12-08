#!/usr/bin/env python3
"""Check licenses/sounds.md: every register row has a source and a CC0 licence; with --strict every sound file
under the apps' games folders is listed. Rows are `| file | used for | source | licence | checked | original | added by |`."""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
EXT = {".ogg", ".m4a", ".caf", ".wav", ".mp3", ".aac"}
DIRS = ["app/android/app/src/main/assets/games", "app/android/app/src/main/res/raw", "app/ios/Gudi/Resources/Games", "app/ios/Gudi/Games"]


def main():
    strict, bad = "--strict" in sys.argv, 0
    rows = []
    for line in (ROOT / "licenses/sounds.md").read_text(encoding="utf-8").split("## Register", 1)[1].splitlines():
        if line.startswith("|") and not line.startswith("|---"):
            c = [x.strip() for x in line.strip().strip("|").split("|")]
            if len(c) == 7 and c[0] and c[0] != "File in the app": rows.append(c)
    for c in rows:
        if not c[2] or c[3].upper() != "CC0": print("BAD ROW (source and CC0 licence needed):", c[0]); bad += 1
    if strict:
        listed = {Path(r[0]).name for r in rows}
        for d in DIRS:
            for f in (ROOT / d).rglob("*") if (ROOT / d).exists() else []:
                if f.suffix.lower() in EXT and f.name not in listed:
                    print("NOT IN THE REGISTER:", f.relative_to(ROOT)); bad += 1
    print("%d registered sounds, %d problems" % (len(rows), bad))
    sys.exit(1 if bad else 0)


main()
