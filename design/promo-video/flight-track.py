#!/usr/bin/env python3
"""Caption stability of the season flight: no held caption may move.

  python3 design/promo-video/flight-track.py he     (needs out/flight-text-<L>.mp4 and out/gudi-new-season-flight-<L>.mp4)

For every beat, inside its hold window (after the entry and the count, before the exit fade):
  text video  : the bounding box of the caption pixels must be the same in every frame;
  final video : the caption is tracked against the first held frame (masked block match, +-3 px, parabola fit),
                the largest shift found is printed in pixels.
"""
import subprocess, sys, numpy as np
L = sys.argv[1] if len(sys.argv) > 1 else 'he'
OUT = __file__.rsplit('/', 1)[0] + '/out/'
FPS, Y0, Y1 = 30, 190, 1250
BEATS = [('cover', 0, 3, 0), ('tatra', 3, 7, 1), ('lifts', 7, 10, 0), ('night', 10, 13.5, 0), ('snow', 13.5, 17, 1), ('kobi', 17, 20.5, 1), ('cams', 20.5, 23.5, 0), ('end', 23.5, 26, 0)]
def frames(path):
    p = subprocess.run(['ffmpeg', '-loglevel', 'error', '-i', path, '-vf', f'crop=1080:{Y1-Y0}:0:{Y0},format=gray', '-f', 'rawvideo', '-'], capture_output=True, check=True)
    return np.frombuffer(p.stdout, np.uint8).reshape(-1, Y1 - Y0, 1080)
T, V = frames(OUT + f'flight-text-{L}.mp4'), frames(OUT + f'gudi-new-season-flight-{L}.mp4')
worst = 0
for name, t0, t1, num in BEATS:
    a = 0 if name == 'cover' else int(round((t0 + (1.5 if num else 1.25)) * FPS)); b = len(T) if name == 'end' else int(round((t1 - .25) * FPS))
    ya, yb = (0, 640) if name not in ('end',) else (290, 1060)          # the caption rows (tiles and their moving pictures are left out)
    boxes = set()
    for f in range(a, b):
        m = T[f, ya:yb] > 96; ys, xs = np.where(m); boxes.add((int(xs.min()), int(xs.max()), int(ys.min()), int(ys.max())))
    xs0 = [bx[0] for bx in boxes]; spread = max(max(bx[i] for bx in boxes) - min(bx[i] for bx in boxes) for i in range(4))
    mask = T[a, ya:yb] > 96; ref = V[a, ya:yb].astype(np.float32); R = 3; mx = 0.0
    core = mask[R:-R, R:-R]
    for f in range(a + 1, b):
        cur = V[f, ya:yb].astype(np.float32); sad = np.zeros((2 * R + 1, 2 * R + 1))
        for dy in range(-R, R + 1):
            for dx in range(-R, R + 1):
                sh = cur[R + dy:cur.shape[0] - R + dy, R + dx:cur.shape[1] - R + dx]; sad[dy + R, dx + R] = np.abs(sh - ref[R:-R, R:-R])[core].mean()
        iy, ix = np.unravel_index(sad.argmin(), sad.shape)
        def sub(v, i):
            if i == 0 or i == len(v) - 1: return float(i - R)
            d = v[i - 1] - 2 * v[i] + v[i + 1]; return i - R + (0 if d == 0 else .5 * (v[i - 1] - v[i + 1]) / d)
        mx = max(mx, abs(sub(sad[iy], ix)), abs(sub(sad[:, ix], iy)))
    worst = max(worst, mx, spread)
    print(f'{name:6s} held frames {a}-{b - 1}: text bbox spread {spread} px, final tracked shift max {mx:.2f} px')
print('worst', round(worst, 2), 'px')
