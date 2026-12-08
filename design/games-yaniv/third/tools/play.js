#!/usr/bin/env node
/* Opens the built Midnight test copy (prototype-third/index.html) in a phone-sized browser; fonts come from Google Fonts (the page's own link).
     node third/tools/play.js games <n> [night|cloth]     n whole games at speed in that style; fails on any console error */
const { chromium } = require('playwright'); const fs = require('fs'), path = require('path');
const R = path.join(__dirname, '..', '..');
function page() { return '<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover"><style>html,body{margin:0;height:100%}</style></head><body>' + fs.readFileSync(path.join(R, 'prototype-third/index.html'), 'utf8') + '</body></html>'; }
async function open(scale, init, vp) {
  const b = await chromium.launch({ executablePath: process.env.CHROME || '/opt/pw-browsers/chromium' }), c = await b.newContext({ viewport: vp || { width: 390, height: 844 }, deviceScaleFactor: scale || 1, hasTouch: true });
  const p = await c.newPage(), errs = [];
  p.on('console', m => { if (m.type() === 'error') errs.push(m.text()); }); p.on('pageerror', e => errs.push('PAGE ' + e.message));
  if (init) await p.addInitScript(init);
  const tmp = path.join(require('os').tmpdir(), 'yaniv-night-' + process.pid + '.html'); fs.writeFileSync(tmp, page());
  await p.goto('file://' + tmp); await p.waitForTimeout(500);
  return { b, p, errs };
}
module.exports = { open, page };
if (require.main === module) (async () => {
  if (process.argv[2] !== 'games') return;
  const n = +process.argv[3] || 3, style = process.argv[4] || 'night'; let fail = 0;
  for (let i = 0; i < n; i++) {
    const seats = [['kudebi', 'soliko'], ['kudebi', 'soliko', 'sadzele', 'pirveli', 'shino'], ['sadzele'], ['kudebi', 'pirveli', 'shino']][i % 4];
    const opts = [{ limit: 100 }, { limit: 100, handSize: 7 }, { limit: 100, yanivAt: 5, landings: 'fifties' }, { limit: 200, jokerInSets: true }][i % 4];
    const { b, p, errs } = await open(1, `try{localStorage.setItem('yanivn.prefs',JSON.stringify({deck:${JSON.stringify(style)},four:${i % 2 ? 'true' : 'false'},seats:${JSON.stringify(seats)},opts:${JSON.stringify(opts)},taught:true,sound:false}))}catch(e){}`);
    await p.evaluate(() => { window.__yv.fast(true); window.__over = null; window.__yv.onOver = w => { window.__over = w; }; });
    await p.click('#dealB'); await p.evaluate(() => window.__yv.auto(true));
    let res = null;
    try { await p.waitForFunction(() => window.__over !== null, null, { timeout: 240000 }); res = await p.evaluate(() => ({ w: window.__over, rounds: window.__yv.G.round, totals: window.__yv.G.players.map(x => x.total) })); }
    catch (e) { res = 'TIMEOUT ui=' + await p.evaluate(() => window.__yv.ui); fail++; }
    if (errs.length) fail++;
    console.log(style, 'game', i, JSON.stringify(seats), JSON.stringify(res), errs.length ? 'ERRORS ' + errs.slice(0, 3).join(' | ') : 'clean');
    await b.close();
  }
  process.exit(fail ? 1 : 0);
})();
