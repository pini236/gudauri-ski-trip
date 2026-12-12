#!/usr/bin/env python3
"""Promo video, the direct ad and the recommendation cut: assets for ad.html and the screens pack for Pini's tool.

  python3 design/promo-video/prep2.py <ios-store-shots dir> <dir with stage-*.png>

Writes design/promo-video/assets/ (not committed): the real screens at full size, the clean mountain picture aligned to
the screens (the app's own render, status bar strip replaced by mirrored sky), label patches, and pack/ (screens pack).
"""
import os, shutil, sys
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'assets'); PACK = os.path.join(OUT, 'pack')
W, H = 1320, 2868
SCREENS = ['13-shellrun', '15-shellweather', '12-record', '10-menu', '08-games', '16-yaniv-table', '17-yaniv-reveal', '09-night']
# peak and village names drawn by the app on the picture (1320x2868): kept as real pixels above any animated plate
LABELS = [(250, 610, 420, 735), (1100, 570, 1290, 690), (1110, 1035, 1280, 1155), (430, 2290, 690, 2350)]
# UI of screen 13 that sits on the picture: status bar, the pill row, the run card with its neighbours and page dots
UI13 = [(0, 0, W, 190), (20, 190, W - 20, 380), (0, 1300, W, 2720)]

def picture(stage, hour):
    im = Image.open(os.path.join(stage, 'stage-%s.png' % hour)).convert('RGB').resize((W, H), Image.LANCZOS)
    im.paste(im.crop((0, 190, W, 380)).transpose(Image.FLIP_TOP_BOTTOM), (0, 0))   # no clock or island in the picture
    return im

def mask(rects):
    m = Image.new('L', (W, H), 255); d = ImageDraw.Draw(m)
    for r in rects: d.rectangle(r, fill=0)
    return m

def main(shots, stage):
    os.makedirs(PACK, exist_ok=True)
    for n in SCREENS:
        shutil.copy(os.path.join(shots, '1320x2868', n + '-he.png'), os.path.join(OUT, 'scr-%s.png' % n))
    for hour in ('morning', 'night'):
        pic = picture(stage, hour)
        pic.save(os.path.join(OUT, 'base-%s.png' % hour))
        lab = pic.convert('RGBA'); lab.putalpha(mask(LABELS).point(lambda v: 255 - v).filter(ImageFilter.GaussianBlur(3)))
        lab.save(os.path.join(OUT, 'labels-%s.png' % hour))
    ui = Image.open(os.path.join(OUT, 'scr-13-shellrun.png')).convert('RGBA')   # the real UI of screen 13 alone, for use over a plate
    ui.putalpha(mask(UI13 + LABELS).point(lambda v: 255 - v)); ui.save(os.path.join(OUT, 'ui-13-shellrun.png'))
    pic = Image.open(os.path.join(OUT, 'base-morning.png'))
    white = Image.new('RGB', pic.size, (244, 247, 250))
    Image.blend(pic.filter(ImageFilter.GaussianBlur(70)), white, .68).resize((1296, 2816)).save(os.path.join(OUT, 'bgl.jpg'), quality=88)
    icon = os.path.join(HERE, '..', '..', 'app', 'ios', 'Gudi', 'Assets.xcassets', 'AppIcon.appiconset', 'icon-1024.png')
    Image.open(icon).convert('RGB').resize((512, 512), Image.LANCZOS).save(os.path.join(OUT, 'icon.png'))
    if not os.path.exists(os.path.join(OUT, 'plates.js')):
        open(os.path.join(OUT, 'plates.js'), 'w').write('window.PLATES={};\n')
    # ---- the screens pack ----
    P = {'MOUNTAIN': open(os.path.join(HERE, 'pack-prompts', 'mountain.txt')).read(), 'NIGHT': open(os.path.join(HERE, 'pack-prompts', 'night.txt')).read()}
    for name, hour, full, rects, prompt in (('A1-mountain-day', 'morning', '13-shellrun', UI13 + LABELS, 'MOUNTAIN'),
                                            ('A2-mountain-night', 'night', None, LABELS, 'NIGHT')):
        d = os.path.join(PACK, name); os.makedirs(d, exist_ok=True)
        shutil.copy(os.path.join(OUT, 'base-%s.png' % hour), os.path.join(d, 'picture-only.png'))
        mask(rects).save(os.path.join(d, 'mask.png'))
        mask(LABELS).save(os.path.join(d, 'mask-fullbleed.png'))
        if full: shutil.copy(os.path.join(OUT, 'scr-%s.png' % full), os.path.join(d, 'full.png'))
        open(os.path.join(d, 'plate-prompt.txt'), 'w').write(P[prompt])
    d = os.path.join(PACK, 'screens'); os.makedirs(d, exist_ok=True)
    for n in SCREENS: shutil.copy(os.path.join(OUT, 'scr-%s.png' % n), os.path.join(d, n + '-he.png'))
    print('ok', sorted(os.listdir(PACK)))

if __name__ == '__main__':
    if len(sys.argv) < 3: sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2])
