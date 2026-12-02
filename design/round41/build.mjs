// Round 41: two candidate share images for the app link (/app), 1200x630, from real app renders.
//   sh design/round41/crop.sh <ios-store-shots dir>   (once: cuts src/*.jpg from the iOS store screenshots)
//   node design/round41/build.mjs                     -> shots/og-a.png, og-b.png (+ .jpg, -sq.png square crop, -wa.png chat mock)
// Everything that matters sits in the central 630x630, because WhatsApp often shows a small centred square.
import { chromium } from 'playwright';
import { execFileSync } from 'node:child_process';
import { statSync, writeFileSync, unlinkSync } from 'node:fs';
const HERE = new URL('./', import.meta.url).pathname, ROOT = HERE + '../../', OUT = HERE + 'shots/';
const FONT = 'file://' + ROOT + 'app/ios/Gudi/Resources/Fonts/';
const SRC = 'file://' + HERE + 'src/';

// the three abilities on the signs (Pini, 2.12.2026); weather, lifts and food go in the description
const SIGNS = ['מקליטים את יום הגלישה', 'קבוצה ומפגשים עם החברים', 'כל מסלול: שיפוע, קושי וסרטונים'];

const BASE = `
@font-face{font-family:K;src:url(${FONT}karantina_bold.ttf)}
@font-face{font-family:P;font-weight:400;src:url(${FONT}plex_hebrew_regular.ttf)}
@font-face{font-family:P;font-weight:700;src:url(${FONT}plex_hebrew_bold.ttf)}
*{box-sizing:border-box;margin:0}
html,body{width:1200px;height:630px;overflow:hidden}
body{position:relative;direction:rtl;font-family:P}
.sign{position:absolute;display:flex;align-items:center;justify-content:center;height:66px;padding:0 26px 0 44px;
  font:700 46px/1 K;color:#fff;letter-spacing:.5px;white-space:nowrap;
  clip-path:polygon(0 50%,24px 0,100% 0,100% 100%,24px 100%)}
.green{background:#198549}.blue{background:#1F5FC4}.red{background:#D1342B}.ink{background:#13233A}
`;

// The hero renders are 1320x1000 crops of a phone screen; shown 832x630 in the middle, their edges fade into the sky.
const HERO = (img, sky, x = 184) => `
.hero{position:absolute;left:${x}px;top:0;width:832px;height:630px;background:url(${SRC}${img}) center/cover no-repeat}
.fade{position:absolute;inset:0;background:
  linear-gradient(90deg,${sky} ${x}px,transparent ${x + 156}px,transparent ${x + 676}px,${sky} ${x + 832}px)}`;

// A: night. The real night mountain, a sign post with the three signs, Gudi on its top plate.
const A = () => `<style>${BASE}${HERO('night.jpg', '#0B1124')}
body{background:#0B1124}
.stars{position:absolute;inset:0;background:radial-gradient(1.2px 1.2px at 60px 80px,#fff8,transparent),radial-gradient(1px 1px at 140px 40px,#fff6,transparent),
  radial-gradient(1.4px 1.4px at 230px 150px,#fff7,transparent),radial-gradient(1px 1px at 90px 260px,#fff5,transparent),radial-gradient(1.2px 1.2px at 1080px 60px,#fff8,transparent),
  radial-gradient(1px 1px at 1150px 190px,#fff6,transparent),radial-gradient(1.3px 1.3px at 990px 120px,#fff6,transparent),radial-gradient(1px 1px at 1120px 330px,#fff4,transparent)}
.dim{position:absolute;inset:0;background:linear-gradient(180deg,rgba(8,13,30,0) 40%,rgba(8,13,30,.62) 100%)}
.pole{position:absolute;left:651px;top:230px;width:18px;height:400px;background:linear-gradient(90deg,#3A4B66,#1A2A42 55%,#0B1424);box-shadow:0 0 0 1px rgba(255,255,255,.08)}
.plate{position:absolute;left:660px;top:214px;transform:translateX(-50%);display:flex;flex-direction:column;align-items:center;
  background:#fff;color:#13233A;padding:6px 26px 9px;box-shadow:0 8px 22px rgba(0,0,0,.45)}
.plate b{font:700 62px/.9 K;letter-spacing:2px}
.plate span{font:700 16px/1 P;color:#4B5A6F;margin-top:3px}
.row{position:absolute;left:660px;transform:translateX(-50%)}
.row .sign{position:relative;box-shadow:0 10px 24px rgba(0,0,0,.45)}
</style>
<div class="hero"></div><div class="fade"></div><div class="stars"></div><div class="dim"></div><div class="pole"></div>
<div class="plate"><b>Gudi</b><span>אפליקציה לגולשים בגודאורי</span></div>
<div class="row" style="top:340px"><div class="sign blue">${SIGNS[0]}</div></div>
<div class="row" style="top:424px"><div class="sign green">${SIGNS[1]}</div></div>
<div class="row" style="top:508px"><div class="sign red">${SIGNS[2]}</div></div>`;

