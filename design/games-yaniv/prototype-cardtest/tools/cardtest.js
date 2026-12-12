/* Scripted full games at 9 and 10 cards (plus 5 as control), in a phone-sized browser; fails on any console error. node tools/cardtest.js [shots <dir>] */
const { open } = require('./play.js'); const fs = require('fs'), path = require('path');
const CASES = [{ h: 5, seats: ['kudebi','soliko','sadzele','pirveli','shino'] }, { h: 9, seats: ['kudebi','soliko','sadzele','pirveli'] }, { h: 9, seats: ['kudebi'] }, { h: 10, seats: ['kudebi','soliko','sadzele'] }, { h: 10, seats: ['shino','pirveli'] }];
(async () => {
  let fail = 0; const shots = process.argv[2] === 'shots' ? process.argv[3] : null; if (shots) fs.mkdirSync(shots, { recursive: true });
  for (const [i, c] of CASES.entries()) {
    const opts = { limit: 100, handSize: c.h };
    const { b, p, errs } = await open(1, `try{localStorage.setItem('yaniv.prefs',JSON.stringify({seats:${JSON.stringify(c.seats)},opts:${JSON.stringify(opts)},taught:true,sound:false}))}catch(e){}`);
    await p.evaluate(() => { window.__yv.fast(true); window.__over = null; window.__yv.onOver = w => { window.__over = w; }; });
    await p.click('#dealB');
    if (shots) { await p.waitForFunction(() => window.__yv.ui === 'throw', null, { timeout: 20000 }); await p.waitForTimeout(2600); await p.screenshot({ path: path.join(shots, `h${c.h}-p${c.seats.length + 1}.png`) }); }
    await p.evaluate(() => window.__yv.auto(true));
    let res;
    try { await p.waitForFunction(() => window.__over !== null, null, { timeout: 280000 });
      res = await p.evaluate(() => { const G = window.__yv.G; const all = [].concat(...G.players.map(x => x.hand), G.deck, G.buried, G.prev ? G.prev.cards : [], G.cur ? G.cur.cards : []); return { w: window.__over, rounds: G.round, totals: G.players.map(x => x.total), maxHand: G.opts.handSize, cardsAccounted: all.length }; }); }
    catch (e) { res = 'TIMEOUT ' + await p.evaluate(() => window.__yv.ui + ' ' + (window.__yv.G && window.__yv.G.phase)); fail++; }
    if (errs.length) fail++;
    console.log('case', i, 'cards', c.h, 'players', c.seats.length + 1, JSON.stringify(res), errs.length ? 'ERRORS ' + errs.slice(0, 3).join(' | ') : 'clean');
    await b.close();
  }
  process.exit(fail ? 1 : 0);
})();
