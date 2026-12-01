#!/usr/bin/env python3
"""The runs button's packaged thumbs (design/handoff/2026-11-27-redesign-run-button-v4, architect-approved 27.11.2026).

Cuts the button's window out of each of the seven hero pictures the same way `RunsCrop.rect` does (crop 264 x 96 points on
the peak, centre (128, 172) with the end on the left, (262, 176) with the end on the right, on a 390 point wide view),
and writes it at 264 x 96 pixels (twice the 132 x 48 window) as WebP into tools/assets/runs-thumbs/.
`tools/build-ios-data.py` copies the result into the app; the numbers are the ones in tools/fixtures/runs-crop.json.

    python3 tools/build-runs-thumbs.py
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
HERO = ROOT / "app/android/app/src/main/assets/redesign/img"
OUT = ROOT / "tools/assets/runs-thumbs"
VIEW_W = 390.0
W, H = 264.0, 96.0
QUALITY = 80


def rnd(x):
    import math
    return int(math.floor(x + 0.5))


def rect(full_w, full_h, end_on_left):
    k = full_w / VIEW_W
    rw = min(max(rnd(W * k), 1), full_w)
    rh = min(max(rnd(H * k), 1), full_h)
    cx = (128 if end_on_left else 262) * k
    cy = (172 if end_on_left else 176) * k
    x = min(max(rnd(cx - rw / 2), 0), full_w - rw)
    y = min(max(rnd(cy - rh / 2), 0), full_h - rh)
    return x, y, rw, rh


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    total = 0
    for f in sorted(HERO.glob("hero-*.webp")):
        light = f.stem[len("hero-"):]
        im = Image.open(f).convert("RGB")
        for left in (True, False):
            x, y, w, h = rect(im.width, im.height, left)
            t = im.crop((x, y, x + w, y + h)).resize((264, 96), Image.LANCZOS)
            name = OUT / f"runs-{light}-{'l' if left else 'r'}.webp"
            t.save(name, "WEBP", quality=QUALITY, method=6)
            total += name.stat().st_size
    print(f"{len(list(OUT.glob('*.webp')))} thumbs, {total} bytes")


if __name__ == "__main__":
    main()
