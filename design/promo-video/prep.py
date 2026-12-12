#!/usr/bin/env python3
"""Promo video: build the local assets (not committed) from the real app renders.

  python3 design/promo-video/prep.py <ios-store-shots dir> <ios-screenshots dir>

<ios-store-shots dir>  the unzipped artifact of ios-store-shots.yml run 48198718428 (holds 1320x2868/*-he.png)
<ios-screenshots dir>  the stage-*.png files of ios.yml run 46879840659 (the app's painted mountain, seven hours)
Optional plates from Pini's generator: put P1..P7 video files (and S1, S2 stills) in design/promo-video/plates/.
"""
import glob, json, os, subprocess, sys
from PIL import Image, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'assets')
os.makedirs(OUT, exist_ok=True)
SHOTS = ['13-shellrun', '02-today', '15-shellweather', '10-menu', '11-skipass', '12-record',
         '09-night', '08-games', '16-yaniv-table', '17-yaniv-reveal']   # the brief's list; never 14-shelllifts
STAGES = ['dawn', 'morning', 'noon', 'after', 'sunset', 'blue', 'night']

def main(shots, stage):
    for n in SHOTS:
        im = Image.open(os.path.join(shots, '1320x2868', n + '-he.png')).convert('RGB')
        im.resize((990, 2151), Image.LANCZOS).save(os.path.join(OUT, 's-%s.jpg' % n), quality=92)
    ink = Image.new('RGB', (1296, 2657), (13, 24, 48))
    for n in STAGES:
        im = Image.open(os.path.join(stage, 'stage-%s.png' % n)).convert('RGB')
        im = im.crop((0, 150, 1206, 2622)).resize((1296, 2657), Image.LANCZOS)   # the status bar is cut off
        im.save(os.path.join(OUT, 'bg-%s.jpg' % n), quality=90)
        Image.blend(im.filter(ImageFilter.GaussianBlur(20)), ink, .34).save(os.path.join(OUT, 'bgb-%s.jpg' % n), quality=86)
    icon = os.path.join(HERE, '..', '..', 'app', 'ios', 'Gudi', 'Assets.xcassets', 'AppIcon.appiconset', 'icon-1024.png')
    Image.open(icon).convert('RGB').resize((512, 512), Image.LANCZOS).save(os.path.join(OUT, 'icon.png'))
    plates = {}
    for f in sorted(glob.glob(os.path.join(HERE, 'plates', '[PS][0-9]*.*'))):
        key = os.path.basename(f)[:2]
        d = os.path.join(OUT, 'plates', key)
        os.makedirs(d, exist_ok=True)
        vf = 'scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920'
        if key[0] == 'P':
            subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', f, '-vf', vf + ',fps=30', '-q:v', '3',
                            os.path.join(d, '%05d.jpg')], check=True)
        else:
            subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', f, '-vf', vf, '-q:v', '2',
                            os.path.join(d, '00001.jpg')], check=True)
        plates[key] = len(os.listdir(d))
    with open(os.path.join(OUT, 'plates.js'), 'w') as fh:
        fh.write('window.PLATES=%s;\n' % json.dumps(plates))
    print('assets ready:', len(os.listdir(OUT)), 'files; plates:', plates or 'none')

if __name__ == '__main__':
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2])
