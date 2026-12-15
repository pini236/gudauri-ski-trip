#!/bin/sh
# Same-code evidence for the iOS release gate (architect, 2.12.2026; the twin of the Android rule).
# usage: check-ios-same-code.sh <tested sha> <release sha>
# The green push run (ios.yml on main; before 15.12.2026 the full shots=all run) made on <tested sha> counts for <release sha> only if <tested sha> is an ancestor of
# it and every path changed between them is under docs/, design/ or research/, or is a Markdown file. An allow-list of what may
# differ, so a forgotten input cannot slip through. A missing commit counts as no match. Prints both commits and the diff list.
set -u
T="$1"; R="$2"
git cat-file -e "$T^{commit}" 2>/dev/null || { echo "no match: tested commit $T is not in this clone"; exit 2; }
git cat-file -e "$R^{commit}" 2>/dev/null || { echo "no match: release commit $R is not in this clone"; exit 2; }
[ "$T" = "$R" ] && { echo "same commit: tested $T = release $R"; exit 0; }
git merge-base --is-ancestor "$T" "$R" || { echo "no match: $T is not an ancestor of $R"; exit 1; }
CH=$(git diff --name-only "$T" "$R")
echo "changed between tested $T and release $R:"; echo "$CH" | sed 's/^/  /' | head -60
OUT=$(echo "$CH" | grep -v -E '^(docs|design|research)/' | grep -v -E '\.md$' || true)
if [ -n "$OUT" ]; then echo "no match: changed outside docs/, design/, research/ and Markdown:"; echo "$OUT" | sed 's/^/  /' | head -20; exit 1; fi
echo "same code: tested $T, release $R (only docs/design/research/Markdown differ)"
