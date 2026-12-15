#!/bin/sh
# Mix Pini's track (never stored in the repo: licence unknown) under a 24 s share video.
# Usage: add-sound.sh <track.m4a> <video.mp4> <out.mp4>
# The track is about 75 BPM, a bar is 3.2 s with its first beat at 0.64 s; 25.6 s (8 bars) are cut from
# there and sped up by 3.2/3.0 so one bar equals one 3 s card (80 BPM). Fade in 0.15 s, fade out 1.6 s,
# gain +1.1 dB to about -14 LUFS, peak limit -1.5 dBFS (level=0: no auto level).
set -e
ffmpeg -v error -y -ss 0.64 -t 25.6 -i "$1" \
  -af "atempo=1.0666667,volume=1.1dB,afade=t=in:st=0:d=0.15,afade=t=out:st=22.4:d=1.6,alimiter=limit=0.84:level=0" \
  -t 24 /tmp/share-seg24.wav
ffmpeg -v error -y -i "$2" -i /tmp/share-seg24.wav -map 0:v -map 1:a -c:v copy -c:a aac -b:a 192k -shortest -movflags +faststart "$3"
