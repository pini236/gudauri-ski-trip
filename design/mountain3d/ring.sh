#!/bin/bash
# ring.sh name t h1 h2 ...   one hour, many headings, at single density
cd "$(dirname "$0")"; n=$1; t=$2; shift 2; q=(); for h in "$@"; do q+=("t=$t&head=$h"); done; ./r.sh out/$n.jpg 1 "${q[@]}"
