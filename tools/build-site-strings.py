#!/usr/bin/env python3
"""Build the site's language files from i18n/strings.json (the single source).

Writes site/i18n/<lang>.json for he, en, ru, ka: {"lang", "dir", "released", "strings": {key: value}}.
"pending" counts the strings no native speaker has checked yet ("check"). Since decision 39 that is information
only; the languages the site picks from the browser are listed in site/js/i18n.js (RELEASED).
Keys of the native apps (app.* and moment.*) are left out, unless their "where" names the site (strings both share), and each game (game.<id>.*) gets its own file,
site/i18n/game-<id>.<lang>.json, so the home page does not load the games' words.
The support page's words (support.*) are built into site/support.html by tools/build-support.py. Run after every change to i18n/strings.json:

    python3 tools/build-site-strings.py
"""
import json, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / "i18n" / "strings.json"
OUT = ROOT / "site" / "i18n"
DIRS = {"he": "rtl", "en": "ltr", "ru": "ltr", "ka": "ltr"}


def main():
    data = json.loads(SRC.read_text(encoding="utf-8"))
    langs = data["meta"]["languages"]
    groups = {"": {}}
    for k, v in data["strings"].items():
        # the apps' own strings stay out, except those the site shares with them (their "where" names the site)
        if k.startswith("app.") and "site/" not in v.get("where", ""):
            continue
        # the surfing day's insights (moment.*) are the apps' only: the web does not record a day
        if k.startswith("moment.") and "site/" not in v.get("where", ""):
            continue
        # the support page is static: tools/build-support.py writes its words into site/support.html
        if k.startswith("support."):
            continue
        # Yaniv and the explaining game are in the apps only (decision 102, 8.12.2026): the site gets none of their words
        if k.startswith(("yaniv.", "explain.", "game.explain.")):
            continue
        # the field testers' export is a test build of the Android app only (docs/handoff/2026-10-31-tester-log-consent)
        if k.startswith(("tester.", "poc.")):
            continue
        g = k.split(".")[1] if k.startswith("game.") else ""
        groups.setdefault(g, {})[k] = v
    OUT.mkdir(parents=True, exist_ok=True)
    for g, strings in sorted(groups.items()):
        for lang in langs:
            pending = sum(1 for v in strings.values() if lang in v.get("check", []))
            out = {"lang": lang, "dir": DIRS[lang], "pending": pending,
                   "strings": {k: v[lang] for k, v in sorted(strings.items())}}
            name = f"game-{g}.{lang}.json" if g else f"{lang}.json"
            (OUT / name).write_text(json.dumps(out, ensure_ascii=False, separators=(",", ":")) + "\n", encoding="utf-8")
            print(f"site/i18n/{name}: {len(strings)} strings, " + (f"{pending} not checked by a native speaker" if pending else "checked"))


if __name__ == "__main__":
    main()
