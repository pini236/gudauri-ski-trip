"""Android's launcher layers (adaptive: 108 with a safe circle of 66) and the splash's moving vector, from art.ICON.
Run: python3 android_icon.py <app/android/app/src/main/res>"""
import sys, io, math, cairosvg, numpy as np
from PIL import Image
import render
from art import P, O, icon
res = sys.argv[1]; PX = 432
# the icon's 200 box is the visible 72 of 108, so a layer's box runs from -50 to 250
def layer(cells, wire=3.9):
    old = cairosvg.svg2png
    def shifted(bytestring, **k): return old(bytestring=bytestring.replace(b'viewBox="0 0 300 300"', b'viewBox="-50 -50 300 300"'), **k)
    cairosvg.svg2png = shifted
    try: F, w, a = render.raster(cells, PX, wire, box=300)
    finally: cairosvg.svg2png = old
    return render.shade(F, w, a, PX, wire, box=300, dome=0.)
cx, cy, n = 100, 82, 7
bg = [P('M-60,-60 H260 V260 H-60 Z', 'petrol')]
for i in range(n):
    a0 = math.pi*(1+(2*i+.5)/(2*n)); a1 = math.pi*(1+(2*i+1.5)/(2*n))
    bg.append(P(f'M{cx},{cy} L{cx+340*math.cos(a0):.1f},{cy+340*math.sin(a0):.1f} L{cx+340*math.cos(a1):.1f},{cy+340*math.sin(a1):.1f} Z', 'turq'))
layer(bg + [O(cx, cy, 47, 'saff')]).convert('RGB').save(f'{res}/drawable-nodpi/ic_launcher_bg.webp', quality=88, method=6)
D = 8 # the peak a little lower than in the store's icon, inside the safe circle
PEAK, SHADE, RUN = [c[1] for c in icon()[-3:]]
fg = [P('M-60,200 L34,118 L70,160 L70,262 L-60,262 Z', 'lapis'), P('M260,196 L168,112 L130,160 L130,262 L260,262 Z', 'lapis'),
      P(f'M-18,262 L100,{44+D} L218,262 Z', 'snow'),
      P(f'M-18,262 L100,{44+D} L92,100 L72,120 L82,144 L56,172 L62,196 L30,262 Z', 'sky'),
      P('M100,52 L108,68 Q100,88 110,102 Q126,124 100,144 Q76,162 96,188 Q112,210 100,262 L160,262 Q166,200 134,182 Q116,170 132,154 Q146,134 124,108 Q115,98 118,87 L108,68 Z', 'pom')]
layer(fg).save(f'{res}/drawable-nodpi/ic_launcher_fg.webp', quality=90, method=6)
# themed icons: one ink, the run left open
run = fg[-1][1]
def ink(body):
    v = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="-50 -50 300 300" width="{PX}" height="{PX}">{body}</svg>'
    return np.asarray(Image.open(io.BytesIO(cairosvg.svg2png(bytestring=v.encode()))).convert('RGBA'), np.float32)[..., 3]/255
sun = ink(f'<circle cx="{cx}" cy="{cy}" r="42"/>')*(1-ink('<path d="M-30,275 L100,36 L230,275 Z"/>'))
peak = ink('<path d="M32,184 L100,56 L168,184 Z" stroke="#000" stroke-width="6" stroke-linejoin="round"/>')*(1-ink(f'<path d="{run}" stroke="#000" stroke-width="3"/>'))
al = np.clip(sun+peak, 0, 1); white = np.full((PX, PX, 3), 255.)
Image.fromarray(np.dstack([white, al*255]).round().astype(np.uint8), 'RGBA').save(f'{res}/drawable-nodpi/ic_launcher_mono.webp', lossless=True)
# the splash: the same cells as a vector, flat enamel and wire. The sun comes up behind the peak and the run draws itself down.
W = '#FFD9E5E4'
def path(d, fill, name=None): return f'<path{f" android:name={chr(34)}{name}{chr(34)}" if name else ""} android:pathData="{d}" android:fillColor="{fill}" android:strokeColor="{W}" android:strokeWidth="3.6" android:strokeLineJoin="round" />'
cells = icon(); rays = ''.join(path(d, '#FF12A79C') for _, d, c in cells[1:8])
sun = path('M50,74 a50,50 0 1,0 100,0 a50,50 0 1,0 -100,0 Z', '#FFFFC02E'); near = ''.join(path(d, c.replace('#', '#FF')) for _, d, c in cells[9:13])
ring = 'M2,100 a98,98 0 1,0 196,0 a98,98 0 1,0 -196,0 Z'
CLIP = 'M-10,40 L210,40 L210,%d L-10,%d Z'
def anim(name, prop, a, b, at, ms, typ='floatType'): return f'''
    <target android:name="{name}"><aapt:attr name="android:animation">
        <objectAnimator android:propertyName="{prop}" android:valueType="{typ}" android:valueFrom="{a}" android:valueTo="{b}" android:startOffset="{at}" android:duration="{ms}" android:interpolator="@android:interpolator/decelerate_cubic" />
    </aapt:attr></target>'''
open(f'{res}/drawable/splash_pin.xml', 'w').write(f'''<?xml version="1.0" encoding="utf-8"?>
<!-- Made by design/enamel/tools/android_icon.py: the splash's pin. The sun rises behind the peak, then the run draws itself down. -->
<animated-vector xmlns:android="http://schemas.android.com/apk/res/android" xmlns:aapt="http://schemas.android.com/aapt">
    <aapt:attr name="android:drawable">
        <vector android:width="288dp" android:height="288dp" android:viewportWidth="288" android:viewportHeight="288">
            <group android:translateX="50" android:translateY="50" android:scaleX=".94" android:scaleY=".94">
                <group>
                    <clip-path android:pathData="{ring}" />
                    <path android:pathData="{ring}" android:fillColor="#FF0B3F48" />
                    <group android:name="rays" android:pivotX="100" android:pivotY="74">{rays}</group>
                    <group android:name="sun">{sun}</group>
                    {near}
                    <group>
                        <clip-path android:name="down" android:pathData="{CLIP % (214, 214)}" />
                        {path(cells[13][1] if len(cells) > 13 else RUN, '#FFB0183F')}
                    </group>
                </group>
                <path android:pathData="{ring}" android:strokeColor="{W}" android:strokeWidth="4.5" />
            </group>
        </vector>
    </aapt:attr>{anim('sun', 'translateY', 70, 0, 0, 480)}{anim('rays', 'scaleX', .2, 1, 80, 480)}{anim('rays', 'scaleY', .2, 1, 80, 480)}{anim('down', 'pathData', CLIP % (41, 41), CLIP % (214, 214), 300, 500, 'pathType')}
</animated-vector>
''')
