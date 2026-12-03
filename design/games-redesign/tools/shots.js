// node design/games-redesign/tools/shots.js <out dir> [name ...]: draws the stills for the boards with the prototype engine.
const { chromium } = require('playwright'); const path = require('path');
const S = {};
(async () => {
  const out = process.argv[2], only = process.argv.slice(3);
  const b = await chromium.launch({ executablePath: process.env.CHROME || '/opt/pw-browsers/chromium' }); const p = await b.newPage({ viewport: { width: 400, height: 860 }, deviceScaleFactor: 2 });
  p.on('pageerror', e => console.log('ERR', String(e)));
  await p.goto('file://' + path.join(__dirname, 'render', 'still.html')); await p.evaluate(() => document.fonts.load('800 12px Heebo'));
  let extra = {}; try { extra = require('./shots-list.js'); } catch (e) {}
  const all = Object.assign({}, S, extra);
  for (const [name, cfg] of Object.entries(all)) {
    if (only.length && !only.includes(name)) continue;
    const r = await p.evaluate(c => window[c.fn || 'renderScene'](c), cfg);
    await p.setViewportSize({ width: (cfg.W || 390), height: (cfg.H || 844) });
    const el = await p.$('#c'); await el.screenshot({ path: path.join(out, name + '.jpg'), type: 'jpeg', quality: 88 });
    console.log(name, JSON.stringify(r));
  }
  await b.close();
})();
