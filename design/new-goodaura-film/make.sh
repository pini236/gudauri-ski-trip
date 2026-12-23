#!/bin/bash
# The whole film from nothing: elevation tiles, sky, snow relief, eight shots, grade, sound, mp4. About three hours on four cores.
set -e; cd "$(dirname "$0")"; export FILM_WORK="${FILM_WORK:-$HOME/new-goodaura-work}"; PY="${PY:-python3}"; W="$FILM_WORK/w"; mkdir -p "$W/fin"
[ -f "$FILM_WORK/dem/far.npz" ] || $PY get_dem.py
[ -f "$W/skyfix.npy" ] || { $PY sky.py; $PY flute.py; $PY wild.py; $PY cloudfix.py; }
for k in ${1:-1 2 3 4 5 6 7 8}; do $PY film.py $k all 1280 8 "$W/fin" > "$W/fin.$k.log" 2>&1; done     # resumable: finished frames are skipped
$PY grade.py "$W/fin" "$W/fin/png"; $PY sound.py; cd "$W"; mv -f "$OLDPWD/film.wav" . 2>/dev/null || true
for f in fin/png/s[1-8]_*.png; do echo "file '$f'"; echo "duration 0.04"; done > list.txt
C="-colorspace bt709 -color_primaries bt709 -color_trc bt709 -color_range tv"
ffmpeg -v error -y -r 25 -f concat -safe 0 -i list.txt -i film.wav -vf "scale=in_range=pc:out_range=tv:out_color_matrix=bt709,format=yuv420p" -r 25 -c:v libx264 -profile:v high -preset slow -crf 17 $C -c:a aac -b:a 192k -shortest -movflags +faststart new-goodaura.mp4
echo "$W/new-goodaura.mp4"
