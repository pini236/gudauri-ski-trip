#!/usr/bin/env python3
"""The narration of cut y (Pini's longer text, the recording of 11.12.2026): its clause times and the mix with the music.

  python3 design/promo-video/prep5.py --narration <file> [--music <file>]
      ->  assets/narration.js gets the key "y" (kept beside the reel's "n"), and assets/y-mix.m4a

The times were measured on that one file: pauses by level (silencedetect at -32 dB after loudness levelling), matched to the
text clause by clause. No speech recogniser is reachable from the cloud and nobody here can listen, so the match is by pause
position and clause length only. A "|" in the cut's text (reel.html, SCRIPT_Y) marks a pause that has no comma.
"""
import argparse, json, os, re, subprocess

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'assets')
DUR = 54.3            # the voice ends at 53.52; the music track (from 5.0 s) ends here too
MUSIC_FROM = 5.0      # the track's loud entry (16.08 s) lands at 11.08 s, as the camera comes out over the mountain
NARR_Y = [
    {'t': [0.09, 4.16], 'c': [[0.09, 2.04], [2.31, 4.16]]},
    {'t': [4.49, 6.79], 'c': [[4.49, 5.11], [5.44, 6.0], [6.25, 6.79]]},
    {'t': [7.46, 17.63], 'c': [[7.46, 9.69], [10.06, 12.54], [12.83, 14.38], [14.92, 17.63]]},
    {'t': [18.0, 22.86], 'c': [[18.0, 20.31], [20.64, 22.86]]},
    {'t': [23.21, 39.25], 'c': [[23.21, 24.76], [25.07, 27.08], [27.44, 28.94], [29.19, 29.75], [30.1, 31.01], [31.18, 31.99],
                                [32.36, 33.47], [33.62, 34.75], [35.08, 36.24], [36.48, 37.6], [38.06, 39.25]]},
    {'t': [39.59, 48.89], 'c': [[39.59, 40.42], [40.83, 42.63], [42.75, 43.79], [43.91, 44.62], [44.92, 46.97], [47.54, 48.89]]},
    {'t': [49.23, 53.52], 'c': [[49.23, 49.53], [49.9, 50.71], [51.23, 52.09], [52.31, 53.52]]},
]

ap = argparse.ArgumentParser()
ap.add_argument('--narration', required=True)
ap.add_argument('--music')
a = ap.parse_args()
js = os.path.join(OUT, 'narration.js')
cur = json.loads(re.sub(r'^window\.NARR=|;\s*$', '', open(js).read())) if os.path.exists(js) else {}
cur.update({'y': NARR_Y, 'dur_y': DUR})
with open(js, 'w') as fh:
    fh.write('window.NARR=%s;\n' % json.dumps(cur))
voice = 'highpass=f=70,loudnorm=I=-15:TP=-1.5:LRA=9,aresample=44100,apad'
out = os.path.join(OUT, 'y-mix.m4a')
if a.music:
    g = "if(lt(t,11.0),-13,if(lt(t,49.1),-20,if(lt(t,53.5),-11,-5)))"     # under the voice, up a little for the last lines, up when it ends
    mus = ("atrim=start=%s,asetpts=PTS-STARTPTS,aresample=44100,volume='pow(10,(%s)/20)':eval=frame,afade=t=in:d=0.25,afade=t=out:st=%s:d=1.0"
           % (MUSIC_FROM, g, DUR - 1.0))
    cmd = ['-i', a.narration, '-i', a.music, '-filter_complex',
           '[0:a]%s[v];[1:a]%s[m];[v][m]amix=inputs=2:duration=first:normalize=0,alimiter=limit=0.89,atrim=end=%s[o]' % (voice, mus, DUR), '-map', '[o]']
else:
    cmd = ['-i', a.narration, '-af', voice + ',atrim=end=%s' % DUR]
subprocess.run(['ffmpeg', '-y', '-loglevel', 'error'] + cmd + ['-ac', '2', '-c:a', 'aac', '-b:a', '192k', out], check=True)
print('narration.js keys:', sorted(cur), '|', out)
