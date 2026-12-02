// Round 41, second round (Pini, 2.12.2026: keep the mountain, drop the old arrow signs, the new design language).
//   sh design/round41/crop.sh <ios-store-shots dir> <ios-screenshots dir>   (once: src/st-*.jpg, src/fr-*.png)
//   node design/round41/build2.mjs   -> shots/og-c (night), og-d (bright day), og-e (sunset): .png, .jpg, -sq.png, -400.png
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
  c: { img: 'st-night.jpg', ground: '#0A1022', dim: .55, snow: .75, glow: 'rgba(150,180,255,.22)' },
  d: { img: 'st-day.jpg', ground: '#CFE0F2', dim: .28, snow: 0, glow: 'rgba(255,255,255,.35)' },
  e: { img: 'st-gold.jpg', ground: '#D9A3B4', dim: .32, snow: 0, glow: 'rgba(255,214,170,.35)' },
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
.side{position:absolute;inset:0;background:${L.side}}
.hero{position:absolute;left:250px;top:0;width:760px;height:630px;background:url(${SRC}${L.img}) center top/760px auto no-repeat;
  -webkit-mask-image:linear-gradient(90deg,transparent 0,#000 120px,#000 640px,transparent 760px)}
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
.cap{display:inline-block;background:#13233A;color:#fff;font:700 30px/1 K;letter-spacing:.4px;padding:5px 14px 6px;white-space:nowrap}
.frag .cap{margin-bottom:0}
</style>
<div class="side"></div><div class="hero"></div><div class="glow"></div><div class="foot"></div><div class="vig"></div>
<div class="snow">${L.snow ? flakes(90, 7) : ''}</div>
<div class="pill"><b>Gudi</b><span>גודאורי</span></div>
<div class="frag" style="left:298px;top:300px;width:272px;transform:perspective(900px) rotateY(7deg)"><div class="cap">${CAP[2]}</div><img src="${SRC}fr-run.png"></div>
<div class="frag" style="left:584px;top:312px;width:322px;transform:perspective(900px) rotateY(-7deg)"><div class="cap">${CAP[1]}</div><img src="${SRC}fr-meet.png"></div>
<div class="frag" style="left:300px;top:488px;width:600px"><div class="cap" style="font-size:32px">${CAP[0]}</div><img src="${SRC}fr-dock.png" style="border-radius:46px"></div>
`;

const im = (...a) => execFileSync('convert', a);
// the sides: the colours of the render's own left and right edges, row by row (no new geometry, only its light)
function side(img) {
  const stops = [];
  for (let k = 0; k <= 6; k++) {
    const y = Math.min(Math.round(k * 630 / 6), 620);
    const c = execFileSync('convert', [HERE + 'src/' + img, '(', '-clone', '0', '-crop', `24x10+0+${y}`, ')', '(', '-clone', '0', '-crop', `24x10+736+${y}`, ')',
      '-delete', '0', '+append', '-scale', '1x1!', '-format', '%[pixel:p{0,0}]', 'info:']).toString();
    stops.push(`${c} ${Math.round(k * 100 / 6)}%`);
  }
  return `linear-gradient(180deg,${stops.join(',')})`;
}
for (const L of Object.values(LIGHTS)) L.side = side(L.img);
const b = await chromium.launch({ executablePath: process.env.PW_CHROME || '/opt/pw-browsers/chromium', args: ['--allow-file-access-from-files'] });
const page = await b.newPage({ viewport: { width: 1200, height: 630 }, deviceScaleFactor: 1 });
for (const n of Object.keys(LIGHTS)) {
  const html = HERE + `.og-${n}.html`;
  writeFileSync(html, '<!doctype html><meta charset="utf-8">' + PAGE(LIGHTS[n]));
  await page.goto('file://' + html, { waitUntil: 'load' });
  unlinkSync(html);
  await page.evaluate(() => document.fonts.ready);
  await page.waitForTimeout(250);
  const png = OUT + `og-${n}.png`, jpg = OUT + `og-${n}.jpg`;
  await page.screenshot({ path: png });
  for (const q of [88, 84, 80, 76, 72]) {
    im(png, '-colorspace', 'sRGB', '-strip', '-interlace', 'Plane', '-sampling-factor', '4:2:0', '-quality', String(q), jpg);
    if (statSync(jpg).size < 300 * 1024) { console.log(n, 'q', q, Math.round(statSync(jpg).size / 1024), 'KB'); break; }
  }
  im(jpg, '-gravity', 'center', '-crop', '630x630+0+0', '+repage', OUT + `og-${n}-sq.png`);
  im(jpg, '-resize', '400x', OUT + `og-${n}-400.png`);
}
await b.close();
