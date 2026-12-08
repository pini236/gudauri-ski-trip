#!/usr/bin/env node
/* Stills of the score displays: node shots.js <out dir> [scene ...] [--c pad,rank,...]   (390 x 844 at 2x)
   Every scene is rendered once per display. Scenes:
     strip    the table in play with the fixed test's totals (12, 47, 48, 133, 168)
     before   the test round stopped as the score comes on stage (the five totals, full size)
     landing  the same round stopped on the exact landing (Sadzele on 200)
     after    the round's end: +35 after Assaf, 200 back to 100, two seats changed places
     six, two the full view with six seats and with two; out: a seat passes the limit; over: the end of the game
     strip2, strip6  the table in play with two seats and with six; next: the table just after the test round (what changed, under the numbers)
     sheet    the round table sheet; ltr: English; xl: large text; rm: reduced motion */
const path = require('path'), fs = require('fs'); const { open } = require('./play.js');
const IDS = ['drum', 'flip', 'pad', 'rank', 'snow', 'lift', 'route'];
const SIX = { seats: ['kudebi', 'soliko', 'sadzele', 'pirveli', 'shino'], hands: [['3C', '4D', '6H'], ['AC', '4H'], ['2S', '9D', 'JC'], ['2D', '3H', '7S', 'QS', 'KH'], ['AD', '3S'], ['5C', '6C', '9H']], totals: [47, 133, 12, 168, 48, 86], hist: [] };
const TWO = { seats: ['sadzele'], hands: [['3C', '4D', '6H'], ['AC', '4H']], totals: [47, 133], hist: [] };
const OUT = { seats: ['kudebi', 'soliko', 'sadzele'], hands: [['AC', '4H'], ['2S', '3S', '5D', 'JC'], ['AS', '6D', '8H'], ['AD', '3H']], totals: [165, 37, 191, 9], turn: 0, hist: [] };
const S = {
  strip: async p => { await p.evaluate(() => window.__yv.test({ hold: true, turn: 0, fastAll: true })); await p.evaluate(() => { const y = window.__yv; y.scene(Object.assign(JSON.parse(JSON.stringify({ seats: ['kudebi', 'soliko', 'sadzele', 'pirveli'], hands: [['4H', '7S', '7D', '9C', 'KD'], ['2S', '3S', '5H', 'JC', 'QC'], ['AS', '6D', '8H', 'TS', 'KH'], ['2D', '3H', '7C', 'QS', 'KC'], ['AD', '3C', '9S', 'TD']], prev: ['6C'], totals: [47, 133, 12, 168, 48], round: 7 })))); }); },
  before: { stop: 'cable', run: async p => { await p.evaluate(() => window.__yv.test({ fastAll: true })); } },
  landing: { stop: 'landing', run: async p => { await p.evaluate(() => window.__yv.test({ fastAll: true })); } },
  after: async p => { await p.evaluate(() => window.__yv.test({ fastAll: true })); await p.waitForFunction(() => window.__yv.ui === 'revealed', null, { timeout: 20000 }); },
  six: async (p, o) => { await p.evaluate(o => window.__yv.test(Object.assign({ fastAll: true }, o)), SIX); await p.waitForFunction(() => window.__yv.ui === 'revealed', null, { timeout: 20000 }); },
  two: async p => { await p.evaluate(o => window.__yv.test(Object.assign({ fastAll: true }, o)), TWO); await p.waitForFunction(() => window.__yv.ui === 'revealed', null, { timeout: 20000 }); },
  out: async p => { await p.evaluate(o => { window.__yv.scene(o); window.__yv.call(); }, OUT); await p.waitForFunction(() => window.__yv.ui === 'revealed', null, { timeout: 20000 }); },
  over: async p => { await p.evaluate(() => { window.__yv.scene({ seats: ['kudebi', 'soliko', 'sadzele', 'pirveli'], hands: [['AC'], ['2S'], ['3S'], ['4S'], ['5S']], prev: ['QS'], totals: [212, 88, 231, 140, 204], out: [0, 2, 4], round: 11, hist: [[9, 31, 0, 22, 14], [21, 31, 43, 50, 54], [61, 62, 83, 71, 90], [100, 85, 112, 96, 130], [147, 88, 172, 111, 167], [182, 88, 201, 140, 204], [212, 88, 231, 140, 204]].map(a => ({ after: a, gains: {} })), stats: [{ roundsWon: 2, yanivs: 2, assafsCaught: 1, assafsSuffered: 3, landings: 0, slapdowns: 1 }] }); window.__yv.over(); }); },
  strip2: async p => { await p.evaluate(() => window.__yv.scene({ seats: ['sadzele'], hands: [['4H', '7S', '7D', '9C', 'KD'], ['2S', '3S', '5H', 'JC', 'QC']], prev: ['6C'], totals: [47, 133], round: 7, turn: 0 })); },
  strip6: async p => { await p.evaluate(() => window.__yv.scene({ seats: ['kudebi', 'soliko', 'sadzele', 'pirveli', 'shino'], hands: [['4H', '7S', '7D', '9C', 'KD'], ['2S', '3S', '5H', 'JC', 'QC'], ['AS', '6D', '8H', 'TS', 'KH'], ['2D', '3H', '7C', 'QS', 'KC'], ['AD', '3C', '9S', 'TD'], ['5C', '6S', '9H', 'JD']], prev: ['6C'], totals: [47, 133, 12, 168, 48, 86], round: 7, turn: 0 })); },
  next: async p => { await p.evaluate(() => window.__yv.test({ fastAll: true })); await p.waitForFunction(() => window.__yv.ui === 'revealed', null, { timeout: 20000 }); await p.evaluate(() => window.__yv.next()); await p.waitForTimeout(1500); },
  sheet: async p => { await S.strip(p); await p.evaluate(() => window.__yv.sheet('table')); },
  ltr: async p => { await p.evaluate(() => window.__yv.test({ fastAll: true, lang: 'en' })); await p.waitForFunction(() => window.__yv.ui === 'revealed', null, { timeout: 20000 }); },
  xl: async p => { await p.evaluate(() => window.__yv.test({ fastAll: true, xl: true })); await p.waitForFunction(() => window.__yv.ui === 'revealed', null, { timeout: 20000 }); },
  rm: async p => { await p.evaluate(() => { window.__yv.pref.calm = true; window.__yv.test({ fastAll: true }); }); await p.waitForFunction(() => window.__yv.ui === 'revealed', null, { timeout: 20000 }); }
};
(async () => {
  const args = process.argv.slice(2), ci = args.indexOf('--c'), ids = ci >= 0 ? args.splice(ci, 2)[1].split(',') : IDS, out = args[0], names = args.length > 1 ? args.slice(1) : Object.keys(S); fs.mkdirSync(out, { recursive: true });
  for (const n of names) for (const id of ids) {
    const s = S[n], stop = s.stop || null, run = s.run || s;
    const { b, p, errs } = await open(2, `try{localStorage.clear()}catch(e){};window.__yvStop=${JSON.stringify(stop)};`);
    await p.evaluate(id => { window.__yv.pref.sound = false; window.__yv.sc.use(id); }, id);
    try { await run(p); } catch (e) { errs.push('RUN ' + e.message.split('\n')[0]); }
    await p.waitForTimeout(stop ? 1200 : 900);
    await p.screenshot({ path: path.join(out, n + '-' + id + '.png') }); console.log(n, id, errs.length ? 'ERRORS ' + errs.join(' | ') : 'ok'); await b.close();
  }
})();
