#!/bin/sh
# Same-code evidence for the iOS release gate (architect, 2.12.2026; the twin of the Android rule).
# usage: check-ios-same-code.sh <tested sha> <release sha>
# The full green manual ios.yml run on <tested sha> counts for <release sha> only if nothing but docs/, design/, research/ and
# Markdown files changed between them, and the tree hashes of the inputs the iOS build reads are equal. Prints both commits.
set -u
T="$1"; R="$2"
git cat-file -e "$T^{commit}" 2>/dev/null || { echo "tested commit $T is not in this clone"; exit 2; }
git cat-file -e "$R^{commit}" 2>/dev/null || { echo "release commit $R is not in this clone"; exit 2; }
[ "$T" = "$R" ] && { echo "same commit: tested $T = release $R"; exit 0; }
bad=0
# 1) tree hashes of what the iOS build packs
for p in app/ios tools i18n .github site/data site/img/peak; do
  a=$(git rev-parse -q --verify "$T:$p" 2>/dev/null || echo none); b=$(git rev-parse -q --verify "$R:$p" 2>/dev/null || echo none)
  [ "$a" = "$b" ] || { echo "differs: $p ($a vs $b)"; bad=1; }
done
# 2) any change outside docs/, design/, research/ and Markdown voids the run
OUT=$(git diff --name-only "$T" "$R" | grep -v -E '^(docs|design|research)/' | grep -v -E '\.md$' || true)
if [ -n "$OUT" ]; then echo "changed outside docs/, design/, research/ and Markdown:"; echo "$OUT" | head -20; bad=1; fi
if [ "$bad" = 0 ]; then echo "same code: tested $T, release $R (only docs/design/research/Markdown differ)"; exit 0; fi
exit 1
