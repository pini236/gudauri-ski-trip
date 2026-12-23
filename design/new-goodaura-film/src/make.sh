#!/bin/bash
# Whole film from nothing. The render resumes: finished frames are skipped, so run it again after a stop.
set -e; cd "$(dirname "$0")"; export GOODAURA_WORK=${GOODAURA_WORK:-$HOME/goodaura-film}; W=$GOODAURA_WORK
[ -f $W/geo/dem20.npy ] || python fetch.py
[ -f $W/geo/h10.npy ] || python geo.py
[ -f $W/build/H.npy ] || python bake.py
[ -f $W/build/ride.npz ] || python ride.py
[ -f $W/build/sky.npy ] || python sky.py
[ -f $W/audio.wav ] || python sound.py
python scene.py $W/final 0-720 1920 1080 6 2 final & a=$!
python scene.py $W/final 720-1440 1920 1080 6 2 final & b=$!
wait $a; wait $b
ffmpeg -y -framerate 30 -i $W/final/p%04d.png -i $W/audio.wav -af volume=-5dB,alimiter=limit=.8 -vf "scale=out_color_matrix=bt709:out_range=tv,format=yuv420p" \
  -c:v libx264 -preset slow -crf 16 -colorspace bt709 -color_primaries bt709 -color_trc bt709 -c:a aac -b:a 192k -movflags +faststart -shortest $W/new-goodaura.mp4
