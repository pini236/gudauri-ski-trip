#!/bin/bash
# Renders a cut in several ranges at once and joins them: every frame is computed from its own time, so the picture is the same as one long run.
#   ./render-par.sh <cut> <seconds> <parts> <blur> [audio file]      (GLANG=en|ru|ka in the environment: the day cut in that language)
# Parts are near lossless (crf 8); the one final encode has the same settings as render.mjs.
set -e
cd "$(dirname "$0")"; export PW_CHROME=${PW_CHROME:-/opt/pw-browsers/chromium}
SUF=${GLANG:+-$GLANG}; V=$1; DUR=$2; N=$3; BLUR=$4; AUD=$5; FPS=30
F=$(python3 -c "print(round($DUR*$FPS))"); pids=()
for k in $(seq 0 $((N-1))); do
  A=$(python3 -c "print(round($F*$k/$N)/$FPS)"); B=$(python3 -c "print(round($F*($k+1)/$N)/$FPS)")
  node render.mjs $V --blur $BLUR --range $A,$B --part $k > out/log-$V$SUF-part$k.txt 2>&1 & pids+=($!)
done
for p in "${pids[@]}"; do wait $p; done
IN=(); FC=""; for k in $(seq 0 $((N-1))); do IN+=(-i out/gudi-promo-$V$SUF-part$k.mp4); FC+="[$k:v]"; done
CAP=$(python3 -c "print(min(6000,int(12e6*8/$DUR/1000*0.93)-140))")
if [ -n "$AUD" ]; then SND=(-i "$AUD"); AB=128k; else SND=(-f lavfi -i anullsrc=r=44100:cl=stereo); AB=32k; fi
ffmpeg -y -loglevel error "${IN[@]}" "${SND[@]}" -filter_complex "${FC}concat=n=$N:v=1:a=0[v]" -map "[v]" -map $N:a -t $DUR \
  -c:v libx264 -profile:v high -level 4.1 -pix_fmt yuv420p -preset slow -crf 18 -maxrate ${CAP}k -bufsize $((CAP*2))k -g 60 \
  -color_primaries bt709 -color_trc bt709 -colorspace bt709 -c:a aac -b:a $AB -movflags +faststart out/gudi-promo-$V$SUF.mp4
ffprobe -v error -show_entries format=duration,size -of csv=p=0 out/gudi-promo-$V$SUF.mp4
