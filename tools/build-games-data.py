#!/usr/bin/env python3
"""Copy the games' shared data files from content/games/ into both apps, and check the copies match (architect
condition 3, docs/ARCHITECTURE.md, 8.12.2026). The source is the only file anyone edits; the app copies are build
output (the Android copy is committed so `--check --strict` can prove it matches). Never fetched at run time.

  python3 tools/build-games-data.py            copy every source into every app that exists
  python3 tools/build-games-data.py --check    fail (exit 1) if a copy exists and differs from its source
  python3 tools/build-games-data.py --strict   with --check: a missing copy also fails (use after the apps wire it in)
  python3 tools/build-games-data.py --only android   (or ios) work on one app's folder only (each platform builder commits its own copy)

A source is sha256-matched byte for byte. The pack file must also pass the shape check below."""
import hashlib, json, shutil, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCES = ["content/games/explain/packs.he.json"]
TARGET_DIRS = ["app/android/app/src/main/assets/games/explain", "app/ios/Gudi/Resources/Data/games/explain"]


def sha(p): return hashlib.sha256(p.read_bytes()).hexdigest()


def shape(src):
    d = json.loads(src.read_text(encoding="utf-8"))
    errs = []
    if d.get("schema") != 1: errs.append("schema must be 1")
    ids = [p.get("id") for p in d.get("packs", [])]
    if len(ids) != len(set(ids)): errs.append("duplicate pack id")
    for need in ("verbs", "hard"):
        if need not in ids: errs.append("pack '%s' is required (mime and station rounds)" % need)
    for p in d.get("packs", []):
        ws = p.get("words", []) + p.get("maybe", [])
        if not p.get("name") or len(p.get("taste", [])) != 3 or not ws: errs.append("pack %s: name, three taste words and words are required" % p.get("id"))
        if len(ws) != len(set(ws)): errs.append("pack %s: a word appears twice" % p.get("id"))
        errs += ["pack %s: empty word" % p.get("id") for w in ws if not w.strip()]
    return errs


def main(argv):
    check, strict = "--check" in argv, "--strict" in argv
    only = argv[argv.index("--only") + 1] if "--only" in argv else None
    targets = [t for t in TARGET_DIRS if not only or "/" + only + "/" in t]
    bad = 0
    for s in SOURCES:
        src = ROOT / s
        for e in shape(src): print("SHAPE", s, e); bad += 1
        for t in targets:
            dst = ROOT / t / src.name
            if check:
                if not dst.exists():
                    print(("MISSING " if strict else "skip (not built yet) ") + str(dst.relative_to(ROOT)))
                    bad += 1 if strict else 0
                elif sha(dst) != sha(src): print("MISMATCH", dst.relative_to(ROOT)); bad += 1
                else: print("ok", dst.relative_to(ROOT))
            else:
                dst.parent.mkdir(parents=True, exist_ok=True); shutil.copyfile(src, dst); print("copied", dst.relative_to(ROOT))
    sys.exit(1 if bad else 0)


main(sys.argv[1:])
