#!/usr/bin/env node
/* Opens the built score-display test copy (prototype-score/index.html) in a phone-sized browser.
     node play.js games <n>     n whole games at speed, one per score display in turn; fails on any console error
   Fonts come from Google Fonts (the page's own link). Needs the repo's Playwright and /opt/pw-browsers/chromium (or CHROME). */
const { chromium } = require('playwright'); const fs = require('fs'), path = require('path');
const R = path.join(__dirname, '..', '..');
function page() { return '<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover"><style>html,body{margin:0;height:100%}</style></head><body>' + fs.readFileSync(path.join(R, 'prototype-score/index.html'), 'utf8') + '</body></html>'; }
async function open(scale, init, vp) {
  const b = await chromium.launch({ executablePath: process.env.CHROME || '/opt/pw-browsers/chromium' }), c = await b.newContext({ viewport: vp || { width: 390, height: 844 }, deviceScaleFactor: scale || 1, hasTouch: true });
  const p = await c.newPage(), errs = [];
  p.on('console', m => { if (m.type() === 'error') errs.push(m.text()); }); p.on('pageerror', e => errs.push('PAGE ' + e.message));
  if (init) await p.addInitScript(init);
  const tmp = path.join(require('os').tmpdir(), 'yaniv-score-' + process.pid + '.html'); fs.writeFileSync(tmp, page());
  await p.goto('file://' + tmp); await p.evaluate(() => document.fonts.ready); await p.waitForTimeout(350);
  return { b, p, errs };
}
module.exports = { open, page };
if (require.main === module) (async () => {
  const mode = process.argv[2];
  if (mode === 'games') {
    const n = +process.argv[3] || 6, ids = ['drum', 'flip', 'pad', 'rank', 'snow', 'lift', 'route']; let fail = 0;
    for (let i = 0; i < n; i++) {
      const seats = [['kudebi', 'soliko'], ['kudebi', 'soliko', 'sadzele', 'pirveli', 'shino'], ['sadzele'], ['kudebi', 'pirveli', 'shino']][i % 4];
      const opts = [{ limit: 100 }, { limit: 100, handSize: 7 }, { limit: 100, yanivAt: 5, landings: 'fifties' }, { limit: 200, jokerInSets: true }][i % 4];
      const { b, p, errs } = await open(1, `try{localStorage.setItem('yvsc.prefs',JSON.stringify({seats:${JSON.stringify(seats)},opts:${JSON.stringify(opts)},taught:true,sound:false,score:'${ids[i % ids.length]}'}))}catch(e){}`);
      await p.evaluate(() => { window.__yv.fast(true); window.__over = null; window.__yv.onOver = w => { window.__over = w; }; });
      await p.click('#dealB'); await p.evaluate(() => window.__yv.auto(true));
      let res = null;
      try { await p.waitForFunction(() => window.__over !== null, null, { timeout: 240000 }); res = await p.evaluate(() => ({ w: window.__over, rounds: window.__yv.G.round, totals: window.__yv.G.players.map(x => x.total), hist: window.__yv.hist().length })); }
      catch (e) { res = 'TIMEOUT ui=' + await p.evaluate(() => window.__yv.ui + ' phase=' + (window.__yv.G && window.__yv.G.phase) + ' turn=' + (window.__yv.G && window.__yv.G.turn)); fail++; }
      if (errs.length) fail++;
      console.log('game', i, ids[i % ids.length], JSON.stringify(seats), JSON.stringify(res), errs.length ? 'ERRORS ' + errs.slice(0, 3).join(' | ') : 'clean');
      await b.close();
    }
    process.exit(fail ? 1 : 0);
  }
})();
