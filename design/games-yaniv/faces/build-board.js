/* Builds board.html: the second stills page for the card fronts (Pini's notes of 8.12.2026). node build-board.js */
'use strict';
const R = require('./render.js');
const fs = require('fs');
const prev = fs.readFileSync(__dirname + '/prev.js', 'utf8');
const row = (codes, cls = '') => `<div class="cards ${cls}">${codes.map(c => R.face(c)).join('')}</div>`;
const hand = codes => `<div class="hand">${codes.map((c, i) => `<div class="hc" style="--r:${(i - (codes.length - 1) / 2) * 6}deg;--y:${Math.abs(i - (codes.length - 1) / 2) ** 2 * 3}px">${R.face(c)}</div>`).join('')}</div>`;
const html = `<title>יניב: חזיתות הקלפים</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link href="https://fonts.googleapis.com/css2?family=Rubik:wght@500;700;800;900&family=Suez+One&display=swap" rel="stylesheet">
<style>
/* VOICE occasion, a game table at night, hushed and exact
   IDEA the printed card table: our own deck laid on the blue cloth, the earlier proposal beside the new drawing
   PICTURE the court cards themselves, large, then the hand at its real size on a phone
   COLOUR cloth navy #1A2A6C ground, paper #FBF5E6, ink #1A1B25, red #E2472F, amber #FFC27A
   TYPE Suez One headings + Rubik text
   LAYOUT bands: the twelve court cards, numbers before/after, the joker before/after, the hand at 68 dp, questions */
:root{color-scheme:dark;--cloth:#1A2A6C;--deep:#0F1A49;--paper:#FBF5E6;--ink:#1A1B25;--amber:#FFC27A;--cream:#F7EFD9}
*{box-sizing:border-box;min-width:0}
body{margin:0;background:var(--cloth);color:var(--cream);font:16px/1.55 Rubik,system-ui,sans-serif;overflow-x:clip;direction:rtl}
.band{padding-block:clamp(24px,4vw,48px);padding-left:max(5vw,16px,env(safe-area-inset-left,0px));padding-right:max(5vw,16px,env(safe-area-inset-right,0px))}
.wrap{max-width:1140px;margin:0 auto}
h1{font:400 clamp(34px,6vw,52px)/1.05 'Suez One',serif;margin:0 0 10px;letter-spacing:-.01em}
h2{font:400 clamp(24px,4vw,32px)/1.1 'Suez One',serif;margin:0 0 6px}
p{margin:0 0 12px;max-width:64ch;color:color-mix(in srgb,var(--cream) 86%,transparent)}
.deep{background:var(--deep)}
.cards{display:grid;grid-template-columns:repeat(auto-fill,minmax(min(150px,40vw),1fr));gap:14px;direction:ltr;margin-top:14px}
.cards svg{width:100%;height:auto;filter:drop-shadow(0 3px 4px rgba(0,0,0,.45))}
.cards.sm{grid-template-columns:repeat(auto-fill,minmax(min(108px,28vw),1fr))}
.pair{display:grid;grid-template-columns:minmax(0,1fr);gap:18px;margin-top:16px}
.side{background:rgba(247,239,217,.06);border:1px solid rgba(247,239,217,.14);border-radius:18px;padding:14px}
.side.new{border-color:var(--amber);background:rgba(255,194,122,.07)}
.lab{display:inline-block;font:800 14px Rubik;padding:3px 10px;border-radius:8px;background:rgba(247,239,217,.14)}
.new .lab{background:var(--amber);color:var(--ink)}
.side .cards{margin-top:10px}
.hand{direction:ltr;display:flex;justify-content:center;padding:22px 0 40px;margin-top:8px;background:#203479;border-radius:18px}
.hc{width:68px;flex:none;margin-left:-18px;transform:translateY(var(--y)) rotate(var(--r));transform-origin:50% 140%}
.hc:first-child{margin-left:0}
.hc svg{width:68px;height:auto;display:block;filter:drop-shadow(0 2px 2px rgba(0,0,0,.45))}
.note{font-size:14px;opacity:.78}
ol{margin:6px 0 0;padding-inline-start:22px;max-width:72ch}
li{margin-bottom:10px}
li b{color:var(--amber)}
@media(min-width:820px){.pair{grid-template-columns:minmax(0,1fr) minmax(0,2fr)}}
</style>

<div class="band">
  <div class="wrap">
    <h1>יניב: חזיתות הקלפים, סבב שני</h1>
    <p>לפי ההערות שלך: מלך, מלכה ונסיך עם דמויות מצוירות ואות קטנה בפינות, 9 ו-10 עם שוליים כך שהמספר לא נדחק, וג'וקר שהוא באמת ליצן. הגב נשאר כמו שאישרת. הכל ציור שלנו, בקוד, בלי תמונות.</p>
    ${row(['KH', 'QH', 'JH', 'KS', 'QS', 'JS', 'KD', 'QD', 'JD', 'KC', 'QC', 'JC'])}
  </div>
</div>

<div class="band deep">
  <div class="wrap">
    <h2>9, 10 ואס</h2>
    <p>הפינה שמורה רק למספר ולצורה הקטנה. הצורות במרכז קטנות יותר ב-9 וב-10 ויושבות בשדה משלהן, רחוק מהפינות.</p>
    <div class="pair">
      <div class="side"><span class="lab">ההצעה הקודמת</span><div class="cards sm" id="pNum"></div></div>
      <div class="side new"><span class="lab">עכשיו</span>${row(['9S', 'TH', '9D', 'TC', 'AS', 'AH'], 'sm')}</div>
    </div>
  </div>
</div>

<div class="band">
  <div class="wrap">
    <h2>הג'וקר</h2>
    <p>ליצן בכובע עם שלושה פעמונים, צווארון מסולסל ובגד מעוינים. בפינות 0 (הערך שלו ביניב) והמילה JOKER. שני ג'וקרים בחפיסה, אדום וכחול.</p>
    <div class="pair">
      <div class="side"><span class="lab">ההצעה הקודמת</span><div class="cards sm" id="pJok"></div></div>
      <div class="side new"><span class="lab">עכשיו</span>${row(['X1', 'X2'], 'sm')}</div>
    </div>
  </div>
</div>

<div class="band deep">
  <div class="wrap">
    <h2>ביד, בגודל אמיתי</h2>
    <p>חמישה קלפים ברוחב 68 נקודות, כמו בטלפון ברוחב 360. מה שרואים ביד הוא הפינה: המספר והצורה.</p>
    ${hand(['TH', '9S', 'KC', 'X2', 'QD'])}
    ${hand(['JS', 'AH', 'TD', 'QS', '7C'])}
  </div>
</div>

<div class="band">
  <div class="wrap">
    <h2>מה צריך ממך</h2>
    <ol>
      <li><b>הדמויות:</b> לבנות אותן כך? (ההמלצה: כן. זה ציור וקטורי שלנו, קריא ביד ועל השולחן. מאייר אמיתי יכול להעלות אותן עוד שלב, אם תרצה, בלי לשנות את הקוד: רק את הציור.)</li>
      <li><b>9 ו-10:</b> הפריסה החדשה טובה? (ההמלצה: כן.)</li>
      <li><b>הג'וקר:</b> הליצן קורא כג'וקר? (ההמלצה: כן.)</li>
    </ol>
    <p class="note">בינתיים נבנים מה שכבר אישרת: גלגלי הניקוד (גלגל לכל ספרה, בלי אפסים מקדימה, חלון אדום ב-50 האחרונות, בלי הקו המקווקו) והגב החדש.</p>
  </div>
</div>

<script>
{
${prev}
document.getElementById('pNum').innerHTML=['9S','TH','9D','TC','AS','AH'].map(newFace).join('');
document.getElementById('pJok').innerHTML=['X1'].map(newFace).join('');
}
</script>
`;
fs.writeFileSync(__dirname + '/board.html', html);
console.log('board.html', html.length);
