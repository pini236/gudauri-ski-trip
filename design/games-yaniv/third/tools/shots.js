#!/usr/bin/env node
/* Stills of the Midnight test copy, at 390 x 844, double resolution. The scenes are the first design's own (tools/scenes.js, read only)
   plus the few in scenes-night.js.   node third/tools/shots.js <out dir> <night|night4|cloth> [scene ...] */
const path = require('path'), fs = require('fs'); const { open } = require('./play.js');
const SC = Object.assign({}, require('../../tools/scenes.js'), fs.existsSync(path.join(__dirname, 'scenes-night.js')) ? require('./scenes-night.js') : {});
(async () => {
  const out = process.argv[2], style = process.argv[3] || 'night', names = process.argv.slice(4); fs.mkdirSync(out, { recursive: true });
  const scale = +(process.env.SCALE || 2);
  for (const n of names) {
    const s = SC[n]; if (!s) { console.log(n, 'UNKNOWN'); continue; }
    const { b, p, errs } = await open(scale, `try{localStorage.clear()}catch(e){};window.__yvStop=${JSON.stringify(s.stop || null)};`, s.vp);
    await p.evaluate(st => { window.__yv.pref.sound = false; window.__yv.deck(st === 'night4' ? 'night' : st, st === 'night4'); }, style);
    if (s.pre) await p.evaluate(s.pre);
    if (s.scene) await p.evaluate(o => window.__yv.scene(o), s.scene);
    await p.waitForTimeout(250); if (s.run) await s.run(p); await p.waitForTimeout(s.wait || 450);
    await p.screenshot({ path: path.join(out, n + '.png') }); console.log(n, errs.length ? 'ERRORS ' + errs.join(' | ') : 'ok'); await b.close();
  }
})();
