#!/usr/bin/env python3
"""Promo video: the plates for Pini's image-to-video tool (not committed).

  python3 design/promo-video/pack.py <ios-store-shots dir> <dir with stage-*.png> <out dir>

Per picture: <key>-full.png (the real screen), <key>-picture-only.png (the clean 9:16 region of the app's own
render that the video shows full bleed: the file to animate), <key>-mask.png (white where the picture shows on
the real screen, black under UI) and <key>-plate-prompt.txt. The camera must stay locked; the zoom is ours.
"""
import os, sys
import numpy as np
from PIL import Image, ImageFilter

BOX = (44, 186, 1162, 2173)   # of the 1206x2622 render: what the `world` scene shows at its widest
LOCK = ('Animate this image as a cinemagraph. The camera is completely locked: no zoom, no pan, no rotation, '
        'no change of perspective. ')
END = (' Do not add text, dots, labels, trails or any new objects, and do not redraw or move the coloured lines. '
       '5 seconds, vertical 9:16, same framing as the input image, highest quality, a seamless loop if possible.\n')
PLATES = [
    ('A1-mountain-day', '13-shellrun', 'stage-morning',
     'Keep every ridge, painted run line (blue, red, black, green), lift line, station marker, text label and shadow '
     'exactly where it is and exactly as it looks. Add only gentle ambient motion: a few thin clouds drifting slowly '
     'across the sky, a light drift of snowflakes in the air, soft shifting sunlight and slow cloud shadows moving over '
     'the snow, and three to five very small skiers carving slowly down the open white slopes.'),
    ('A2-mountain-night', '09-night', 'stage-night',
     'Keep every ridge, run line, lift line, text label and light exactly where it is and exactly as it looks. Add only '
     'gentle ambient motion: soft falling snow, a faint twinkle of the stars and of the small lights in the village, '
     'a slow drift of thin haze over the ridges.'),
]

def main(shots, stage, out):
    os.makedirs(out, exist_ok=True)
    for key, shot, st, body in PLATES:
        full = Image.open(os.path.join(shots, '1320x2868', shot + '-he.png')).convert('RGB')
        pic = Image.open(os.path.join(stage, st + '.png')).convert('RGB')
        full.save(os.path.join(out, key + '-full.png'), optimize=True)
        pic.crop(BOX).save(os.path.join(out, key + '-picture-only.png'), optimize=True)
        diff = np.abs(np.asarray(full).astype(int) - np.asarray(pic.resize(full.size, Image.LANCZOS)).astype(int)).mean(axis=2)
        mask = Image.fromarray(((diff < 14) * 255).astype('uint8')).filter(ImageFilter.MedianFilter(9)).filter(ImageFilter.MinFilter(9))
        mask.save(os.path.join(out, key + '-mask.png'), optimize=True)
        with open(os.path.join(out, key + '-plate-prompt.txt'), 'w') as fh:
            fh.write(LOCK + body + END)
        m = np.asarray(mask) > 0
        print('%s: picture is %.0f%% of the screen, mean difference to the clean render there %.1f' % (key, m.mean() * 100, diff[m].mean()))

if __name__ == '__main__':
    if len(sys.argv) < 4:
        sys.exit(__doc__)
    main(*sys.argv[1:4])
