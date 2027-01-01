#!/bin/bash
# r.sh sheet.jpg dpr "t=..&head=.." ...   renders in two processes and lays the pictures side by side
cd "$(dirname "$0")"; out=$1; d=$2; shift 2; A=(); B=(); L=(); i=0; n=$(basename "$out" .jpg)
for q in "$@"; do f="out/_$n$i.png"; rm -f "$f"; L+=("$f"); if [ $((i%2)) = 0 ]; then A+=("$f|$q"); else B+=("$f|$q"); fi; i=$((i+1)); done
(timeout 280 node shot.js "${A[@]}" --dpr=$d $EXTRA 2>&1 | grep -v Driver | grep -v ready | grep -v '"err":0' | cut -c1-300 | head -12) &
[ ${#B[@]} -gt 0 ] && (timeout 280 node shot.js "${B[@]}" --dpr=$d $EXTRA 2>&1 | grep -v Driver | grep -v ready | grep -v '"err":0' | cut -c1-300 | head -12) &
wait; ./venv/bin/python strip.py "$out" "${L[@]}"
