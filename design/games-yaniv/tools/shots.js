#!/usr/bin/env node
/* One still per scene of tools/scenes.js, from the built prototype. node tools/shots.js <out dir> [name ...] */
const path = require('path'), fs = require('fs'); const { open } = require('./play.js'); const SC = require('./scenes.js');
(async () => {
  const out = process.argv[2], names = (process.argv.length > 3 ? process.argv.slice(3) : Object.keys(SC)).filter(n => n !== '__lobby'); fs.mkdirSync(out, { recursive: true });
  for (const n of names) {
    const s = SC[n], { b, p, errs } = await open(2, `try{localStorage.clear()}catch(e){};window.__yvStop=${JSON.stringify(s.stop || null)};`);
    await p.evaluate(l => { window.__yv.pref.sound = false; window.__lobby = l; }, SC.__lobby || ''); if (s.pre) await p.evaluate(s.pre);
    if (s.scene) await p.evaluate(o => window.__yv.scene(o), s.scene);
    await p.waitForTimeout(250); if (s.run) await s.run(p); await p.waitForTimeout(s.wait || 450);
    await p.screenshot({ path: path.join(out, n + '.png') }); console.log(n, errs.length ? 'ERRORS ' + errs.join(' | ') : 'ok'); await b.close();
  }
})();