// B: the same night mountain behind (moved left, so the app's Kobi tag sits behind a window), and three real app windows, each beside its sign.
const B = () => `<style>${BASE}${HERO('night.jpg', '#0B1124', 30)}
body{background:#0B1124}
.veil{position:absolute;left:250px;width:700px;top:0;bottom:0;background:linear-gradient(90deg,rgba(11,17,36,0),rgba(11,17,36,.55) 70px,rgba(11,17,36,.55) 630px,rgba(11,17,36,0))}
.head{position:absolute;top:16px;left:50%;transform:translateX(-50%);display:flex;align-items:center;gap:14px;white-space:nowrap;
  background:#fff;color:#13233A;padding:2px 24px 4px;box-shadow:0 8px 22px rgba(0,0,0,.45)}
.head b{font:700 54px/1 K;letter-spacing:2px}
.head span{font:700 17px/1 P;color:#4B5A6F}
.row{position:absolute;left:290px;width:620px;height:166px;display:flex;align-items:center;gap:16px}
.shot{flex:none;width:300px;height:166px;background:#fff center/cover no-repeat;border:4px solid #fff;box-shadow:0 10px 24px rgba(0,0,0,.45)}
.row .sign{position:relative;flex:1;height:118px;white-space:normal;text-align:center;font-size:44px;line-height:.96;padding:4px 14px 4px 36px}
</style>
<div class="hero"></div><div class="fade"></div><div class="veil"></div>
<div class="head"><b>Gudi</b><span>אפליקציה לגולשים בגודאורי</span></div>
<div class="row" style="top:88px"><div class="sign blue">מקליטים את<br>יום הגלישה</div><div class="shot" style="background-image:url(${SRC}rec.jpg)"></div></div>
<div class="row" style="top:260px"><div class="sign green">קבוצה ומפגשים<br>עם החברים</div><div class="shot" style="background-image:url(${SRC}meet.jpg)"></div></div>
<div class="row" style="top:432px"><div class="sign red">כל מסלול: שיפוע,<br>קושי וסרטונים</div><div class="shot" style="background-image:url(${SRC}run.jpg)"></div></div>`;

const im = (...a) => execFileSync('convert', a);
const b = await chromium.launch({ executablePath: process.env.PW_CHROME || '/opt/pw-browsers/chromium', args: ['--allow-file-access-from-files'] });
const page = await b.newPage({ viewport: { width: 1200, height: 630 }, deviceScaleFactor: 1 });
for (const [n, f] of [['a', A], ['b', B]]) {
  const html = HERE + `.og-${n}.html`;  // a file page, so the file:// fonts and renders load
  writeFileSync(html, '<!doctype html><meta charset="utf-8">' + f());
  await page.goto('file://' + html, { waitUntil: 'load' });
  unlinkSync(html);
  await page.evaluate(() => document.fonts.ready);
  await page.waitForTimeout(200);
  const png = OUT + `og-${n}.png`, jpg = OUT + `og-${n}.jpg`;
  await page.screenshot({ path: png });
  // JPEG, sRGB, progressive, stripped; lower the quality until under 300 KB (WhatsApp)
  for (const q of [88, 84, 80, 76, 72]) {
    im(png, '-colorspace', 'sRGB', '-strip', '-interlace', 'Plane', '-sampling-factor', '4:2:0', '-quality', String(q), jpg);
    if (statSync(jpg).size < 300 * 1024) { console.log(n, 'q', q, Math.round(statSync(jpg).size / 1024), 'KB'); break; }
  }
  im(jpg, '-gravity', 'center', '-crop', '630x630+0+0', '+repage', OUT + `og-${n}-sq.png`);
  im(jpg, '-resize', '400x', OUT + `og-${n}-400.png`);
}
await b.close();
