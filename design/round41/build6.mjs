// Round 41, sixth round (Pini, 2.12.2026: the day version, three phones, a big brand block; built on rounds 4 and 5): the live 3D mountain full-bleed (the background he liked),
// one big phone with a real full-screen render of the new shell and two phones behind it, each a different real screen;
// beside them the app icon, Gudi and one short line. Phone frames are drawn in code; the screens are untouched QA renders.
//   node design/round41/build6.mjs   -> shots/og-d6 (day): .png, .jpg, -sq.png, -400.png
// Sources: src/w-*.jpg (live wide render, run 46933295768), src/p-*.jpg (ios.yml run 46879840659: shell-he-night, shell-he-day,
// shell-run-he-day, shell-rec-he-day, resized to 600 wide), src/icon.png (app/ios AppIcon).
import { chromium } from 'playwright';
import { execFileSync } from 'node:child_process';
import { statSync, writeFileSync, unlinkSync } from 'node:fs';
const HERE = new URL('./', import.meta.url).pathname, ROOT = HERE + '../../', OUT = HERE + 'shots/';
const FONT = 'file://' + ROOT + 'app/ios/Gudi/Resources/Fonts/';
const SRC = 'file://' + HERE + 'src/';
const LINE = 'האפליקציה לגולשים בגודאורי';
const SENT = 'מקליטים את יום הגלישה,<br>נפגשים עם החברים, ויש אפילו משחקים';  // break after the first comma, never a lone word

const LIGHTS = {
  d6: { bg: 'w-after.jpg', shade: 'rgba(8,16,34,.62)', lift: 'none' },
};
// Pini's order: (a) the ski day with its summary in the middle and larger, (b) the group and its meetups, (c) a run's details and videos
// (b) the menu sheet over the mountain: the group tile, days, lifts and weather, food (people-meetups' top third is empty harness cream)
// Pini: the big middle phone is the mountain picture screen (pill, dock); here the one with a meetup flag on the mountain,
// so the group's meetup rides on the main screen; around it the ski days with their summary and a run's details.
// The fourth phone (the menu sheet with the group tile, lifts and weather, food) stands outside the central 630, on the far
// right: whole in the wide preview, left out of WhatsApp's small square (four inside the square would be unreadable).
// All screens are the picture mode (shell routes wait for the picture stage), never the live or 3D mountain.
const MID = 'p-shell-flag-he-day.jpg', RIGHT = 'p-mydays-he-day.jpg', LEFT = 'p-runs-cardfull-he-day.jpg';

// a phone: thin dark bezel, the screen's own rounded corners, a soft edge light; w is the outer width
const phone = (img, w, x, y, rot, z, dim = 0) => `<div class="ph" style="left:${x}px;top:${y}px;width:${w}px;height:${Math.round(w * 2.164)}px;transform:rotate(${rot}deg);z-index:${z}">
  <div class="scr" style="background-image:url(${SRC}${img})"></div>${dim ? `<div class="scr" style="background:rgba(6,10,24,${dim})"></div>` : ''}</div>`;

const PAGE = L => `<style>
@font-face{font-family:K;src:url(${FONT}karantina_bold.ttf)}
@font-face{font-family:P;font-weight:700;src:url(${FONT}plex_hebrew_bold.ttf)}
*{box-sizing:border-box;margin:0}
html,body{width:1200px;height:630px;overflow:hidden}
body{position:relative;direction:rtl;font-family:P;background:#0A1022}
.bg{position:absolute;inset:0;background:url(${SRC}${L.bg}) center/cover;filter:${L.lift}}
.shade{position:absolute;inset:0;background:linear-gradient(270deg,${L.shade} 0,${L.shade} 330px,transparent 560px)}
.vig{position:absolute;inset:0;background:radial-gradient(ellipse 760px 480px at 50% 55%,transparent 55%,rgba(6,10,24,.45) 100%)}
.ph{position:absolute;border-radius:40px;padding:7px;background:linear-gradient(145deg,#3a3f4a,#0b0d12 30%,#0b0d12 70%,#2a2e36);
  box-shadow:0 30px 60px rgba(0,0,0,.55),0 0 0 1.5px rgba(255,255,255,.14) inset}
.scr{position:absolute;inset:7px;border-radius:33px;background:center/cover no-repeat}
.brand{position:absolute;right:40px;top:0;bottom:0;width:410px;display:flex;flex-direction:column;justify-content:center;align-items:flex-start;gap:10px;color:#fff;z-index:9}
.brand img{width:150px;height:150px;border-radius:34px;box-shadow:0 14px 32px rgba(0,0,0,.45)}
.brand b{font:700 120px/.86 K;letter-spacing:3px;margin-top:6px}
.brand .l{font:700 30px/1.15 P;white-space:nowrap}
.brand .s{font:700 22px/1.35 P;color:#E6EDF7}
.brand .pill{margin-top:4px;padding:8px 16px 9px;border-radius:999px;background:rgba(255,255,255,.18);backdrop-filter:blur(10px);box-shadow:inset 0 0 0 1px rgba(255,255,255,.3);font:700 18px/1 P}
</style>
<div class="bg"></div><div class="shade"></div><div class="vig"></div>
${phone(LEFT, 196, 72, 150, -4, 1)}
${phone(RIGHT, 196, 548, 150, 4, 1)}
${phone(MID, 240, 292, 58, 0, 3)}
<div class="brand"><img src="${SRC}icon.png"><b>Gudi</b><div class="l">${LINE}</div><div class="s">${SENT}</div><div class="pill">לאייפון ולאנדרואיד</div></div>
`;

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
