#!/usr/bin/env node
/* Stills of the card-room test copy, at 390 x 844, double resolution. The scenes are the first design's own (tools/scenes.js, read only)
   plus the few in scenes-club.js.   node casino/tools/shots.js <out dir> <club|cloth|club4> [scene ...] */
const path = require('path'), fs = require('fs'); const { open } = require('./play.js');
const SC = Object.assign({}, require('../../tools/scenes.js'), require('./scenes-club.js'));
(async () => {
  const out = process.argv[2], style = process.argv[3] || 'club', names = process.argv.slice(4); fs.mkdirSync(out, { recursive: true });
  for (const n of names) {
    const s = SC[n]; if (!s) { console.log(n, 'UNKNOWN'); continue; }
    const { b, p, errs } = await open(2, `try{localStorage.clear()}catch(e){};window.__yvStop=${JSON.stringify(s.stop || null)};`, s.vp);
    await p.evaluate(st => { window.__yv.pref.sound = false; window.__yv.deck(st === 'club4' ? 'club' : st, st === 'club4'); }, style);
    if (s.pre) await p.evaluate(s.pre);
    if (s.scene) await p.evaluate(o => window.__yv.scene(o), s.scene);
    await p.waitForTimeout(250); if (s.run) await s.run(p); await p.waitForTimeout(s.wait || 450);
    await p.screenshot({ path: path.join(out, n + '.png') }); console.log(n, errs.length ? 'ERRORS ' + errs.join(' | ') : 'ok'); await b.close();
  }
})();
