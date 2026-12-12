#!/bin/sh
# Gate on the iOS release build (manager, 6.11.2026; one build since I11, 2.12.2026): the compiled app must not carry a tester's
# raw-log export. Looks at the strings in the executable. Convention: the tester export's type or key contains
# "TesterExport" or "RawLogExport". (The background-location calls are legitimate now: the ski day is part of the app.)
# usage: check-ios-store-binary.sh <path to the app's executable>
set -u
B="$1"
[ -f "$B" ] || { echo "::error::no executable at $B"; exit 1; }
bad=0
S=$(strings -a "$B" 2>/dev/null)
for pat in TesterExport RawLogExport; do
  if printf '%s\n' "$S" | grep -q "$pat"; then echo "::error::the build carries $pat"; bad=1; fi
done
[ "$bad" = 0 ] && echo "release build: no tester export"
exit "$bad"
