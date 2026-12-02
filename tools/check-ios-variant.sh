#!/bin/sh
# Gate on the COMPILED app's Info.plist (architect, docs/ARCHITECTURE.md, m-13 condition 4), not on the yml.
# One build since I11 (2.12.2026): the ski day is part of the app. usage: check-ios-variant.sh <Info.plist inside the .app>
# Fails if background location or the temporary-location key is missing, or if the marketing version is not above 1.1.
set -u
PLIST="$1"
[ -f "$PLIST" ] || { echo "::error::no Info.plist at $PLIST"; exit 1; }
has_bg=no
if plutil -extract UIBackgroundModes json -o - "$PLIST" 2>/dev/null | grep -q '"location"'; then has_bg=yes; fi
has_tmp=no
if plutil -extract NSLocationTemporaryUsageDescriptionDictionary json -o - "$PLIST" >/dev/null 2>&1; then has_tmp=yes; fi
V=$(plutil -extract CFBundleShortVersionString raw -o - "$PLIST" 2>/dev/null || echo "")
echo "background-location=$has_bg temporary-location=$has_tmp marketing version=$V"
[ "$has_bg" = yes ] && [ "$has_tmp" = yes ] || { echo "::error::the build must carry both location keys (background location and temporary full accuracy)"; exit 1; }
[ -n "$V" ] || { echo "::error::no marketing version"; exit 1; }
# above 1.1: compare as numbers part by part
python3 - "$V" <<'PY' || { echo "::error::the marketing version $V is not above 1.1"; exit 1; }
import sys
v=[int(x) for x in sys.argv[1].split('.')]; w=[1,1]
v+= [0]*(3-len(v)); w+=[0]*(3-len(w))
sys.exit(0 if v>w else 1)
PY
