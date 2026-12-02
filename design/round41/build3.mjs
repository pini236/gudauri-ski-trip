// Round 41, third round (Pini, 2.12.2026: no paper cards, no name signs; fragments only from the new shell; the wide stage).
//   sh design/round41/crop.sh <ios-store-shots dir> <ios-screenshots dir>   (once: src/st-*.jpg, src/fr-*.png)
//   node design/round41/build3.mjs   -> shots/og-f (night), og-g (bright day), og-h (sunset): .png, .jpg, -sq.png, -400.png
// The mountain is the app's painted picture stage (clean QA render); the three abilities are real crops of the app's
// own fragments (the dock with the record dot and the runs button, a meetup card, the Tatra 2 card), each under one short ink caption. No invented geometry.
import { chromium } from 'playwright';
import { execFileSync } from 'node:child_process';
import { statSync, writeFileSync, unlinkSync } from 'node:fs';
const HERE = new URL('./', import.meta.url).pathname, ROOT = HERE + '../../', OUT = HERE + 'shots/';
const FONT = 'file://' + ROOT + 'app/ios/Gudi/Resources/Fonts/';
const SRC = 'file://' + HERE + 'src/';

// one short caption per ability, in Pini's order (record, friends, every run); natural Hebrew that says what it does
const CAP = ['מקליטים את היום, והמסלולים מזוהים לבד', 'קבוצה ומפגשים עם החברים', 'שיפוע, קושי וסרטונים לכל מסלול'];

// light: the hero file, the page ground, how dark the backdrop is, the snow, the glow behind the peaks
const LIGHTS = {
  f: { img: 'w-night.jpg', dock: 'n-dock-night.png', ground: '#0A1022', dim: .55, snow: .75, glow: 'rgba(150,180,255,.22)' },
  g: { img: 'w-after.jpg', dock: 'n-dock-day.png', ground: '#CFE0F2', dim: .28, snow: 0, glow: 'rgba(255,255,255,.35)' },
  h: { img: 'w-sunset.jpg', dock: 'n-dock-day.png', ground: '#D9A3B4', dim: .32, snow: 0, glow: 'rgba(255,214,170,.35)' },
};

function flakes(n, seed) {  // deterministic light snow for the night
  let r = seed, out = [];
  const R = () => (r = (r * 9301 + 49297) % 233280) / 233280;
  for (let i = 0; i < n; i++) out.push(`<i style="left:${(R() * 1200).toFixed(0)}px;top:${(R() * 630).toFixed(0)}px;width:${(1.5 + R() * 3).toFixed(1)}px;height:${(1.5 + R() * 3).toFixed(1)}px;opacity:${(.35 + R() * .55).toFixed(2)}"></i>`);
  return out.join('');
}

