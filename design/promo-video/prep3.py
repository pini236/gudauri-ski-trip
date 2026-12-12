#!/usr/bin/env python3
"""Assets for the recommendation reel (reel.html) from Pini's own files: clips, narration, music.

  python3 design/promo-video/prep3.py --hook a.mp4 --pocket b.mp4 --dusk c.mp4 --narration n.mp3 --music m.mp4

Clips become frame sequences (assets/plates/<name>/%05d.jpg, 30 fps, 1080x1920) listed in assets/plates.js.
The narration and the music become one track, assets/reel-mix.m4a, to pass to render.mjs with --audio.
Nothing here is committed: assets/ is ignored (public repo; the clips, the voice and the music are Pini's).

The narration times in NARR below were measured on the file of 9.12.2026 (pauses by level, checked against a
count of syllable peaks per clause). A new recording needs new times: ffmpeg -af silencedetect=noise=-30dB:d=0.07
"""
import argparse, json, os, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'assets')

# one entry per sentence of SCRIPT in reel.html: t = [start, end], c = [start, end] of every clause (split at , . ? :)
NARR = [
    {'t': [0.22, 4.16], 'c': [[0.22, 2.04], [2.27, 4.16]]},
    {'t': [4.39, 6.96], 'c': [[4.39, 5.11], [5.46, 6.07], [6.18, 6.96]]},
    {'t': [7.39, 16.18], 'c': [[7.39, 9.39], [9.80, 11.65], [11.81, 13.54], [13.84, 16.18]]},
    {'t': [16.75, 21.05], 'c': [[16.75, 18.89], [19.20, 21.05]]},
    {'t': [21.55, 28.93], 'c': [[21.55, 25.30], [25.55, 26.68], [26.98, 28.93]]},
    {'t': [29.27, 35.39], 'c': [[29.27, 30.55], [30.70, 33.23], [33.55, 35.39]]},
    {'t': [35.73, 39.25], 'c': [[35.73, 36.08], [36.34, 37.14], [37.33, 38.26], [38.34, 39.25]]},
]
DUR = 41.9            # the reel: the voice ends at 39.25, the end card holds to here
MUSIC_FROM = 8.75     # the track's two loud entries (16.08 and 48.08) land at 7.33 (the story starts) and 39.33 (the voice ends)


def run(*a):
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', *a], check=True)


def main():
    p = argparse.ArgumentParser()
    for k in ('hook', 'pocket', 'dusk', 'narration', 'music'):
        p.add_argument('--' + k)
    a = p.parse_args()
    plates_js = os.path.join(OUT, 'plates.js')
    plates = {}
    if os.path.exists(plates_js):
        plates = json.loads(open(plates_js).read().split('=', 1)[1].rstrip(';\n'))
    for k in ('hook', 'pocket', 'dusk'):
        src = getattr(a, k)
        if not src:
            continue
        d = os.path.join(OUT, 'plates', k)
        os.makedirs(d, exist_ok=True)
        for f in os.listdir(d):
            os.remove(os.path.join(d, f))
        run('-i', src, '-an', '-vf', 'fps=30,scale=1080:1920:force_original_aspect_ratio=increase:flags=lanczos,crop=1080:1920,unsharp=5:5:0.5',
            '-q:v', '3', os.path.join(d, '%05d.jpg'))
        plates[k] = len(os.listdir(d))
    with open(plates_js, 'w') as fh:
        fh.write('window.PLATES=%s;\n' % json.dumps(plates))
    if a.narration:
        with open(os.path.join(OUT, 'narration.js'), 'w') as fh:
            fh.write('window.NARR=%s;\n' % json.dumps({'n': NARR, 'dur': DUR}))
        voice = 'highpass=f=70,loudnorm=I=-15:TP=-1.5:LRA=9,aresample=44100,apad'
        if a.music:
            # the music sits about 14 dB under the voice and comes up when the voice ends
            g = "if(lt(t,7.33),-11,if(lt(t,21.33),-20,if(lt(t,39.3),-12,-5)))"
            mus = ("atrim=start=%s,asetpts=PTS-STARTPTS,aresample=44100,volume='pow(10,(%s)/20)':eval=frame,"
                   "afade=t=in:d=0.25,afade=t=out:st=%s:d=0.9" % (MUSIC_FROM, g, DUR - 0.9))
            run('-i', a.narration, '-i', a.music, '-filter_complex',
                '[0:a]%s[v];[1:a]%s[m];[v][m]amix=inputs=2:duration=first:normalize=0,alimiter=limit=0.89,atrim=end=%s[o]' % (voice, mus, DUR),
                '-map', '[o]', '-ac', '2', '-c:a', 'aac', '-b:a', '192k', os.path.join(OUT, 'reel-mix.m4a'))
        else:
            run('-i', a.narration, '-af', voice + ',atrim=end=%s' % DUR, '-ac', '2', '-c:a', 'aac', '-b:a', '192k', os.path.join(OUT, 'reel-mix.m4a'))
    print('plates:', plates, '| narration:', bool(a.narration), '| music:', bool(a.music))


if __name__ == '__main__':
    sys.exit(main())
