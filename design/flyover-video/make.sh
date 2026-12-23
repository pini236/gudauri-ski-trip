#!/bin/bash
# make.sh NAME SCALE SPP    the whole take, by the skill's order. Motion check: make.sh motion 0.25 8    Final: UP=1080 make.sh final 0.66667 16 (rendered at 720, delivered at 1080), or make.sh final 1 24. Resumable.
set -e; cd "$(dirname "$0")"; PY=${PY:-python3}; export GDATA=${GDATA:-$PWD/data}; O=${OUT:-$PWD/out}/$1; mkdir -p "$O/exr" "$O/png"; T0=$SECONDS
$PY shoot.py "$O/exr" all "$3" "$2" 2>&1 | { grep --line-buffered -E "@@|Error" || true; } >> "$O/log.txt"
$PY grade.py "$O/exr" "$O/png" all
$PY sound.py "$O/audio.wav"
ffmpeg -v error -y -framerate 24 -i "$O/png/p%04d.png" -i "$O/audio.wav" -vf "scale=trunc(iw/2)*2:trunc(ih/2)*2:out_color_matrix=bt709:out_range=tv,format=yuv420p,setsar=1" -c:v libx264 -preset slow -crf 16 -profile:v high -colorspace bt709 -color_primaries bt709 -color_trc bt709 -c:a aac -b:a 256k -movflags +faststart -t 20 "$O/film_$1.mp4"
$PY scan.py "$O"; ffprobe -v error -count_frames -show_entries stream=codec_type,nb_read_frames,width,height,duration -of compact "$O/film_$1.mp4"; echo "TOTAL $((SECONDS-T0))s"
