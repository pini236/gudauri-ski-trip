#!/bin/bash
# Collects the findings of one audited screenshot (app/ios/Gudi/App/QAAudit.swift) into a11y.txt of the shots folder.
# usage: a11y-collect.sh <udid> <shots dir>   (run after the shot; the app was launched with -qaAudit <name>)
# Report only, like Android's a11y.py: always exits 0.
UDID="$1"; OUT="$2"
C=$(xcrun simctl get_app_container "$UDID" io.github.pini236.skiapp data 2>/dev/null) || exit 0
F="$C/Documents/a11y.txt"
[ -s "$F" ] && cat "$F" >> "$OUT/a11y.txt" && rm -f "$F"
exit 0
