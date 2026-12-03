#!/usr/bin/env node
/* Frames of the round-end change, in real time: node film.js <out dir> <display> [every ms] [frames]
   Plays the fixed test round at speed up to the verdict, then replays the adding of the points at its real pace and takes a still every N ms. */
const path = require('path'), fs = require('fs'); const { open } = require('./play.js');
(async () => {
  const out = process.argv[2], id = process.argv[3] || 'pad', every = +process.argv[4] || 300, frames = +process.argv[5] || 30; fs.mkdirSync(out, { recursive: true });
  const { b, p, errs } = await open(1, 'try{localStorage.clear()}catch(e){}');
  await p.evaluate(id => { window.__yv.pref.sound = false; window.__yv.sc.use(id); window.__yv.test({ fastAll: true }); }, id);
  await p.waitForFunction(() => window.__yv.ui === 'revealed', null, { timeout: 20000 });
  await p.evaluate(() => { window.__yv.fast(false); window.__yv.replay(); });
  for (let i = 0; i < frames; i++) { await p.screenshot({ path: path.join(out, id + '-' + String(i).padStart(2, '0') + '.png'), clip: { x: 0, y: 40, width: 390, height: 640 } }); await p.waitForTimeout(every); if (await p.evaluate(() => window.__yv.ui === 'revealed') && i > 4) { console.log('ended at frame', i); break; } }
  console.log(id, errs.length ? 'ERRORS ' + errs.join(' | ') : 'ok'); await b.close();
})();
