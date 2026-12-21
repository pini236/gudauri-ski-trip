#!/bin/bash
# encode.sh <frames dir> <out.mp4>: frames + the synthesised sound -> H.264 for TikTok
set -e; cd "$(dirname "$0")"; W=$(mktemp -d); python3 audio.py $W/a.wav >/dev/null
ffmpeg -y -loglevel error -framerate 30 -i "$1/f%04d.jpg" -i $W/a.wav -vf "scale=out_color_matrix=bt709:out_range=tv,format=yuv420p" -c:v libx264 -preset slow -crf 18 -maxrate 24M -bufsize 32M -profile:v high -level 4.2 \
 -colorspace bt709 -color_primaries bt709 -color_trc bt709 -c:a aac -b:a 256k -movflags +faststart -shortest "$2"
