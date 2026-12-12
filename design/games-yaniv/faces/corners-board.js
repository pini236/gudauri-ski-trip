/* Builds corners.html: the corrected corners at real size beside the old ones, with the measured margins. node corners-board.js */
'use strict';
const R = require('./render.js');
const C = require('./corners.js');
const old = require('./old-corners.json');
const fs = require('fs');
const codes = ['9H', 'TS', 'KH', 'QS', 'JD', 'X1', 'AC'];
const name = { '9H': '9', TS: '10', KH: 'מלך', QS: 'מלכה', JD: 'נסיך', X1: 'ג׳וקר', AC: 'אס' };
const dp = u => (u * .68).toFixed(1);
const zoom = (svg, cls) => `<div class="zoom ${cls}">${svg}</div>`;
const rows = codes.map(c => { const m = C.margins(c); return `<tr><td>${name[c]}</td><td>${m.left.toFixed(1)}</td><td>${m.top.toFixed(1)}</td><td>${m.inner.toFixed(1)}</td><td>${dp(Math.min(m.left, m.top, m.inner))}</td></tr>`; }).join('');
let min = 1e9; for (const r of 'A23456789TJQK') for (const s of 'SHDC') { const m = C.margins(r + s); min = Math.min(min, m.left, m.top, m.inner); }
for (const c of ['X1', 'X2']) { const m = C.margins(c); min = Math.min(min, m.left, m.top, m.inner); }
const hand = cs => `<div class="hand">${cs.map((c, i) => `<div class="hc" style="--r:${(i - (cs.length - 1) / 2) * 6}deg;--y:${Math.abs(i - (cs.length - 1) / 2) ** 2 * 3}px">${c}</div>`).join('')}</div>`;
const html = `<title>יניב: פינות הקלפים</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link href="https://fonts.googleapis.com/css2?family=Rubik:wght@400;700;800&family=Suez+One&display=swap" rel="stylesheet">
<style>
/* VOICE occasion, a game table at night, hushed and exact
   IDEA the printer's proof: the same cards pulled twice, old and corrected, with the margins measured on the sheet
   PICTURE the corners themselves, enlarged three times, then the hand at its real 68 dp on a 360 dp phone
   COLOUR cloth navy #1A2A6C, deep #0F1A49, paper #FBF5E6, amber #FFC27A for the corrected side
   TYPE Suez One headings + Rubik text
   LAYOUT corners zoomed (old | new), the real-size hand old and new, the measurement table */
:root{color-scheme:dark;--cloth:#1A2A6C;--deep:#0F1A49;--paper:#FBF5E6;--ink:#1A1B25;--amber:#FFC27A;--cream:#F7EFD9}
*{box-sizing:border-box;min-width:0}
body{margin:0;background:var(--cloth);color:var(--cream);font:16px/1.55 Rubik,system-ui,sans-serif;overflow-x:clip;direction:rtl}
.band{padding-block:clamp(22px,4vw,44px);padding-left:max(5vw,16px,env(safe-area-inset-left,0px));padding-right:max(5vw,16px,env(safe-area-inset-right,0px))}
.wrap{max-width:1140px;margin:0 auto}
.deep{background:var(--deep)}
h1{font:400 clamp(32px,6vw,48px)/1.05 'Suez One',serif;margin:0 0 8px}
h2{font:400 clamp(22px,4vw,30px)/1.1 'Suez One',serif;margin:0 0 6px}
p{margin:0 0 10px;max-width:64ch;color:color-mix(in srgb,var(--cream) 86%,transparent)}
.lab{display:inline-block;font:800 14px Rubik;padding:3px 10px;border-radius:8px;background:rgba(247,239,217,.14)}
.lab.new{background:var(--amber);color:var(--ink)}
.zrow{display:grid;grid-template-columns:repeat(auto-fill,minmax(150px,1fr));gap:14px;direction:ltr;margin-top:10px}
.zcell{display:grid;grid-template-columns:1fr 1fr;gap:6px}
.zoom{aspect-ratio:1/1.15;overflow:hidden;border-radius:12px;position:relative;background:#203479}
.zoom svg{position:absolute;width:310%;left:0;top:0}
.zoom.new{outline:2px solid var(--amber)}
.zn{grid-column:1/-1;text-align:center;font-weight:800;direction:rtl}
.hands{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(360px,100%),1fr));gap:16px;margin-top:12px}
.phone{width:min(360px,100%);margin:0 auto;background:#203479;border-radius:18px;padding:8px 0}
.hand{direction:ltr;display:flex;justify-content:center;padding:18px 0 34px}
.hc{width:68px;flex:none;margin-left:-18px;transform:translateY(var(--y)) rotate(var(--r));transform-origin:50% 140%}
.hc:first-child{margin-left:0}
.hc svg{width:68px;height:auto;display:block;filter:drop-shadow(0 2px 2px rgba(0,0,0,.45))}
.flat{direction:ltr;display:flex;gap:8px;flex-wrap:wrap;justify-content:center;padding:0 8px 10px}
.flat svg{width:68px;height:auto;display:block}
.scroll{overflow-x:auto}
table{border-collapse:collapse;margin-top:10px;font-variant-numeric:tabular-nums}
th,td{padding:7px 12px;border-bottom:1px solid rgba(247,239,217,.16);text-align:start;white-space:nowrap}
th{font-weight:700}
</style>
<div class="band"><div class="wrap">
<h1>פינות הקלפים, מתוקן</h1>
<p>האות או המספר בפינה רחוקים עכשיו בדיוק 5.5 יחידות (מתוך 100 ברוחב הקלף) מהקצה השמאלי ומהקצה העליון, והמרחק למסגרת הדמות או לסמל הקרוב לפחות 5. הקו הפנימי שליד הקצה ירד, כך שאין למה להידחק.</p>
</div></div>
<div class="band deep"><div class="wrap">
<h2>הפינה, פי שלושה</h2>
<p><span class="lab">לפני</span> משמאל בכל זוג, <span class="lab new">אחרי</span> מימין.</p>
<div class="zrow">${codes.map(c => `<div class="zcell">${zoom(old[c], 'old')}${zoom(R.face(c), 'new')}<div class="zn">${name[c]}</div></div>`).join('')}</div>
</div></div>
<div class="band"><div class="wrap">
<h2>בגודל אמיתי: קלף של 68 על טלפון של 360</h2>
<div class="hands">
<div><span class="lab">לפני</span><div class="phone">${hand(['9H', 'TS', 'KH', 'QS', 'X1'].map(c => old[c]))}<div class="flat">${codes.map(c => old[c]).join('')}</div></div></div>
<div><span class="lab new">אחרי</span><div class="phone">${hand(['9H', 'TS', 'KH', 'QS', 'X1'].map(c => R.face(c)))}<div class="flat">${codes.map(c => R.face(c)).join('')}</div></div></div>
</div>
</div></div>
<div class="band deep"><div class="wrap">
<h2>המדידה</h2>
<p>הקופסה של הדיו של כל אות ושל הסמל שמתחתיה, ביחידות של הקלף (רוחב 100). בקלף של 68 יחידה היא 0.68.</p>
<div class="scroll"><table><thead><tr><th>קלף</th><th>לשמאל</th><th>למעלה</th><th>למסגרת</th><th>dp</th></tr></thead><tbody>${rows}</tbody></table></div>
<p style="margin-top:12px">על כל 54 הקלפים הכי קטן הוא ${min.toFixed(2)} יחידות (${dp(min)} dp). בדיקה באפליקציה נכשלת אם מרווח כלשהו יורד מתחת ל־5 יחידות (3.4 dp).</p>
</div></div>`;
fs.writeFileSync(__dirname + '/corners.html', html);
console.log('corners.html', html.length, 'min', min.toFixed(2));
