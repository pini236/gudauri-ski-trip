// Round 41, round 3: a contact sheet of the chosen new-shell fragments, each in its rounded mask at its final size.
//   node design/round41/fragcheck.mjs -> shots/frag-check.png
import { chromium } from 'playwright';
import { writeFileSync, unlinkSync } from 'node:fs';
const HERE = new URL('./', import.meta.url).pathname, SRC = 'file://' + HERE + 'src/';
const FONT = 'file://' + HERE + '../../app/ios/Gudi/Resources/Fonts/';
const F = [
  ['n-run.png', 290, 'runs-card-he-day.png (ios.yml run 46879840659): the run card body, profile and three numbers; head cut away', 'שיפוע, קושי וסרטונים לכל מסלול', '22px'],
  ['n-meet.png', 300, 'people-meetups-he.png: the next-meetup row of the group sheet', 'קבוצה ומפגשים עם החברים', '22px'],
  ['n-dock-night.png', 560, 'shell-he-night.png: the dock (record dot, runs button, menu)', 'מקליטים את היום, והמסלולים מזוהים לבד', '999px'],
  ['n-dock-day.png', 560, 'shell-he-day.png: the dock by day', '', '999px'],
];
const html = `<!doctype html><meta charset="utf-8"><style>
@font-face{font-family:K;src:url(${FONT}karantina_bold.ttf)}
body{margin:0;padding:24px;width:1100px;font:14px system-ui;background:linear-gradient(90deg,#0E1830 50%,#CFE0F2 50%)}
.row{display:flex;gap:40px;align-items:center;margin-bottom:28px}
.cell{width:520px;display:flex;flex-direction:column;align-items:center;gap:8px}
.cap{direction:rtl;background:#13233A;color:#fff;font:700 28px/1 K;padding:7px 18px 8px;border-radius:999px;box-shadow:0 6px 16px rgba(0,0,0,.35)}
img{display:block;box-shadow:0 12px 26px rgba(6,10,24,.45)}
p{margin:0;color:#888;max-width:1050px}
</style>${F.map(([f, w, src, cap, r]) => `<div class="row">${[0, 1].map(() => `<div class="cell">${cap ? `<div class="cap">${cap}</div>` : ''}<img src="${SRC}${f}" style="width:${w}px;border-radius:${r}"></div>`).join('')}</div><p>${src}</p><br>`).join('')}`;
const p = HERE + '.frag.html'; writeFileSync(p, html);
const b = await chromium.launch({ executablePath: process.env.PW_CHROME || '/opt/pw-browsers/chromium', args: ['--allow-file-access-from-files'] });
const page = await b.newPage({ viewport: { width: 1148, height: 400 } });
await page.goto('file://' + p); await page.evaluate(() => document.fonts.ready); await page.waitForTimeout(200);
await page.screenshot({ path: HERE + 'shots/frag-check.png', fullPage: true });
unlinkSync(p); await b.close();
