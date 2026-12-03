// node preview.js <dir with the pages of preview.py> <board> [w h]: one screenshot per page, for a local look only.
const { chromium } = require('playwright'); const path = require('path'); const fs = require('fs');
(async () => { const dir = process.argv[2], only = process.argv.slice(3); const b = await chromium.launch({ executablePath: process.env.CHROME || '/opt/pw-browsers/chromium' });
  for (const f of fs.readdirSync(dir).filter(f => f.endsWith('.html'))) { if (only.length && !only.includes(f.slice(0, -5))) continue;
    const p = await b.newPage({ viewport: { width: 1280, height: 900 }, deviceScaleFactor: 1 }); await p.goto('file://' + path.resolve(dir, f)); await p.waitForTimeout(250);
    const el = await p.$('body > div'); await el.screenshot({ path: path.join(dir, f.slice(0, -5) + '.png') }); await p.close(); }
  await b.close(); })();
