#!/usr/bin/env node
/* Opens the built prototype in a phone-sized browser. Fonts come from Google Fonts (the page's own link); Noto Sans Georgian also from the repo.
     node tools/play.js shots <out dir>      a few stills along one round, played by the test player
     node tools/play.js games <n>            n whole games at speed; fails on any console error */
const { chromium } = require('playwright'); const fs = require('fs'), path = require('path');
const R = path.join(__dirname, '..'), FONT = path.join(R, '..', '..', 'app/android/app/src/main/res/font');
function page() {
  const f = n => 'data:font/ttf;base64,' + fs.readFileSync(path.join(FONT, n)).toString('base64');
  const css = `<style>@font-face{font-family:Heebo;src:url(${f('heebo.ttf')});font-weight:100 900}@font-face{font-family:Karantina;src:url(${f('karantina_bold.ttf')});font-weight:700}@font-face{font-family:"Noto Sans Georgian";src:url(${f('noto_sans_georgian.ttf')});font-weight:100 900}@font-face{font-family:Oswald;src:url(${f('oswald.ttf')});font-weight:100 900}</style>`;
  return '<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover"><style>html,body{margin:0;height:100%}</style>' + css + '</head><body>' +
    fs.readFileSync(path.join(R, 'prototype/index.html'), 'utf8') + '</body></html>';
}
async function open(scale, init, vp) {
  const b = await chromium.launch({ executablePath: process.env.CHROME || '/opt/pw-browsers/chromium' }), c = await b.newContext({ viewport: vp || { width: 390, height: 844 }, deviceScaleFactor: scale || 1, hasTouch: true });
  const p = await c.newPage(), errs = [];
  p.on('console', m => { if (m.type() === 'error') errs.push(m.text()); }); p.on('pageerror', e => errs.push('PAGE ' + e.message));
  if (init) await p.addInitScript(init);
  const tmp = path.join(require('os').tmpdir(), 'yaniv-proto-' + process.pid + '.html'); fs.writeFileSync(tmp, page());
  await p.goto('file://' + tmp); await p.waitForTimeout(400);
  return { b, p, errs };
}
module.exports = { open, page };
if (require.main === module) (async () => {
  const mode = process.argv[2];
  if (mode === 'shots') {
    const out = process.argv[3]; fs.mkdirSync(out, { recursive: true });
    const { b, p, errs } = await open(1);
    const shot = n => p.screenshot({ path: path.join(out, n + '.png') });
    await shot('01-setup'); await p.click('#dealB'); await p.waitForFunction(() => window.__yv.ui === 'throw', null, { timeout: 15000 }); await p.waitForTimeout(2600); await shot('02-first-hand');
    await p.click('#place'); await p.waitForTimeout(700); await shot('03-take');
    await p.click('#deckTap'); await p.waitForTimeout(350); await shot('04-after-take');
    await p.evaluate(() => { window.__yv.auto(true); });
    await p.waitForFunction(() => window.__yv.ui === 'reveal', null, { timeout: 120000 }); await p.evaluate(() => window.__yv.auto(false));
    await p.waitForTimeout(1500); await shot('05-reveal-a'); await p.waitForTimeout(2200); await shot('06-reveal-b');
    await p.waitForFunction(() => window.__yv.ui === 'revealed', null, { timeout: 60000 }); await p.waitForTimeout(300); await shot('07-scored');
    console.log(errs.length ? 'ERRORS\n' + errs.join('\n') : 'no console errors'); await b.close();
  }
  if (mode === 'games') {
    const n = +process.argv[3] || 3; let fail = 0;
    for (let i = 0; i < n; i++) {
      const seats = [['kudebi', 'soliko'], ['kudebi', 'soliko', 'sadzele', 'pirveli', 'shino'], ['sadzele'], ['kudebi', 'pirveli', 'shino']][i % 4];
      const opts = [{ limit: 100 }, { limit: 100, handSize: 7 }, { limit: 100, yanivAt: 5, landings: 'fifties' }, { limit: 200, jokerInSets: true }][i % 4];
      const { b, p, errs } = await open(1, `try{localStorage.setItem('yaniv.prefs',JSON.stringify({seats:${JSON.stringify(seats)},opts:${JSON.stringify(opts)},taught:true,sound:false}))}catch(e){}`);
      await p.evaluate(() => { window.__yv.fast(true); window.__over = null; window.__yv.onOver = w => { window.__over = w; }; });
      await p.click('#dealB'); await p.evaluate(() => window.__yv.auto(true));
      let res = null;
      try { await p.waitForFunction(() => window.__over !== null, null, { timeout: 240000 }); res = await p.evaluate(() => ({ w: window.__over, rounds: window.__yv.G.round, totals: window.__yv.G.players.map(x => x.total), hist: window.__yv.hist().length })); }
      catch (e) { res = 'TIMEOUT ui=' + await p.evaluate(() => window.__yv.ui + ' phase=' + (window.__yv.G && window.__yv.G.phase) + ' turn=' + (window.__yv.G && window.__yv.G.turn)); fail++; }
      if (errs.length) fail++;
      console.log('game', i, JSON.stringify(seats), JSON.stringify(res), errs.length ? 'ERRORS ' + errs.slice(0, 3).join(' | ') : 'clean');
      await b.close();
    }
    process.exit(fail ? 1 : 0);
  }
})();