const PAGE = L => `<style>
@font-face{font-family:K;src:url(${FONT}karantina_bold.ttf)}
@font-face{font-family:P;font-weight:400;src:url(${FONT}plex_hebrew_regular.ttf)}
@font-face{font-family:P;font-weight:700;src:url(${FONT}plex_hebrew_bold.ttf)}
*{box-sizing:border-box;margin:0}
html,body{width:1200px;height:630px;overflow:hidden}
body{position:relative;direction:rtl;font-family:P;background:${L.ground}}
.hero{position:absolute;inset:0;background:url(${SRC}${L.img}) center/cover no-repeat}
.glow{position:absolute;left:250px;top:60px;width:700px;height:300px;background:radial-gradient(ellipse at 50% 50%,${L.glow},transparent 70%);mix-blend-mode:screen}
.foot{position:absolute;inset:0;background:linear-gradient(180deg,transparent 42%,rgba(6,10,24,${L.dim}) 100%)}
.vig{position:absolute;inset:0;background:radial-gradient(ellipse 820px 520px at 50% 40%,transparent 60%,rgba(6,10,24,.35) 100%)}
.snow i{position:absolute;border-radius:50%;background:#fff;box-shadow:0 0 4px rgba(255,255,255,.8)}
.snow{opacity:${L.snow}}
.pill{position:absolute;top:18px;left:50%;transform:translateX(-50%);display:flex;align-items:baseline;gap:10px;
  padding:4px 20px 6px;border-radius:999px;background:rgba(255,255,255,.78);backdrop-filter:blur(14px);
  box-shadow:0 6px 18px rgba(6,10,24,.25),inset 0 0 0 1px rgba(255,255,255,.6);color:#13233A}
.pill b{font:700 36px/1 K;letter-spacing:1.5px}
.pill span{font:700 15px/1 P;color:#4B5A6F}
.frag{position:absolute;filter:drop-shadow(0 14px 22px rgba(6,10,24,.45))}
.frag img{display:block;width:100%}
.cap{display:inline-block;background:rgba(19,35,58,.92);color:#fff;font:700 27px/1 K;letter-spacing:.4px;padding:7px 18px 8px;border-radius:999px;white-space:nowrap;box-shadow:0 6px 16px rgba(6,10,24,.35);margin-bottom:8px}
.frag .cap{margin-bottom:0}
.card{border-radius:28px}
</style>
<div class="hero"></div><div class="glow"></div><div class="foot"></div><div class="vig"></div>
<div class="snow">${L.snow ? flakes(90, 7) : ''}</div>
<div class="pill"><b>Gudi</b><span>גודאורי</span></div>
<div class="frag" style="left:296px;top:326px;width:252px"><div class="cap">${CAP[2]}</div><img class="card" src="${SRC}n-run.png"></div>
<div class="frag" style="left:634px;top:350px;width:272px;text-align:left"><div class="cap">${CAP[1]}</div><img class="card" src="${SRC}n-meet.png"></div>
<div class="frag" style="left:350px;top:508px;width:500px;text-align:center"><div class="cap">${CAP[0]}</div><img src="${SRC}${L.dock}" style="border-radius:999px"></div>
`;

// PREVIEW=1: lay out on the round-2 portrait renders until the wide ones exist (writes to the scratch dir, not shots/)
if (process.env.PREVIEW) { LIGHTS.f.img = 'st-night.jpg'; LIGHTS.g.img = 'st-day.jpg'; LIGHTS.h.img = 'st-gold.jpg'; }
const OUTDIR = process.env.PREVIEW || OUT;
const im = (...a) => execFileSync('convert', a);

const b = await chromium.launch({ executablePath: process.env.PW_CHROME || '/opt/pw-browsers/chromium', args: ['--allow-file-access-from-files'] });
const page = await b.newPage({ viewport: { width: 1200, height: 630 }, deviceScaleFactor: 1 });
for (const n of Object.keys(LIGHTS)) {
  const html = HERE + `.og-${n}.html`;
  writeFileSync(html, '<!doctype html><meta charset="utf-8">' + PAGE(LIGHTS[n]));
  await page.goto('file://' + html, { waitUntil: 'load' });
  unlinkSync(html);
  await page.evaluate(() => document.fonts.ready);
  await page.waitForTimeout(250);
  const png = OUTDIR + `og-${n}.png`, jpg = OUTDIR + `og-${n}.jpg`;
  await page.screenshot({ path: png });
  for (const q of [88, 84, 80, 76, 72]) {
    im(png, '-colorspace', 'sRGB', '-strip', '-interlace', 'Plane', '-sampling-factor', '4:2:0', '-quality', String(q), jpg);
    if (statSync(jpg).size < 300 * 1024) { console.log(n, 'q', q, Math.round(statSync(jpg).size / 1024), 'KB'); break; }
  }
  im(jpg, '-gravity', 'center', '-crop', '630x630+0+0', '+repage', OUTDIR + `og-${n}-sq.png`);
  im(jpg, '-resize', '400x', OUTDIR + `og-${n}-400.png`);
}
await b.close();
