"""python shoot.py OUT FRAMES [SPP] [SCALE]   FRAMES: 1,2,3 or a-b/step or all. Resumable."""
import sys, os, time
import numpy as np
from world import World
out, fr = sys.argv[1], sys.argv[2]
spp = int(sys.argv[3]) if len(sys.argv) > 3 else 40
sc = float(sys.argv[4]) if len(sys.argv) > 4 else 1.
os.makedirs(out, exist_ok=True)
if fr == 'all': ids = [i for st in (0, 4, 2, 6, 1, 3, 5, 7) for i in range(st, 480, 8)]
elif '-' in fr:
    a, st = (fr.split('/') + ['1'])[:2]; a, b = map(int, a.split('-')); ids = list(range(a, b + 1, int(st)))
else: ids = [int(v) for v in fr.split(',')]
todo = [i for i in ids if not os.path.exists(f'{out}/f{i:04d}.exr')]
if todo:
    t = time.time(); W = World(spp, int(1080 * sc), int(1920 * sc)); print('@@ built %.0fs' % (time.time() - t), flush=True); t = time.time()
    for n, i in enumerate(todo):
        if os.path.exists(f'{out}/f{i:04d}.exr'): continue
        W.shoot(i, f'{out}/f{i:04d}.exr'); print(f'@@ {i} {n + 1}/{len(todo)} avg {(time.time() - t) / (n + 1):.1f}s', flush=True)
