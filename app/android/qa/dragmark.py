#!/usr/bin/env python3
"""L-6 fix 2: the gap between the live mountain (GL) and the marks over it, read off raw screen shots taken while a
real finger drags the map. The renderer draws a 20 px magenta square at a model point (QaDragMark) in its own frame;
the food screen draws a 20 px cyan square at the same point, 30 px to its right, placed as a pin is placed. For each
shot: the centroid of each square's exact pixels, and the gap (cyan - magenta - (30, 0)) in px.

usage: dragmark.py <dir with *.raw from `adb exec-out screencap`>   prints one line per shot and a summary line
"""
import math, os, struct, sys

MAG = b"\xff\x00\xff\xff"; CYA = b"\x00\xff\xff\xff"

def centroid(buf, off, w, pat):
    sx = sy = n = 0; i = buf.find(pat, off)
    while i >= 0:
        if (i - off) % 4 == 0:
            p = (i - off) // 4; sx += p % w; sy += p // w; n += 1
            i = buf.find(pat, i + 4)
        else:
            i = buf.find(pat, i + 1)
    return (sx / n, sy / n, n) if n >= 50 else None

def main(d):
    rows = []
    for f in sorted(os.listdir(d)):
        if not f.endswith(".raw"): continue
        b = open(os.path.join(d, f), "rb").read()
        w, h = struct.unpack_from("<II", b, 0); off = len(b) - w * h * 4
        g = centroid(b, off, w, MAG); u = centroid(b, off, w, CYA)
        if not g or not u:
            print(f"{f[:-4]}: square missing (gl {'yes' if g else 'no'}, marks {'yes' if u else 'no'})"); continue
        dx = u[0] - g[0] - 30; dy = u[1] - g[1]; gap = math.hypot(dx, dy)
        rows.append((f[:-4], gap))
        print(f"{f[:-4]}: gl {g[0]:.1f},{g[1]:.1f} marks {u[0] - 30:.1f},{u[1]:.1f} gap {dx:+.1f},{dy:+.1f} = {gap:.1f} px")
    mv = [g for n, g in rows if n.startswith("move")]; rs = [g for n, g in rows if n.startswith("rest")]
    print("dragmark max moving %s px (%d shots), max at rest %s px (%d shots)" % (
        "%.1f" % max(mv) if mv else "none", len(mv), "%.1f" % max(rs) if rs else "none", len(rs)))

if __name__ == "__main__":
    main(sys.argv[1])
