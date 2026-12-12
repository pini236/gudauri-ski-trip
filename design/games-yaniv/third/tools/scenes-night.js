/* Stills that only the Midnight style needs (the rest are the first design's scenes, tools/scenes.js, read only).
   Used by third/tools/shots.js. The before/after pair of the first deck uses third/tools/cloth_lift.js (a proposal, stills only). */
const fs = require('fs'), path = require('path');
const LIFT = fs.readFileSync(path.join(__dirname, 'cloth_lift.js'), 'utf8');
const D3 = { seats: ['kudebi', 'soliko', 'sadzele'], hands: [['4H', '7S', '7D', '9C', 'KD'], ['2S', '3S', '5H', 'JC', 'QC'], ['AS', '6D', '8H', 'TS', 'KH'], ['AD', '2H', '4C', 'JS']], prev: ['6C'], totals: [12, 37, 20, 58], round: 3 };
const card = `(c, back, w) => { const f = window.__yv.face(c, 'z' + Math.random().toString(36).slice(2, 7)); return '<div class="cd' + (back ? ' down' : '') + '" style="position:relative;margin:0;flex:none;--k:' + f.k + (w ? ';zoom:' + w : '') + '"><div class="in"><div class="f front ' + f.cls + '">' + f.h + '</div><div class="f back"></div></div></div>'; }`;
const BG = `'<div style="position:fixed;inset:0;z-index:999;overflow:hidden;background:#1B120C"><div style="position:absolute;inset:0;background:var(--tbl) center 38%/cover;filter:brightness(.8)"></div><div style="position:absolute;inset:0;background:radial-gradient(ellipse 70% 80% at 50% 50%,rgba(4,6,12,0),rgba(4,6,12,.62))"></div>'`;
const TBL = async p => p.evaluate(() => { const bg = getComputedStyle(document.getElementById('cloth')).backgroundImage; document.documentElement.style.setProperty('--tbl', bg); });
module.exports = {
  /* the table alone: the boards, the window, the stove, the deck and one open card */
  'table': { scene: { seats: ['kudebi', 'soliko', 'sadzele'], hands: [[], ['2S', '3S', '5H', 'JC', 'QC'], ['AS', '6D', '8H', 'TS', 'KH'], ['AD', '2H', '4C', 'JS', '9D']], prev: ['QH'], totals: [12, 37, 20, 58], round: 3, turn: 1 }, run: async p => { await p.evaluate(() => { document.getElementById('bar').style.opacity = 0; }); } },
  'throw-landed': { scene: D3, run: async p => { await p.evaluate(() => { window.__yv.tap('7S'); window.__yv.tap('7D'); }); await p.waitForTimeout(300); await p.evaluate(() => { window.__yv.fast(false); window.__yv.throw(); }); await p.waitForTimeout(700); } },
  'riffle': { pre: () => { window.__yv.pref.seats = ['kudebi', 'soliko', 'sadzele']; window.__yv.pref.taught = true; }, run: async p => { await p.evaluate(() => window.__yv.newGame()); await p.waitForTimeout(350 + 200 + 215 + 150); }, wait: 1 },
  'deal': { pre: () => { window.__yv.pref.seats = ['kudebi', 'soliko', 'sadzele']; window.__yv.pref.taught = true; }, run: async p => { await p.evaluate(() => window.__yv.newGame()); await p.waitForTimeout(350 + 200 + 1100 + 560); }, wait: 1 },
  'take': { scene: Object.assign({}, D3, { prev: ['5S', '6S', '7C'] }), run: async p => { await p.evaluate(() => { window.__yv.tap('KD'); return window.__yv.throw(); }); await p.waitForTimeout(250); } },
  'seven': { scene: { seats: ['kudebi', 'soliko'], opts: { handSize: 7 }, hands: [['3D', '4D', '5D', '8C', '9C', 'JH', 'QS'], ['2S', '3S', '5H', 'JC', 'QC', 'KC', 'AH'], ['AS', '6D', '8H', 'TS', '2D']], prev: ['6C', '6H'], totals: [12, 37, 20] } },
  /* the foil caught mid-glint on a card just turned up */
  'glint': { scene: D3, run: async p => { await p.evaluate(() => { document.querySelectorAll('.cd .front linearGradient[spreadMethod]').forEach(g => { if (/KD/.test(g.id)) g.setAttribute('gradientTransform', 'rotate(58 34 50) translate(-9 0)'); }); }); } },
  /* all 54 faces, the two jokers and the back, on the table */
  'faces': { vp: { width: 1180, height: 560 }, run: async p => { await TBL(p); await p.evaluate(([mk, bg]) => { const card = eval(mk);
      let h = eval(bg) + '<div style="position:absolute;left:40px;top:34px;display:grid;grid-template-columns:repeat(13,68px);gap:12px 10px;filter:drop-shadow(0 4px 5px rgba(0,0,0,.55))">';
      'SHDC'.split('').forEach(s => 'A23456789TJQK'.split('').forEach(r => { h += card(r + s); }));
      h += '</div><div style="position:absolute;left:1046px;top:34px;display:grid;grid-template-columns:68px;gap:12px;filter:drop-shadow(0 4px 5px rgba(0,0,0,.55))">' + card('X1') + card('X2') + card('AS', true) + '</div></div>';
      document.body.insertAdjacentHTML('beforeend', h); }, [card, BG]); await p.waitForTimeout(600); } },
  /* the twelve court cards, large */
  'courts': { vp: { width: 1180, height: 620 }, run: async p => { await TBL(p); await p.evaluate(([mk, bg]) => { const card = eval(mk);
      let h = eval(bg) + '<div style="position:absolute;left:24px;top:22px;display:grid;grid-template-columns:repeat(6,auto);gap:24px 16px;filter:drop-shadow(0 10px 12px rgba(0,0,0,.6))">';
      ['KH', 'KS', 'KD', 'KC', 'QH', 'QS', 'QD', 'QC', 'JH', 'JS', 'JD', 'JC'].forEach((c, i) => { h += card(c, false, 2.62); });
      document.body.insertAdjacentHTML('beforeend', h + '</div></div>'); }, [card, BG]); await p.waitForTimeout(700); } },
  /* the four aces, the two jokers and the back, large */
  'specials': { vp: { width: 1180, height: 330 }, run: async p => { await TBL(p); await p.evaluate(([mk, bg]) => { const card = eval(mk);
      let h = eval(bg) + '<div style="position:absolute;left:22px;top:22px;display:flex;gap:16px;filter:drop-shadow(0 10px 12px rgba(0,0,0,.6))">';
      ['AS', 'AH', 'AD', 'AC', 'X1', 'X2'].forEach(c => { h += card(c, false, 2.0); }); h += card('AS', true, 2.0);
      document.body.insertAdjacentHTML('beforeend', h + '</div></div>'); }, [card, BG]); await p.waitForTimeout(700); } },
  /* the four-colour suits, one row per suit */
  'four-row': { vp: { width: 1180, height: 250 }, run: async p => { await TBL(p); await p.evaluate(([mk, bg]) => { const card = eval(mk);
      let h = eval(bg) + '<div style="position:absolute;left:22px;top:24px;display:flex;gap:12px;filter:drop-shadow(0 8px 10px rgba(0,0,0,.6))">';
      ['AS', '7H', 'KH', '9D', 'QD', '5C', 'JC', 'TS'].forEach(c => { h += card(c, false, 2.0); });
      document.body.insertAdjacentHTML('beforeend', h + '</div></div>'); }, [card, BG]); await p.waitForTimeout(700); } },
  /* the signs in the four languages: the called word, the button under the thumb, and the seal */
  'signs': { vp: { width: 1180, height: 660 }, run: async p => { await TBL(p); await p.evaluate(bg => {
      const F = { he: '"Noto Serif Hebrew",serif', en: '"Fraunces",serif', ru: '"Noto Serif Display",serif', ka: '"Noto Serif Georgian",serif' };
      const W = { he: ['יניב', 'אסף!'], en: ['Yaniv', 'Assaf!'], ru: ['Янив', 'Асаф!'], ka: ['იანივ', 'ასაფ!'] }, S = { he: 1, en: .84, ru: .8, ka: .7 };
      let h = eval(bg) + '<div style="position:absolute;left:40px;right:40px;top:18px;display:grid;grid-template-columns:1.25fr 1fr 1.1fr;grid-auto-rows:156px;gap:0 24px;justify-items:center;align-items:center">';
      ['he', 'en', 'ru', 'ka'].forEach(l => { const ff = 'direction:' + (l === 'he' ? 'rtl' : 'ltr') + ';font-family:' + F[l] + ';' + (l === 'he' ? '' : 'font-weight:' + (l === 'en' ? 800 : 700) + ';');
        h += '<div id="big" style="position:static;opacity:1"><div class="stamp" style="' + ff + 'font-size:' + Math.round(60 * S[l]) + 'px;transform:rotate(-4deg)"><span>' + W[l][0] + '</span></div></div>' +
          '<div class="stamp fill" style="' + ff + 'font-size:' + Math.round(37 * S[l]) + 'px;transform:rotate(-3deg)"><span>' + W[l][0] + '</span></div>' +
          '<div id="bigA" style="position:static;opacity:1"><div class="stamp a" style="' + ff + 'font-size:' + Math.round(62 * S[l]) + 'px;transform:rotate(6deg)"><span>' + W[l][1] + '</span></div></div>'; });
      document.body.insertAdjacentHTML('beforeend', h + '</div></div>'); }, BG); await p.waitForTimeout(900); } },
  /* the first deck, today (cloth) and lifted inside its own language (a proposal; prototype/ is untouched) */
  'lift-before': { vp: { width: 1150, height: 290 }, run: async p => { await p.evaluate(([mk]) => { window.__yv.deck('cloth'); const card = eval(mk);
      let h = '<div style="position:fixed;inset:0;z-index:999;overflow:hidden"><div id="cloth" style="position:absolute;inset:0"></div><div style="position:absolute;inset:0;background:radial-gradient(ellipse 620px 260px at 50% 55%,rgba(255,196,122,.26),rgba(5,8,24,.45))"></div><div style="position:absolute;left:28px;top:40px;display:flex;gap:12px;filter:drop-shadow(0 8px 10px rgba(0,0,0,.5))">';
      ['AS', '7H', '4C', '9D', 'KD', 'QS', 'JC', 'X1'].forEach(c => { h += card(c, false, 1.62); }); h += card('AS', true, 1.62);
      document.body.insertAdjacentHTML('beforeend', h + '</div></div>'); }, [card]); await p.waitForTimeout(700); } },
  'lift-after': { vp: { width: 1150, height: 290 }, run: async p => { await p.addScriptTag({ content: LIFT }); await p.evaluate(() => { window.__yv.deck('cloth');
      const one = (svg, w) => '<div class="cd" style="position:relative;margin:0;flex:none;zoom:' + w + '"><div class="in"><div class="f front" style="background:none;box-shadow:0 2px 5px rgba(0,0,0,.4)">' + svg.replace('<svg ', '<svg style="position:absolute;inset:0;width:100%;height:100%" ') + '</div></div></div>';
      let h = '<style>.lf .front::after{display:none}</style><div class="lf" style="position:fixed;inset:0;z-index:999;overflow:hidden"><div id="cloth" style="position:absolute;inset:0"></div><div style="position:absolute;inset:0;background:radial-gradient(ellipse 620px 260px at 50% 55%,rgba(255,196,122,.26),rgba(5,8,24,.45))"></div><div style="position:absolute;left:28px;top:40px;display:flex;gap:12px;filter:drop-shadow(0 8px 10px rgba(0,0,0,.5))">';
      ['AS', '7H', '4C', '9D', 'KD', 'QS', 'JC', 'X1'].forEach(c => { h += one(ClothLift.lift(c), 1.62); }); h += one(ClothLift.liftBack(), 1.62);
      document.body.insertAdjacentHTML('beforeend', h + '</div></div>'); }); await p.waitForTimeout(900); } }
};
