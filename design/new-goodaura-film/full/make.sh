#!/bin/bash
# The unbroken ride (2:12). Needs the working files made by ../make.sh. About nine hours on four cores; finished frames are skipped.
set -e; D="$(cd "$(dirname "$0")" && pwd)"; export FILM_WORK="${FILM_WORK:-$HOME/new-goodaura-work}"; PY="${PY:-python3}"; mkdir -p "$FILM_WORK/full/fin"; cd "$FILM_WORK/full"
for k in ${1:-$(seq 0 18)}; do $PY "$D/full.py" $k all 1280 8 fin > fin.$k.log 2>&1; done
$PY "$D/../grade.py" fin fin/png; $PY "$D/sound_full.py"; $PY "$D/join_full.py"
